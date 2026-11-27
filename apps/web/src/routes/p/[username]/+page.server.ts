import { loadPublicProfile } from '#lib/server/profile-load.ts';
import type { PageServerLoad } from './$types';

export const load: PageServerLoad = ({ fetch, params }) => loadPublicProfile(fetch, params.username);
