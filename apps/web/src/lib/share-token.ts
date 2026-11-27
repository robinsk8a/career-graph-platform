// Share links carry the token in the URL fragment: /p/{username}#s=<token>.
// Browsers never send the fragment to any server (not in the request, not in
// the Referer header), so the token stays out of every access log. The page
// reads it here and passes it to the API in the X-Share-Token header.

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

/** Returns the share token in a location hash, or null if there is no valid one. */
export function readShareToken(hash: string): string | null {
	const params = new URLSearchParams(hash.startsWith('#') ? hash.slice(1) : hash);
	const token = params.get('s')?.toLowerCase() ?? '';
	return UUID.test(token) ? token : null;
}
