<script lang="ts">
	import ProfileView from '#lib/ProfileView.svelte';
	import type { PageProps } from './$types';

	let { data, params }: PageProps = $props();
</script>

<ProfileView username={params.username} publicProfile={data.profile} />
