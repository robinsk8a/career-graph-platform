/**
 * Server-side fetches of same-origin /v1/... paths go straight to the Go API
 * (API_URL), so the same client code works on the server and in the browser.
 * Anything else is left alone (returns null).
 */
export function toApiRequest(request: Request, appOrigin: string, apiUrl: string): Request | null {
	const url = new URL(request.url);
	if (url.origin !== appOrigin || !url.pathname.startsWith('/v1/')) return null;
	return new Request(`${apiUrl}${url.pathname}${url.search}`, request);
}
