import { describe, expect, it } from 'vitest';
import { toApiRequest } from './api-proxy';

const app = 'http://localhost:5173';
const api = 'http://api:8080';

describe('toApiRequest', () => {
	it('rewrites same-origin /v1 requests to the API, keeping path, query and headers', () => {
		const req = new Request(`${app}/v1/profiles/alex_morgan?x=1`, { headers: { accept: 'application/json' } });
		const out = toApiRequest(req, app, api);
		expect(out?.url).toBe(`${api}/v1/profiles/alex_morgan?x=1`);
		expect(out?.headers.get('accept')).toBe('application/json');
	});

	it.each([
		['another origin', 'https://example.com/v1/profiles/alex_morgan'],
		['a non-API path', `${app}/p/alex_morgan`],
		['a lookalike prefix', `${app}/v10/profiles`]
	])('leaves %s alone', (_name, url) => {
		expect(toApiRequest(new Request(url), app, api)).toBeNull();
	});
});
