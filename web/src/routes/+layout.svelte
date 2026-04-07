<script lang="ts">
	import { page } from '$app/state';
	import type { Snippet } from 'svelte';
	import '../app.css';
	import SearchBar from '$lib/components/SearchBar.svelte';
	import OfflineBanner from '$lib/components/OfflineBanner.svelte';
	import UpdatePrompt from '$lib/components/UpdatePrompt.svelte';

	interface Props {
		children: Snippet;
	}

	let { children }: Props = $props();

	interface NavItem {
		href: string;
		label: string;
		icon: string;
	}

	const navItems: NavItem[] = [
		{ href: '/', label: 'Home', icon: '&#9632;' },
		{ href: '/browse', label: 'Browse', icon: '&#9776;' },
		{ href: '/graph', label: 'Graph', icon: '&#11044;' },
		{ href: '/query', label: 'Query', icon: '&#128269;' },
		{ href: '/ideate', label: 'Ideate', icon: '&#9889;' }
	];

	function isActive(href: string, pathname: string): boolean {
		if (href === '/') return pathname === '/';
		return pathname.startsWith(href);
	}
</script>

<OfflineBanner />
<UpdatePrompt />

<div class="app-shell">
	<!-- Desktop top nav — hidden on mobile -->
	<header class="top-nav">
		<div class="top-nav-inner">
			<a href="/" class="top-nav-brand">Breakdex</a>

			<nav class="top-nav-links" aria-label="Main navigation">
				{#each navItems as item}
					<a
						href={item.href}
						class="top-nav-link"
						class:active={isActive(item.href, page.url.pathname)}
						aria-current={isActive(item.href, page.url.pathname) ? 'page' : undefined}
					>
						{item.label}
					</a>
				{/each}
			</nav>

			<!-- Search bar in desktop top nav -->
			<div class="top-nav-search">
				<SearchBar />
			</div>
		</div>
	</header>

	<!-- Main content area -->
	<main class="main-content">
		{@render children()}
	</main>

	<!-- Mobile bottom nav — hidden on desktop -->
	<nav class="bottom-nav" aria-label="Main navigation">
		{#each navItems as item}
			<a
				href={item.href}
				class="bottom-nav-item"
				class:active={isActive(item.href, page.url.pathname)}
				aria-current={isActive(item.href, page.url.pathname) ? 'page' : undefined}
			>
				<span class="bottom-nav-icon" aria-hidden="true">{@html item.icon}</span>
				<span class="bottom-nav-label">{item.label}</span>
			</a>
		{/each}
	</nav>
</div>

<style>
	/* ===== App Shell ===== */
	.app-shell {
		display: flex;
		flex-direction: column;
		min-height: 100dvh;
	}

	/* ===== Main Content ===== */
	.main-content {
		flex: 1;
		/* On mobile, leave space for bottom nav */
		padding-bottom: calc(var(--nav-height) + var(--safe-area-bottom));
	}

	@media (min-width: 1024px) {
		.main-content {
			/* On desktop, leave space for top nav only */
			padding-top: var(--nav-height);
			padding-bottom: 0;
		}
	}

	/* ===== Desktop Top Nav ===== */
	.top-nav {
		display: none;
	}

	@media (min-width: 1024px) {
		.top-nav {
			display: block;
			position: fixed;
			top: 0;
			left: 0;
			right: 0;
			z-index: 50;
			height: var(--nav-height);
			background-color: var(--color-nav-bg);
			border-bottom: 1px solid var(--color-border-default);
		}
	}

	.top-nav-inner {
		display: flex;
		align-items: center;
		height: 100%;
		max-width: 80rem;
		margin: 0 auto;
		padding: 0 2rem;
		gap: 2rem;
	}

	.top-nav-brand {
		font-size: 1.25rem;
		font-weight: 700;
		color: var(--color-text-primary);
		text-decoration: none;
		white-space: nowrap;
	}

	.top-nav-links {
		display: flex;
		align-items: center;
		gap: 0.25rem;
	}

	.top-nav-link {
		display: flex;
		align-items: center;
		padding: 0.5rem 1rem;
		min-height: var(--touch-min);
		border-radius: 0.5rem;
		font-size: 0.875rem;
		font-weight: 500;
		color: var(--color-text-secondary);
		text-decoration: none;
		transition: color 0.15s ease, background-color 0.15s ease;
	}

	.top-nav-link:hover {
		color: var(--color-text-primary);
		background-color: var(--color-surface-tertiary);
	}

	.top-nav-link.active {
		color: var(--color-accent);
		background-color: color-mix(in srgb, var(--color-accent) 10%, transparent);
	}

	.top-nav-search {
		flex: 1;
		/* Placeholder for future search bar */
	}

	/* ===== Mobile Bottom Nav ===== */
	.bottom-nav {
		position: fixed;
		bottom: 0;
		left: 0;
		right: 0;
		z-index: 50;
		display: flex;
		align-items: stretch;
		justify-content: space-around;
		height: calc(var(--nav-height) + var(--safe-area-bottom));
		padding-bottom: var(--safe-area-bottom);
		background-color: var(--color-nav-bg);
		border-top: 1px solid var(--color-border-default);
	}

	@media (min-width: 1024px) {
		.bottom-nav {
			display: none;
		}
	}

	.bottom-nav-item {
		display: flex;
		flex-direction: column;
		align-items: center;
		justify-content: center;
		flex: 1;
		min-height: var(--touch-min);
		min-width: var(--touch-min);
		padding: 0.25rem 0;
		color: var(--color-nav-inactive);
		text-decoration: none;
		transition: color 0.15s ease;
		-webkit-tap-highlight-color: transparent;
	}

	.bottom-nav-item:hover {
		color: var(--color-text-secondary);
	}

	.bottom-nav-item.active {
		color: var(--color-nav-active);
	}

	.bottom-nav-icon {
		font-size: 1.25rem;
		line-height: 1;
	}

	.bottom-nav-label {
		font-size: 0.625rem;
		font-weight: 500;
		margin-top: 0.125rem;
	}
</style>
