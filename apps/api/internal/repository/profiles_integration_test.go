package repository

// Integration tests: they run the real queries against PostgreSQL.
// They need a migrated database (make db-up) and are skipped when
// DATABASE_URL is not set. Each test creates its own user and deletes it
// afterwards (everything cascades from career.users), so the demo seeds are
// neither needed nor touched.

import (
	"context"
	"errors"
	"os"
	"testing"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/robinsk8a/career-graph-platform/apps/api/internal/model"
)

type fixture struct {
	username   string
	shareToken uuid.UUID
}

func newStore(t *testing.T) (*Store, *pgxpool.Pool) {
	t.Helper()
	url := os.Getenv("DATABASE_URL")
	if url == "" {
		t.Skip("DATABASE_URL not set; skipping integration test")
	}
	pool, err := pgxpool.New(context.Background(), url)
	if err != nil {
		t.Fatalf("connect: %v", err)
	}
	t.Cleanup(pool.Close)
	return NewStore(pool), pool
}

// createFixture inserts one user whose primary career path has the given
// visibility, with three pillars: public (order 1), unlisted (2), private (3).
func createFixture(t *testing.T, pool *pgxpool.Pool, pathVisibility string) fixture {
	t.Helper()
	ctx := context.Background()
	userID, pathID := uuid.New(), uuid.New()
	username := "it_" + userID.String()[:8]

	tx, err := pool.Begin(ctx)
	if err != nil {
		t.Fatalf("begin: %v", err)
	}
	defer tx.Rollback(ctx)

	mustExec := func(sql string, args ...any) {
		if _, err := tx.Exec(ctx, sql, args...); err != nil {
			t.Fatalf("fixture: %v\n%s", err, sql)
		}
	}
	mustExec(`INSERT INTO career.users (id, username, email, full_name, password_hash)
	          VALUES ($1, $2, $2 || '@example.com', 'Integration Fixture', 'not-a-real-hash')`, userID, username)
	mustExec(`INSERT INTO career.master_career_paths (id, user_id, title, slug, is_primary, visibility_level)
	          VALUES ($1, $2, 'Fixture Path', 'fixture-path', TRUE, $3)`, pathID, userID, pathVisibility)
	for i, vis := range []string{"public", "unlisted", "private"} {
		pillarID := uuid.New()
		mustExec(`INSERT INTO career.professional_pillars (id, user_id, title, slug, visibility_level)
		          VALUES ($1, $2, $3, $4, $5)`, pillarID, userID, vis+" pillar", vis+"-pillar", vis)
		mustExec(`INSERT INTO career.master_paths_pillars (user_id, master_career_path_id, pillar_id, emphasis_weight, sort_order)
		          VALUES ($1, $2, $3, 5, $4)`, userID, pathID, pillarID, float64(i+1))
	}
	var token uuid.UUID
	if err := tx.QueryRow(ctx, `SELECT share_token FROM career.master_career_paths WHERE id = $1`, pathID).Scan(&token); err != nil {
		t.Fatalf("read share token: %v", err)
	}
	if err := tx.Commit(ctx); err != nil {
		t.Fatalf("commit: %v", err)
	}

	t.Cleanup(func() {
		if _, err := pool.Exec(context.Background(), `DELETE FROM career.users WHERE id = $1`, userID); err != nil {
			t.Errorf("cleanup: %v", err)
		}
	})
	return fixture{username: username, shareToken: token}
}

func pillarTitles(p model.ProfileSummary) []string {
	titles := make([]string, len(p.Pillars))
	for i, b := range p.Pillars {
		titles[i] = b.Title
	}
	return titles
}

func equal(a, b []string) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}

func TestProfileSummaryByAudience(t *testing.T) {
	store, pool := newStore(t)
	fx := createFixture(t, pool, "public")
	ctx := context.Background()

	tests := []struct {
		audience    model.Audience
		wantPillars []string
		wantToken   bool
	}{
		{model.AudienceOwner, []string{"public pillar", "unlisted pillar", "private pillar"}, true},
		{model.AudienceShared, []string{"public pillar", "unlisted pillar"}, false},
		{model.AudiencePublic, []string{"public pillar"}, false},
		{"publc", []string{"public pillar"}, false}, // unknown audience fails closed
	}
	for _, tt := range tests {
		t.Run(string(tt.audience), func(t *testing.T) {
			got, err := store.GetProfileSummary(ctx, fx.username, tt.audience)
			if err != nil {
				t.Fatalf("unexpected error: %v", err)
			}
			if titles := pillarTitles(got); !equal(titles, tt.wantPillars) {
				t.Errorf("pillars = %v, want %v", titles, tt.wantPillars)
			}
			if (got.ShareToken != nil) != tt.wantToken {
				t.Errorf("share token present = %v, want %v", got.ShareToken != nil, tt.wantToken)
			}
		})
	}
}

func TestProfileSummaryHiddenPath(t *testing.T) {
	store, pool := newStore(t)
	ctx := context.Background()

	unlisted := createFixture(t, pool, "unlisted")
	if _, err := store.GetProfileSummary(ctx, unlisted.username, model.AudiencePublic); !errors.Is(err, ErrNotFound) {
		t.Errorf("unlisted path, public: err = %v, want ErrNotFound", err)
	}
	if _, err := store.GetProfileSummary(ctx, unlisted.username, model.AudienceShared); err != nil {
		t.Errorf("unlisted path, shared: unexpected error %v", err)
	}

	private := createFixture(t, pool, "private")
	for _, aud := range []model.Audience{model.AudiencePublic, model.AudienceShared} {
		if _, err := store.GetProfileSummary(ctx, private.username, aud); !errors.Is(err, ErrNotFound) {
			t.Errorf("private path, %s: err = %v, want ErrNotFound", aud, err)
		}
	}
	if _, err := store.GetProfileSummary(ctx, private.username, model.AudienceOwner); err != nil {
		t.Errorf("private path, owner: unexpected error %v", err)
	}
}

func TestProfileSummaryUnknownUser(t *testing.T) {
	store, _ := newStore(t)
	if _, err := store.GetProfileSummary(context.Background(), "no_such_user_x", model.AudienceOwner); !errors.Is(err, ErrNotFound) {
		t.Errorf("err = %v, want ErrNotFound", err)
	}
}

func TestShareTokenMatches(t *testing.T) {
	store, pool := newStore(t)
	ctx := context.Background()
	a := createFixture(t, pool, "public")
	b := createFixture(t, pool, "public")

	cases := []struct {
		name     string
		username string
		token    uuid.UUID
		want     bool
	}{
		{"own token", a.username, a.shareToken, true},
		{"another user's token", a.username, b.shareToken, false},
		{"random token", a.username, uuid.New(), false},
	}
	for _, c := range cases {
		got, err := store.ShareTokenMatches(ctx, c.username, c.token)
		if err != nil {
			t.Fatalf("%s: unexpected error %v", c.name, err)
		}
		if got != c.want {
			t.Errorf("%s: got %v, want %v", c.name, got, c.want)
		}
	}
}

func TestPing(t *testing.T) {
	store, _ := newStore(t)
	if err := store.Ping(context.Background()); err != nil {
		t.Fatalf("ping: %v", err)
	}
}
