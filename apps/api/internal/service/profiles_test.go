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
	tokenErr     error
	tokenChecks  int
	summaryCalls int
	gotAudience  model.Audience
}

func (f *fakeStore) Ping(context.Context) error { return nil }

func (f *fakeStore) ShareTokenMatches(_ context.Context, _ string, token uuid.UUID) (bool, error) {
	f.tokenChecks++
	if f.tokenErr != nil {
		return false, f.tokenErr
	}
	return token == f.validToken, nil
}

func (f *fakeStore) GetProfileSummary(_ context.Context, username string, audience model.Audience) (model.ProfileSummary, error) {
	f.summaryCalls++
	f.gotAudience = audience
	return model.ProfileSummary{Username: username}, nil
}

func TestResolveAudience(t *testing.T) {
	valid := uuid.New()
	tests := []struct {
		name        string
		token       string
		want        model.Audience
		tokenChecks int
	}{
		{"no token is public", "", model.AudiencePublic, 0},
		{"malformed token is public, no query", "not-a-uuid", model.AudiencePublic, 0},
		{"unknown token is public", uuid.NewString(), model.AudiencePublic, 1},
		{"valid token is shared", valid.String(), model.AudienceShared, 1},
		{"caller cannot ask for owner", "owner", model.AudiencePublic, 0},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			store := &fakeStore{validToken: valid}
			got, err := NewProfiles(store).ResolveAudience(context.Background(), "alex_morgan", tt.token)
			if err != nil {
				t.Fatalf("unexpected error: %v", err)
			}
			if got != tt.want {
				t.Errorf("audience = %q, want %q", got, tt.want)
			}
			if store.tokenChecks != tt.tokenChecks {
				t.Errorf("token checks = %d, want %d", store.tokenChecks, tt.tokenChecks)
			}
		})
	}
}

func TestResolveAudienceNeverReturnsOwner(t *testing.T) {
	store := &fakeStore{validToken: uuid.New()}
	for _, token := range []string{"", "owner", store.validToken.String(), uuid.NewString()} {
		got, _ := NewProfiles(store).ResolveAudience(context.Background(), "alex_morgan", token)
		if got == model.AudienceOwner {
			t.Fatalf("token %q resolved to owner; owner needs authentication", token)
		}
	}
}

func TestResolveAudiencePropagatesStoreErrors(t *testing.T) {
	store := &fakeStore{tokenErr: errors.New("db down")}
	if _, err := NewProfiles(store).ResolveAudience(context.Background(), "alex_morgan", uuid.NewString()); err == nil {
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

func TestSummaryPassesResolvedAudience(t *testing.T) {
	valid := uuid.New()
	store := &fakeStore{validToken: valid}
	_, audience, err := NewProfiles(store).Summary(context.Background(), "alex_morgan", valid.String())
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if audience != model.AudienceShared || store.gotAudience != model.AudienceShared {
		t.Errorf("audience = %q, store got %q, want shared", audience, store.gotAudience)
	}
}
