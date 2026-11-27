<script lang="ts">
	// Shows a profile: the public card the server rendered, upgraded in the
	// browser to the shared view when the URL fragment holds a share token the
	// API accepts. Used by the page and by its 404 page, because a profile whose
	// primary path is not public answers 404 on the server but can still open
	// through a share link.
	import { afterNavigate } from '$app/navigation';
	import ProfileCard from './ProfileCard.svelte';
	import { readShareToken } from './share-token';
	import { loadSharedProfile } from './shared-view';
	import type { ProfileSummary } from './types';

	let { username, publicProfile }: { username: string; publicProfile: ProfileSummary | null } =
		$props();

	let shared = $state<ProfileSummary | null>(null);
	let checking = $state(false);
	let run = 0;

	async function checkShareLink() {
		const id = ++run;
		shared = null;
		if (!readShareToken(location.hash)) {
			checking = false;
			return;
		}
		checking = true;
		const result = await loadSharedProfile(fetch, username, location.hash);
		if (id !== run) return; // a newer navigation won
		shared = result;
		checking = false;
	}

	afterNavigate(checkShareLink);

	const profile = $derived(shared ?? publicProfile);
</script>

<svelte:window onhashchange={checkShareLink} />

<svelte:head>
	<title>{profile ? `${profile.full_name} · Graph Career` : 'Profile not found · Graph Career'}</title>
</svelte:head>

{#if profile}
	<ProfileCard {profile} shared={shared !== null} />
	{#if checking}
		<p class="status" role="status">Checking share link…</p>
	{/if}
{:else if checking}
	<p class="status" role="status">Opening share link…</p>
{:else}
	<main class="not-found">
		<h1>Profile not found</h1>
		<p>This profile does not exist or is not public.</p>
	</main>
{/if}

<style>
	.status,
	.not-found {
		max-width: 40rem;
		margin: 1rem auto;
		color: var(--muted);
	}
	.not-found {
		margin-top: 2rem;
	}
</style>
