/**
 * Reactive online/offline state for the Breakdex PWA.
 *
 * Uses Svelte 5 runes in a .svelte.ts module so any component can
 * import `online` as a reactive signal.
 *
 * Usage:
 *   import { online } from '$lib/stores/online.svelte';
 *   // In a template: {online.isOnline ? 'Online' : 'Offline'}
 *
 * SSR-safe: defaults to `true` on the server; binds browser events
 * only when `window` is available.
 */

let isOnline = $state(true);

if (typeof window !== 'undefined') {
	isOnline = navigator.onLine;

	window.addEventListener('online', () => {
		isOnline = true;
	});

	window.addEventListener('offline', () => {
		isOnline = false;
	});
}

export const online = {
	get isOnline() {
		return isOnline;
	}
};
