import adapter from '@sveltejs/adapter-node';
import { sveltekit } from '@sveltejs/kit/vite';
import { svelteTesting } from '@testing-library/svelte/vite';
import { defineConfig } from 'vitest/config';

// The browser always calls /v1/... on its own origin, so the API needs no
// CORS. In development Vite forwards those calls to the Go API; in
// production the reverse proxy does the same. Server-side fetches are
// rewritten in src/hooks.server.ts.
const apiUrl = process.env.API_URL || 'http://localhost:8080';

export default defineConfig({
	plugins: [sveltekit({ adapter: adapter() }), svelteTesting()],
	server: {
		proxy: { '/v1': { target: apiUrl } }
	},
	test: {
		include: ['src/**/*.test.ts'],
		environment: 'node'
	}
});
