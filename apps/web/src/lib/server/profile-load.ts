import { error } from '@sveltejs/kit';
import { fetchProfile } from '#lib/api.ts';
import type { ProfileSummary } from '#lib/types.ts';

/**
 * Server-side load for /p/{username}: always the public view, because the
 * server never sees the share token (it lives in the URL fragment). A shared
 * view is fetched afterwards in the browser.
 */
export async function loadPublicProfile(
	fetchFn: typeof fetch,
	username: string
): Promise<{ profile: ProfileSummary }> {
	let result;
	try {
		result = await fetchProfile(fetchFn, username, null);
	} catch {
		error(502, 'The profile service is not available right now.');
	}
	if (result.kind === 'not_found') error(404, 'Profile not found');
	return { profile: result.profile };
}
