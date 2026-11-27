// @vitest-environment jsdom
import { render, screen, within } from '@testing-library/svelte';
import { describe, expect, it } from 'vitest';
import ProfileCard from './ProfileCard.svelte';
import type { ProfileSummary } from './types';

const base: ProfileSummary = {
	user_id: 'c0000001-0000-0000-0000-000000000001',
	full_name: 'Alex Morgan',
	username: 'alex_morgan',
	avatar_url: null,
	hybrid_job_title: 'Hybrid Systems & Product Engineer',
	headline: 'Building systems people enjoy using',
	pillars: [
		{ pillar_id: 'e7000001-0000-0000-0000-000000000001', title: 'Backend Systems', emphasis: 9, sort_order: 1 },
		{ pillar_id: 'e7000001-0000-0000-0000-000000000002', title: 'Product Design', emphasis: 6, sort_order: 2 }
	]
};

describe('ProfileCard', () => {
	it('shows name, username, title and headline', () => {
		render(ProfileCard, { profile: base, shared: false });
		expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Alex Morgan');
		expect(screen.getByText('@alex_morgan')).toBeTruthy();
		expect(screen.getByText('Hybrid Systems & Product Engineer')).toBeTruthy();
		expect(screen.getByText('Building systems people enjoy using')).toBeTruthy();
	});

	it('lists pillars in the order the API returns them', () => {
		render(ProfileCard, { profile: base, shared: false });
		const items = within(screen.getByRole('list', { name: 'Pillars' })).getAllByRole('listitem');
		expect(items.map((li) => li.textContent?.trim())).toEqual(['Backend Systems', 'Product Design']);
	});

	it('says so when there are no visible pillars', () => {
		render(ProfileCard, { profile: { ...base, pillars: [] }, shared: false });
		expect(screen.queryByRole('list', { name: 'Pillars' })).toBeNull();
		expect(screen.getByText('No pillars to show yet.')).toBeTruthy();
	});

	it('labels the shared view and only the shared view', () => {
		const { unmount } = render(ProfileCard, { profile: base, shared: true });
		expect(screen.getByText(/shared link/i)).toBeTruthy();
		unmount();
		render(ProfileCard, { profile: base, shared: false });
		expect(screen.queryByText(/shared link/i)).toBeNull();
	});

	it('shows the avatar without sending a referrer', () => {
		render(ProfileCard, { profile: { ...base, avatar_url: 'https://images.example.com/a.jpg' }, shared: false });
		const img = screen.getByRole('img', { name: 'Alex Morgan' });
		expect(img.getAttribute('src')).toBe('https://images.example.com/a.jpg');
		expect(img.getAttribute('referrerpolicy')).toBe('no-referrer');
	});

	it('never renders a share token, even if one is present', () => {
		const { container } = render(ProfileCard, {
			profile: { ...base, share_token: '22222222-2222-2222-2222-222222222222' },
			shared: false
		});
		expect(container.innerHTML).not.toContain('22222222-2222');
	});
});
