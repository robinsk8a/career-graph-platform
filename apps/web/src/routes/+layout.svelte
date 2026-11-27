<script lang="ts">
	let { children } = $props();
</script>

{@render children()}

<style>
	:global(:root) {
		--bg: #f7f7f8;
		--surface: #ffffff;
		--text: #1c1c1f;
		--muted: #5f6068;
		--border: #e2e2e6;
		--chip: #eef0f4;
		color-scheme: light dark;
	}
	@media (prefers-color-scheme: dark) {
		:global(:root) {
			--bg: #141416;
			--surface: #1d1d21;
			--text: #ececef;
			--muted: #a0a1aa;
			--border: #2e2e34;
			--chip: #2a2b31;
		}
	}
	:global(body) {
		margin: 0;
		padding: 0 1rem;
		background: var(--bg);
		color: var(--text);
		font-family: system-ui, -apple-system, 'Segoe UI', sans-serif;
		line-height: 1.5;
	}
</style>
