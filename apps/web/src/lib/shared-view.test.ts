import { describe, expect, it, vi } from 'vitest';
import { loadSharedProfile } from './shared-view';
import type { ProfileSummary } from './types';

const token = '22222222-2222-2222-2222-222222222222';
const shared: ProfileSummary = {
	user_id: 'c0000001-0000-0000-0000-000000000001',
	full_name: 'Alex Morgan',
	username: 'alex_morgan',
	avatar_url: null,
	hybrid_job_title: 'Principal Systems Architect',
	headline: null,
	pillars: []
};

function respond(status: number, audience?: string) {
	return vi.fn<typeof fetch>(async () =>
		new Response(JSON.stringify(status === 200 ? shared : { error: 'x' }), {
			status,
			headers: audience ? { 'x-audience': audience } : {}
		})
	);
}

describe('loadSharedProfile', () => {
	it('does nothing without a token in the fragment', async () => {
		const f = respond(200, 'shared');
		expect(await loadSharedProfile(f, 'alex_morgan', '')).toBeNull();
		expect(f).not.toHaveBeenCalled();
	});

	it('returns the shared view when the API opens the link', async () => {
		expect(await loadSharedProfile(respond(200, 'shared'), 'alex_morgan', `#s=${token}`)).toEqual(shared);
	});

	it('returns null when the token opens nothing (API answers public)', async () => {
		expect(await loadSharedProfile(respond(200, 'public'), 'alex_morgan', `#s=${token}`)).toBeNull();
	});

	it('returns null on 404 and on API errors (keeps whatever is shown)', async () => {
		expect(await loadSharedProfile(respond(404), 'alex_morgan', `#s=${token}`)).toBeNull();
		expect(await loadSharedProfile(respond(500), 'alex_morgan', `#s=${token}`)).toBeNull();
	});
});
