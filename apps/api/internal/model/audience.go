// Package model holds the domain types shared by the API layers.
package model

// Audience decides what a request is allowed to see. It is always resolved by
// the server from who is asking, never accepted from the caller.
type Audience string

const (
	// AudienceOwner sees everything. Reserved for the authenticated owner
	// (authentication is not built yet, so nothing resolves to it today).
	AudienceOwner Audience = "owner"
	// AudienceShared sees public + unlisted items: someone holding the
	// owner's share link.
	AudienceShared Audience = "shared"
	// AudiencePublic sees public items only: anyone else.
	AudiencePublic Audience = "public"
)
