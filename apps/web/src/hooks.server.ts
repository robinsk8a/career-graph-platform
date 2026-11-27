import type { HandleFetch } from '@sveltejs/kit/hooks';
import { API_URL } from '$app/env/private';
import { toApiRequest } from '#lib/server/api-proxy.ts';

export const handleFetch: HandleFetch = ({ event, request, fetch }) =>
	fetch(toApiRequest(request, event.url.origin, API_URL) ?? request);
