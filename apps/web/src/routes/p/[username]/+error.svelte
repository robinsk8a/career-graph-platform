<script lang="ts">
	import { page } from '$app/state';
	import ProfileView from '#lib/ProfileView.svelte';
</script>

{#if page.status === 404}
	<!-- Not public, but a share link in the fragment may still open it. -->
	<ProfileView username={page.params.username ?? ''} publicProfile={null} />
{:else}
	<main>
		<h1>Something went wrong</h1>
		<p>{page.error?.message}</p>
	</main>
{/if}
