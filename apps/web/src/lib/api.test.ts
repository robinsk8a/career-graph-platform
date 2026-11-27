import { describe, expect, it, vi } from 'vitest';
import { ApiError, fetchProfile, SHARE_TOKEN_HEADER } from './api';
import type { ProfileSummary } from './types';

const profile: ProfileSummary = {
	user_id: 'c0000001-0000-0000-0000-000000000001',
	full_name: 'Alex Morgan',
	username: 'alex_morgan',
	avatar_url: null,
	hybrid_job_title: 'Hybrid Systems & Product Engineer',
	headline: null,
	pillars: []
};
const token = '22222222-2222-2222-2222-222222222222';

function fakeFetch(status: number, body: unknown, headers: Record<string, string> = {}) {
	return vi.fn<typeof fetch>(async () =>
		new Response(JSON.stringify(body), {
			status,
			headers: { 'content-type': 'application/json', ...headers }
		})
	);
}

function sentRequest(f: ReturnType<typeof fakeFetch>) {
	const [url, init] = f.mock.calls[0];
	return { url: String(url), headers: new Headers(init?.headers) };
}

describe('fetchProfile', () => {
	it('calls the same-origin API path without a token', async () => {
		const f = fakeFetch(200, profile, { 'x-audience': 'public' });
		const result = await fetchProfile(f, 'alex_morgan', null);

		const { url, headers } = sentRequest(f);
		expect(url).toBe('/v1/profiles/alex_morgan');
		expect(headers.has(SHARE_TOKEN_HEADER)).toBe(false);
		expect(result).toEqual({ kind: 'ok', profile, audience: 'public' });
	});

	it('sends the token in the header only, never in the URL', async () => {
		const f = fakeFetch(200, profile, { 'x-audience': 'shared' });
		const result = await fetchProfile(f, 'alex_morgan', token);

		const { url, headers } = sentRequest(f);
		expect(headers.get(SHARE_TOKEN_HEADER)).toBe(token);
		expect(url).not.toContain(token);
		expect(result).toMatchObject({ kind: 'ok', audience: 'shared' });
	});

	it('treats a missing audience header as public', async () => {
		const result = await fetchProfile(fakeFetch(200, profile), 'alex_morgan', null);
		expect(result).toMatchObject({ kind: 'ok', audience: 'public' });
	});

	it('maps 404 to not_found', async () => {
		const result = await fetchProfile(fakeFetch(404, { error: 'profile not found' }), 'nobody_here', null);
		expect(result).toEqual({ kind: 'not_found' });
	});

	it.each(['', 'ab', 'Alex', 'alex-morgan', '../healthz', 'a/b', 'x'.repeat(31)])(
		'rejects the malformed username %j without a request',
		async (username) => {
			const f = fakeFetch(200, profile);
			expect(await fetchProfile(f, username, null)).toEqual({ kind: 'not_found' });
			expect(f).not.toHaveBeenCalled();
		}
	);

	it('throws ApiError on other statuses', async () => {
		await expect(fetchProfile(fakeFetch(500, { error: 'internal error' }), 'alex_morgan', null)).rejects.toBeInstanceOf(
			ApiError
		);
	});
});
