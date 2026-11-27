import { fetchProfile } from './api';
import { readShareToken } from './share-token';
import type { ProfileSummary } from './types';

/**
 * Runs in the browser after the public page has rendered. If the location
 * hash carries a share token that the API accepts, returns the shared view;
 * otherwise null, and the page keeps showing what it already shows. A dead
 * link looks the same as no link (decided in slice 2).
 */
export async function loadSharedProfile(
	fetchFn: typeof fetch,
	username: string,
	hash: string
): Promise<ProfileSummary | null> {
	const token = readShareToken(hash);
	if (!token) return null;
	try {
		const result = await fetchProfile(fetchFn, username, token);
		return result.kind === 'ok' && result.audience === 'shared' ? result.profile : null;
	} catch {
		return null;
	}
}
