<script lang="ts">
	import type { ProfileSummary } from './types';

	let { profile, shared }: { profile: ProfileSummary; shared: boolean } = $props();
</script>

<article class="card">
	{#if shared}
		<p class="badge">Shared link: includes items the owner shares by link only.</p>
	{/if}

	<header>
		{#if profile.avatar_url}
			<img src={profile.avatar_url} alt={profile.full_name} referrerpolicy="no-referrer" width="72" height="72" />
		{/if}
		<div>
			<h1>{profile.full_name}</h1>
			<p class="username">@{profile.username}</p>
		</div>
	</header>

	<p class="title">{profile.hybrid_job_title}</p>
	{#if profile.headline}
		<p class="headline">{profile.headline}</p>
	{/if}

	<h2 id="pillars-heading">Pillars</h2>
	{#if profile.pillars.length > 0}
		<ul aria-label="Pillars">
			{#each profile.pillars as pillar (pillar.pillar_id)}
				<li>{pillar.title}</li>
			{/each}
		</ul>
	{:else}
		<p class="empty">No pillars to show yet.</p>
	{/if}
</article>

<style>
	.card {
		max-width: 40rem;
		margin: 2rem auto;
		padding: 1.5rem;
		border: 1px solid var(--border);
		border-radius: 0.75rem;
		background: var(--surface);
	}
	header {
		display: flex;
		gap: 1rem;
		align-items: center;
	}
	img {
		border-radius: 50%;
		object-fit: cover;
	}
	h1 {
		margin: 0;
		font-size: 1.5rem;
	}
	h2 {
		font-size: 0.875rem;
		text-transform: uppercase;
		letter-spacing: 0.05em;
		color: var(--muted);
		margin: 1.5rem 0 0.5rem;
	}
	.username,
	.empty {
		margin: 0;
		color: var(--muted);
	}
	.title {
		font-size: 1.125rem;
		font-weight: 600;
		margin: 1rem 0 0.25rem;
	}
	.headline {
		margin: 0;
	}
	ul {
		display: flex;
		flex-wrap: wrap;
		gap: 0.5rem;
		padding: 0;
		margin: 0;
		list-style: none;
	}
	li {
		padding: 0.25rem 0.75rem;
		border-radius: 999px;
		background: var(--chip);
	}
	.badge {
		margin: 0 0 1rem;
		padding: 0.5rem 0.75rem;
		border-radius: 0.5rem;
		background: var(--chip);
		font-size: 0.875rem;
	}
</style>
