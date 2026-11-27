// Mirrors apps/api/internal/model (JSON field names).

export type Audience = 'owner' | 'shared' | 'public';

export interface PillarBadge {
	pillar_id: string;
	title: string;
	emphasis: number;
	sort_order: number;
}

export interface ProfileSummary {
	user_id: string;
	full_name: string;
	username: string;
	avatar_url: string | null;
	hybrid_job_title: string;
	headline: string | null;
	pillars: PillarBadge[];
	/** Owner only; the web app never displays it. */
	share_token?: string;
}
