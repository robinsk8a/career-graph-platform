import { isHttpError } from '@sveltejs/kit';
import { describe, expect, it, vi } from 'vitest';
import { loadPublicProfile } from './profile-load';

function respond(status: number, body: unknown = {}) {
	return vi.fn<typeof fetch>(async () => new Response(JSON.stringify(body), { status }));
}

async function thrown(p: Promise<unknown>) {
	try {
		await p;
	} catch (e) {
		return e;
	}
	throw new Error('expected the load to throw');
}

describe('loadPublicProfile', () => {
	it('returns the public profile', async () => {
		const profile = { username: 'alex_morgan', pillars: [] };
		expect(await loadPublicProfile(respond(200, profile), 'alex_morgan')).toEqual({ profile });
	});

	it('never sends a share token (the server cannot see the fragment)', async () => {
		const f = respond(200, { username: 'alex_morgan', pillars: [] });
		await loadPublicProfile(f, 'alex_morgan');
		expect(new Headers(f.mock.calls[0][1]?.headers).has('x-share-token')).toBe(false);
	});

	it('answers 404 for an unknown or hidden profile', async () => {
		const e = await thrown(loadPublicProfile(respond(404), 'nobody_here'));
		expect(isHttpError(e, 404)).toBe(true);
	});

	it('answers 502 when the API fails, without its details', async () => {
		const e = await thrown(loadPublicProfile(respond(500, { error: 'pg: connection refused' }), 'alex_morgan'));
		expect(isHttpError(e, 502)).toBe(true);
		expect(JSON.stringify(e)).not.toContain('connection refused');
	});
});
