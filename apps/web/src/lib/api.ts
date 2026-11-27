// Client for the Go API (apps/api). Always same-origin /v1/... paths: the
// browser goes through the Vite dev proxy or the production reverse proxy,
// and server-side fetches are rewritten in hooks.server.ts.

import type { Audience, ProfileSummary } from './types';

/** Must match apps/api/internal/handler.ShareTokenHeader. */
export const SHARE_TOKEN_HEADER = 'X-Share-Token';

// Same rule as career.users.username and the API's usernamePattern.
const USERNAME = /^[a-z0-9_]{3,30}$/;

export type ProfileResult =
	| { kind: 'ok'; profile: ProfileSummary; audience: Audience }
	| { kind: 'not_found' };

export class ApiError extends Error {
	constructor(readonly status: number) {
		super(`API responded ${status}`);
		this.name = 'ApiError';
	}
}

/**
 * Fetches the profile summary card. The token, if any, goes in a header and
 * never in the URL. A malformed username is answered as not found without a
 * request.
 */
export async function fetchProfile(
	fetchFn: typeof fetch,
	username: string,
	shareToken: string | null
): Promise<ProfileResult> {
	if (!USERNAME.test(username)) return { kind: 'not_found' };

	const headers: Record<string, string> = { accept: 'application/json' };
	if (shareToken) headers[SHARE_TOKEN_HEADER] = shareToken;

	const res = await fetchFn(`/v1/profiles/${username}`, { headers });
	if (res.status === 404) return { kind: 'not_found' };
	if (!res.ok) throw new ApiError(res.status);

	const audience = (res.headers.get('x-audience') ?? 'public') as Audience;
	return { kind: 'ok', profile: (await res.json()) as ProfileSummary, audience };
}
