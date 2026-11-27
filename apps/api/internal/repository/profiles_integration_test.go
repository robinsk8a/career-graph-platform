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
	userID     uuid.UUID
	username   string
	pathID     uuid.UUID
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
	return fixture{userID: userID, username: username, pathID: pathID, shareToken: token}
}

// addPath gives the fixture user a second, non-primary career path with the
// given visibility and one unlisted pillar titled "second path pillar".
// It returns the path's ID and share token.
func addPath(t *testing.T, pool *pgxpool.Pool, fx fixture, visibility string) (uuid.UUID, uuid.UUID) {
	t.Helper()
	ctx := context.Background()
	pathID, pillarID := uuid.New(), uuid.New()
	var token uuid.UUID
	err := pool.QueryRow(ctx, `INSERT INTO career.master_career_paths (id, user_id, title, slug, is_primary, visibility_level)
	                           VALUES ($1, $2, 'Second Path', $3, FALSE, $4) RETURNING share_token`,
		pathID, fx.userID, "second-path-"+visibility, visibility).Scan(&token)
	if err != nil {
		t.Fatalf("add path: %v", err)
	}
	for _, q := range []struct {
		sql  string
		args []any
	}{
		{`INSERT INTO career.professional_pillars (id, user_id, title, slug, visibility_level)
		  VALUES ($1, $2, 'second path pillar', $3, 'unlisted')`, []any{pillarID, fx.userID, "second-path-pillar-" + visibility}},
		{`INSERT INTO career.master_paths_pillars (user_id, master_career_path_id, pillar_id, emphasis_weight)
		  VALUES ($1, $2, $3, 5)`, []any{fx.userID, pathID, pillarID}},
	} {
		if _, err := pool.Exec(ctx, q.sql, q.args...); err != nil {
			t.Fatalf("add path: %v\n%s", err, q.sql)
		}
	}
	return pathID, token
}

func deactivate(t *testing.T, pool *pgxpool.Pool, fx fixture) {
	t.Helper()
	if _, err := pool.Exec(context.Background(), `UPDATE career.users SET is_active = FALSE WHERE id = $1`, fx.userID); err != nil {
		t.Fatalf("deactivate: %v", err)
	}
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
			got, err := store.GetProfileSummary(ctx, fx.username, tt.audience, &fx.pathID)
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
	if _, err := store.GetProfileSummary(ctx, unlisted.username, model.AudiencePublic, nil); !errors.Is(err, ErrNotFound) {
		t.Errorf("unlisted path, public: err = %v, want ErrNotFound", err)
	}
	if _, err := store.GetProfileSummary(ctx, unlisted.username, model.AudienceShared, &unlisted.pathID); err != nil {
		t.Errorf("unlisted path, shared: unexpected error %v", err)
	}

	private := createFixture(t, pool, "private")
	for _, aud := range []model.Audience{model.AudiencePublic, model.AudienceShared} {
		if _, err := store.GetProfileSummary(ctx, private.username, aud, &private.pathID); !errors.Is(err, ErrNotFound) {
			t.Errorf("private path, %s: err = %v, want ErrNotFound", aud, err)
		}
	}
	if _, err := store.GetProfileSummary(ctx, private.username, model.AudienceOwner, nil); err != nil {
		t.Errorf("private path, owner: unexpected error %v", err)
	}
}

func TestProfileSummaryUnknownUser(t *testing.T) {
	store, _ := newStore(t)
	if _, err := store.GetProfileSummary(context.Background(), "no_such_user_x", model.AudienceOwner, nil); !errors.Is(err, ErrNotFound) {
		t.Errorf("err = %v, want ErrNotFound", err)
	}
}

func TestResolveShareToken(t *testing.T) {
	store, pool := newStore(t)
	ctx := context.Background()
	a := createFixture(t, pool, "public")
	b := createFixture(t, pool, "public")
	pathB, tokenB := addPath(t, pool, a, "unlisted")
	_, tokenC := addPath(t, pool, a, "private")
	inactive := createFixture(t, pool, "public")
	deactivate(t, pool, inactive)

	cases := []struct {
		name     string
		username string
		token    uuid.UUID
		wantPath uuid.UUID // uuid.Nil = no match
	}{
		{"primary path token", a.username, a.shareToken, a.pathID},
		{"second path token opens that path", a.username, tokenB, pathB},
		{"private path token opens nothing", a.username, tokenC, uuid.Nil},
		{"another user's token", a.username, b.shareToken, uuid.Nil},
		{"random token", a.username, uuid.New(), uuid.Nil},
		{"inactive user's own token", inactive.username, inactive.shareToken, uuid.Nil},
	}
	for _, c := range cases {
		got, ok, err := store.ResolveShareToken(ctx, c.username, c.token)
		if err != nil {
			t.Fatalf("%s: unexpected error %v", c.name, err)
		}
		if ok != (c.wantPath != uuid.Nil) || got != c.wantPath {
			t.Errorf("%s: got %v (ok=%v), want %v", c.name, got, ok, c.wantPath)
		}
	}
}

func TestProfileSummarySharedPathScope(t *testing.T) {
	store, pool := newStore(t)
	ctx := context.Background()
	fx := createFixture(t, pool, "public")
	pathB, _ := addPath(t, pool, fx, "unlisted")

	got, err := store.GetProfileSummary(ctx, fx.username, model.AudienceShared, &pathB)
	if err != nil {
		t.Fatalf("shared, path B: unexpected error %v", err)
	}
	if got.HybridJobTitle != "Second Path" || !equal(pillarTitles(got), []string{"second path pillar"}) {
		t.Errorf("shared, path B: got %q %v, want \"Second Path\" [second path pillar]", got.HybridJobTitle, pillarTitles(got))
	}
	if _, err := store.GetProfileSummary(ctx, fx.username, model.AudiencePublic, &pathB); !errors.Is(err, ErrNotFound) {
		t.Errorf("public, unlisted path B: err = %v, want ErrNotFound", err)
	}
	if _, err := store.GetProfileSummary(ctx, fx.username, model.AudienceShared, nil); !errors.Is(err, ErrNotFound) {
		t.Errorf("shared without a path: err = %v, want ErrNotFound (no fallback to primary)", err)
	}
	other := createFixture(t, pool, "public")
	if _, err := store.GetProfileSummary(ctx, other.username, model.AudienceShared, &pathB); !errors.Is(err, ErrNotFound) {
		t.Errorf("path B under another username: err = %v, want ErrNotFound", err)
	}
}

func TestProfileSummaryInactiveUser(t *testing.T) {
	store, pool := newStore(t)
	ctx := context.Background()
	fx := createFixture(t, pool, "public")
	deactivate(t, pool, fx)

	if _, err := store.GetProfileSummary(ctx, fx.username, model.AudiencePublic, nil); !errors.Is(err, ErrNotFound) {
		t.Errorf("public: err = %v, want ErrNotFound", err)
	}
	if _, err := store.GetProfileSummary(ctx, fx.username, model.AudienceShared, &fx.pathID); !errors.Is(err, ErrNotFound) {
		t.Errorf("shared: err = %v, want ErrNotFound", err)
	}
	if _, err := store.GetProfileSummary(ctx, fx.username, model.AudienceOwner, nil); err != nil {
		t.Errorf("owner: unexpected error %v", err)
	}
}

func TestPing(t *testing.T) {
	store, _ := newStore(t)
	if err := store.Ping(context.Background()); err != nil {
		t.Fatalf("ping: %v", err)
	}
}
