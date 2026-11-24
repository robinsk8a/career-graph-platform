package model

import "github.com/google/uuid"

// PillarBadge is one pillar shown on the profile summary card.
type PillarBadge struct {
	PillarID  uuid.UUID `json:"pillar_id"`
	Title     string    `json:"title"`
	Emphasis  int       `json:"emphasis"`
	SortOrder float64   `json:"sort_order"`
}

// ProfileSummary is the "6-second scan" card: who the person is, their
// primary career path and the pillars behind it.
type ProfileSummary struct {
	UserID         uuid.UUID     `json:"user_id"`
	FullName       string        `json:"full_name"`
	Username       string        `json:"username"`
	AvatarURL      *string       `json:"avatar_url"`
	HybridJobTitle string        `json:"hybrid_job_title"`
	Headline       *string       `json:"headline"`
	Pillars        []PillarBadge `json:"pillars"`
	// ShareToken unlocks unlisted content, so it is only ever filled for the
	// owner and omitted from every other response.
	ShareToken *uuid.UUID `json:"share_token,omitempty"`
}
