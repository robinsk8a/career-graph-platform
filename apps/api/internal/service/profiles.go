// Package service holds the API's business rules.
package service

import (
	"context"
	"regexp"

	"github.com/google/uuid"

	"github.com/robinsk8a/career-graph-platform/apps/api/internal/model"
	"github.com/robinsk8a/career-graph-platform/apps/api/internal/repository"
)

// ProfileStore is what the service needs from the database.
type ProfileStore interface {
	Ping(ctx context.Context) error
	GetProfileSummary(ctx context.Context, username string, audience model.Audience, pathID *uuid.UUID) (model.ProfileSummary, error)
	ResolveShareToken(ctx context.Context, username string, token uuid.UUID) (uuid.UUID, bool, error)
}

// ErrNotFound means the profile does not exist or is not visible to the
// requester. The two cases are deliberately indistinguishable.
var ErrNotFound = repository.ErrNotFound

// usernamePattern matches the database rule on career.users.username, so
// malformed names are rejected without a query.
var usernamePattern = regexp.MustCompile(`^[a-z0-9_]{3,30}$`)

// Profiles serves profile data with the right audience applied.
type Profiles struct {
	store ProfileStore
}

// NewProfiles builds the profile service.
func NewProfiles(store ProfileStore) *Profiles {
	return &Profiles{store: store}
}

// Health reports whether the database is reachable.
func (p *Profiles) Health(ctx context.Context) error {
	return p.store.Ping(ctx)
}

// ResolveViewer decides what the requester may see. It never trusts an
// audience sent by the caller:
//   - a valid share token for this user -> shared, scoped to the one path the
//     token belongs to (the database only resolves public/unlisted paths of
//     active users)
//   - anything else (none, malformed, wrong user, private path) -> public,
//     primary path
//
// Owner access needs authentication, which does not exist yet.
func (p *Profiles) ResolveViewer(ctx context.Context, username, shareToken string) (model.Viewer, error) {
	public := model.Viewer{Audience: model.AudiencePublic}
	if shareToken == "" {
		return public, nil
	}
	token, err := uuid.Parse(shareToken)
	if err != nil {
		return public, nil
	}
	pathID, ok, err := p.store.ResolveShareToken(ctx, username, token)
	if err != nil {
		return model.Viewer{}, err
	}
	if !ok {
		return public, nil
	}
	return model.Viewer{Audience: model.AudienceShared, PathID: &pathID}, nil
}

// Summary returns the profile summary card for username, as seen by whoever
// holds shareToken (empty for the general public).
func (p *Profiles) Summary(ctx context.Context, username, shareToken string) (model.ProfileSummary, model.Audience, error) {
	if !usernamePattern.MatchString(username) {
		return model.ProfileSummary{}, "", ErrNotFound
	}
	viewer, err := p.ResolveViewer(ctx, username, shareToken)
	if err != nil {
		return model.ProfileSummary{}, "", err
	}
	summary, err := p.store.GetProfileSummary(ctx, username, viewer.Audience, viewer.PathID)
	if err != nil {
		return model.ProfileSummary{}, "", err
	}
	return summary, viewer.Audience, nil
}
