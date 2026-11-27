// Package repository runs the SQL queries against PostgreSQL.
//
// Queries are hand-written for now (pgx). They mirror the files in
// database/queries; when a query changes there, change it here too.
// The integration tests in this package check the same privacy rules as
// database/tests/test_query_fixes.sql, so drift between the two shows up as
// a failing test. Moving to sqlc later removes the duplication.
package repository

import (
	"context"
	"errors"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/robinsk8a/career-graph-platform/apps/api/internal/model"
)

// ErrNotFound means the row does not exist or the audience is not allowed to
// see it. The two are deliberately indistinguishable to callers.
var ErrNotFound = errors.New("not found")

// Store runs queries on a connection pool.
type Store struct {
	pool *pgxpool.Pool
}

// NewStore wraps a connection pool.
func NewStore(pool *pgxpool.Pool) *Store {
	return &Store{pool: pool}
}

// Ping checks that the database answers.
func (s *Store) Ping(ctx context.Context) error {
	return s.pool.Ping(ctx)
}

// Every query applies the same audience rule (visibility model B) to each
// table that has a visibility_level, with the audience as a text parameter:
//
//	(audience = 'owner' OR x.visibility_level = 'public'
//	 OR (audience = 'shared' AND x.visibility_level = 'unlisted'))
//
// Owner sees everything, shared sees public + unlisted, public sees public.
// Any other audience value behaves like public, so a mistake fails closed.

// profileSummarySQL mirrors database/queries/career_path_scoring.sql, recipe 4.
// $1 = username, $2 = audience, $3 = career path ID (NULL = primary path).
// The shared audience must name its path (the one its share token opens), so
// a shared view can never fall back to the primary path. Inactive users are
// visible to their owner only.
const profileSummarySQL = `
SELECT
    u.id,
    u.full_name,
    u.username,
    u.avatar_url,
    mcp.title,
    mcp.headline,
    CASE WHEN $2::text = 'owner' THEN mcp.share_token END,
    (
        SELECT jsonb_agg(
            jsonb_build_object(
                'pillar_id', pp2.id,
                'title', pp2.title,
                'emphasis', mpp2.emphasis_weight,
                'sort_order', mpp2.sort_order
            ) ORDER BY mpp2.sort_order ASC
        )
        FROM career.master_paths_pillars mpp2
        JOIN career.professional_pillars pp2 ON mpp2.pillar_id = pp2.id
        WHERE mpp2.master_career_path_id = mcp.id
          AND ($2::text = 'owner' OR pp2.visibility_level = 'public'
               OR ($2::text = 'shared' AND pp2.visibility_level = 'unlisted'))
    )
FROM career.users u
JOIN career.master_career_paths mcp ON mcp.user_id = u.id
 AND (($3::uuid IS NULL AND mcp.is_primary = TRUE AND $2::text <> 'shared') OR mcp.id = $3::uuid)
WHERE u.username = $1
  AND ($2::text = 'owner' OR u.is_active)
  AND ($2::text = 'owner' OR mcp.visibility_level = 'public'
       OR ($2::text = 'shared' AND mcp.visibility_level = 'unlisted'))`

// GetProfileSummary returns the summary card for a username, as the given
// audience may see it, built from the career path pathID (nil = the primary
// path). A path the audience cannot see, a shared audience without a path,
// or an inactive user (outside owner) returns ErrNotFound.
func (s *Store) GetProfileSummary(ctx context.Context, username string, audience model.Audience, pathID *uuid.UUID) (model.ProfileSummary, error) {
	var p model.ProfileSummary
	err := s.pool.QueryRow(ctx, profileSummarySQL, username, string(audience), pathID).Scan(
		&p.UserID,
		&p.FullName,
		&p.Username,
		&p.AvatarURL,
		&p.HybridJobTitle,
		&p.Headline,
		&p.ShareToken,
		&p.Pillars,
	)
	if errors.Is(err, pgx.ErrNoRows) {
		return model.ProfileSummary{}, ErrNotFound
	}
	if err != nil {
		return model.ProfileSummary{}, err
	}
	if p.Pillars == nil {
		p.Pillars = []model.PillarBadge{}
	}
	return p, nil
}

// shareTokenSQL mirrors database/queries/career_path_scoring.sql, recipe 5:
// the one career path a share token opens. Private paths and inactive users
// resolve to nothing. $1 = username, $2 = token.
const shareTokenSQL = `
SELECT mcp.id
FROM career.users u
JOIN career.master_career_paths mcp ON mcp.user_id = u.id
WHERE u.username = $1
  AND mcp.share_token = $2
  AND u.is_active
  AND mcp.visibility_level IN ('public', 'unlisted')`

// ResolveShareToken returns the career path that token opens for username,
// and false when it opens nothing.
func (s *Store) ResolveShareToken(ctx context.Context, username string, token uuid.UUID) (uuid.UUID, bool, error) {
	var id uuid.UUID
	err := s.pool.QueryRow(ctx, shareTokenSQL, username, token).Scan(&id)
	if errors.Is(err, pgx.ErrNoRows) {
		return uuid.Nil, false, nil
	}
	if err != nil {
		return uuid.Nil, false, err
	}
	return id, true, nil
}
