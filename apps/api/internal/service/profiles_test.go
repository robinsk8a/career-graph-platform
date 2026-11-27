package service

import (
	"context"
	"errors"
	"testing"

	"github.com/google/uuid"

	"github.com/robinsk8a/career-graph-platform/apps/api/internal/model"
)

// fakeStore records what the service asked the database for.
type fakeStore struct {
	validToken   uuid.UUID
	validPath    uuid.UUID
	tokenErr     error
	tokenChecks  int
	summaryCalls int
	gotAudience  model.Audience
	gotPath      *uuid.UUID
}

func (f *fakeStore) Ping(context.Context) error { return nil }

func (f *fakeStore) ResolveShareToken(_ context.Context, _ string, token uuid.UUID) (uuid.UUID, bool, error) {
	f.tokenChecks++
	if f.tokenErr != nil {
		return uuid.Nil, false, f.tokenErr
	}
	if token != f.validToken {
		return uuid.Nil, false, nil
	}
	return f.validPath, true, nil
}

func (f *fakeStore) GetProfileSummary(_ context.Context, username string, audience model.Audience, pathID *uuid.UUID) (model.ProfileSummary, error) {
	f.summaryCalls++
	f.gotAudience = audience
	f.gotPath = pathID
	return model.ProfileSummary{Username: username}, nil
}

func TestResolveViewer(t *testing.T) {
	valid, path := uuid.New(), uuid.New()
	tests := []struct {
		name        string
		token       string
		want        model.Audience
		wantPath    bool
		tokenChecks int
	}{
		{"no token is public", "", model.AudiencePublic, false, 0},
		{"malformed token is public, no query", "not-a-uuid", model.AudiencePublic, false, 0},
		{"unknown token is public", uuid.NewString(), model.AudiencePublic, false, 1},
		{"valid token is shared, scoped to its path", valid.String(), model.AudienceShared, true, 1},
		{"caller cannot ask for owner", "owner", model.AudiencePublic, false, 0},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			store := &fakeStore{validToken: valid, validPath: path}
			got, err := NewProfiles(store).ResolveViewer(context.Background(), "alex_morgan", tt.token)
			if err != nil {
				t.Fatalf("unexpected error: %v", err)
			}
			if got.Audience != tt.want {
				t.Errorf("audience = %q, want %q", got.Audience, tt.want)
			}
			if tt.wantPath && (got.PathID == nil || *got.PathID != path) {
				t.Errorf("path = %v, want %v", got.PathID, path)
			}
			if !tt.wantPath && got.PathID != nil {
				t.Errorf("path = %v, want nil (primary path)", *got.PathID)
			}
			if store.tokenChecks != tt.tokenChecks {
				t.Errorf("token checks = %d, want %d", store.tokenChecks, tt.tokenChecks)
			}
		})
	}
}

func TestResolveViewerNeverReturnsOwner(t *testing.T) {
	store := &fakeStore{validToken: uuid.New(), validPath: uuid.New()}
	for _, token := range []string{"", "owner", store.validToken.String(), uuid.NewString()} {
		got, _ := NewProfiles(store).ResolveViewer(context.Background(), "alex_morgan", token)
		if got.Audience == model.AudienceOwner {
			t.Fatalf("token %q resolved to owner; owner needs authentication", token)
		}
	}
}

func TestResolveViewerPropagatesStoreErrors(t *testing.T) {
	store := &fakeStore{tokenErr: errors.New("db down")}
	if _, err := NewProfiles(store).ResolveViewer(context.Background(), "alex_morgan", uuid.NewString()); err == nil {
		t.Fatal("expected the database error to be returned, got nil")
	}
}

func TestSummaryRejectsMalformedUsernamesWithoutQuerying(t *testing.T) {
	for _, username := range []string{"", "ab", "Alex", "alex-morgan", "a_very_long_username_that_goes_past_30", "x' OR '1'='1"} {
		store := &fakeStore{}
		_, _, err := NewProfiles(store).Summary(context.Background(), username, "")
		if !errors.Is(err, ErrNotFound) {
			t.Errorf("username %q: err = %v, want ErrNotFound", username, err)
		}
		if store.summaryCalls != 0 || store.tokenChecks != 0 {
			t.Errorf("username %q reached the database", username)
		}
	}
}

func TestSummaryPassesResolvedViewer(t *testing.T) {
	valid, path := uuid.New(), uuid.New()
	store := &fakeStore{validToken: valid, validPath: path}
	_, audience, err := NewProfiles(store).Summary(context.Background(), "alex_morgan", valid.String())
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if audience != model.AudienceShared || store.gotAudience != model.AudienceShared {
		t.Errorf("audience = %q, store got %q, want shared", audience, store.gotAudience)
	}
	if store.gotPath == nil || *store.gotPath != path {
		t.Errorf("store got path %v, want the token's path %v", store.gotPath, path)
	}
}

func TestSummaryWithoutTokenUsesPrimaryPath(t *testing.T) {
	store := &fakeStore{}
	if _, _, err := NewProfiles(store).Summary(context.Background(), "alex_morgan", ""); err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if store.gotAudience != model.AudiencePublic || store.gotPath != nil {
		t.Errorf("store got %q / %v, want public / nil", store.gotAudience, store.gotPath)
	}
}
