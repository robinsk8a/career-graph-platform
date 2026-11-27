import { defineEnvVars } from '@sveltejs/kit/env';

export const variables = defineEnvVars({
	API_URL: {
		description: 'Base URL the web server uses to reach the Go API (server side only).',
		schema: (value) => {
			const url = value || 'http://localhost:8080';
			new URL(url); // throws on a malformed value
			return url.replace(/\/+$/, '');
		}
	}
});
