import { describe, expect, it } from 'vitest';
import { readShareToken } from './share-token';

const token = '22222222-2222-2222-2222-222222222222';

describe('readShareToken', () => {
	it('reads the token from #s=<uuid>', () => {
		expect(readShareToken(`#s=${token}`)).toBe(token);
	});

	it('accepts the hash without the leading #', () => {
		expect(readShareToken(`s=${token}`)).toBe(token);
	});

	it('normalises upper case to lower case', () => {
		expect(readShareToken(`#s=${token.toUpperCase().replace(/2/g, 'A')}`)).toBe(
			token.replace(/2/g, 'a')
		);
	});

	it.each([
		['empty hash', ''],
		['bare #', '#'],
		['other key', `#t=${token}`],
		['not a uuid', '#s=not-a-uuid'],
		['uuid with extra text', `#s=${token}x`],
		['script injection', '#s=<script>alert(1)</script>']
	])('returns null for %s', (_name, hash) => {
		expect(readShareToken(hash)).toBeNull();
	});
});
