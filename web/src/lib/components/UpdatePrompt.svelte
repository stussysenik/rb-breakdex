<!--
  UpdatePrompt — Service worker update notification.

  When a new version of the app is deployed and the service worker
  detects updated assets, this component shows a toast prompting
  the user to refresh. Clicking "Refresh" tells the waiting
  service worker to activate immediately, then reloads the page.
-->
<script lang="ts">
	let updateAvailable = $state(false);
	let registration = $state<ServiceWorkerRegistration | null>(null);

	$effect(() => {
		if (typeof navigator === 'undefined' || !('serviceWorker' in navigator)) return;

		// Listen for the controlling service worker to change (after skipWaiting)
		let refreshing = false;
		navigator.serviceWorker.addEventListener('controllerchange', () => {
			if (refreshing) return;
			refreshing = true;
			window.location.reload();
		});

		// Check for updates on existing registrations
		navigator.serviceWorker.getRegistration().then((reg) => {
			if (!reg) return;

			// If there's already a waiting worker, prompt immediately
			if (reg.waiting) {
				registration = reg;
				updateAvailable = true;
				return;
			}

			// Listen for new workers installing
			reg.addEventListener('updatefound', () => {
				const newWorker = reg.installing;
				if (!newWorker) return;

				newWorker.addEventListener('statechange', () => {
					// Only prompt when the new worker is waiting (installed but not active)
					if (newWorker.state === 'installed' && navigator.serviceWorker.controller) {
						registration = reg;
						updateAvailable = true;
					}
				});
			});
		});
	});

	function applyUpdate() {
		if (registration?.waiting) {
			registration.waiting.postMessage({ type: 'SKIP_WAITING' });
		}
	}

	function dismiss() {
		updateAvailable = false;
	}
</script>

{#if updateAvailable}
	<div class="update-prompt" role="alert" aria-live="polite">
		<span class="update-text">New version available</span>
		<button class="update-refresh" onclick={applyUpdate}>Refresh</button>
		<button class="update-dismiss" onclick={dismiss} aria-label="Dismiss update notice">
			<svg viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
				<path
					d="M6.28 5.22a.75.75 0 00-1.06 1.06L8.94 10l-3.72 3.72a.75.75 0 101.06 1.06L10 11.06l3.72 3.72a.75.75 0 101.06-1.06L11.06 10l3.72-3.72a.75.75 0 00-1.06-1.06L10 8.94 6.28 5.22z"
				/>
			</svg>
		</button>
	</div>
{/if}

<style>
	.update-prompt {
		position: fixed;
		bottom: calc(var(--nav-height) + var(--safe-area-bottom) + 0.75rem);
		left: 50%;
		transform: translateX(-50%);
		z-index: 100;
		display: flex;
		align-items: center;
		gap: 0.75rem;
		padding: 0.625rem 0.75rem;
		background: var(--color-surface-elevated);
		border: 1px solid var(--color-border-hover);
		border-radius: 0.75rem;
		box-shadow: 0 4px 24px rgba(0, 0, 0, 0.4);
		animation: toast-in 0.3s ease-out;
		white-space: nowrap;
	}

	@media (min-width: 1024px) {
		.update-prompt {
			bottom: 1.5rem;
		}
	}

	@keyframes toast-in {
		from {
			opacity: 0;
			transform: translateX(-50%) translateY(1rem);
		}
		to {
			opacity: 1;
			transform: translateX(-50%) translateY(0);
		}
	}

	.update-text {
		font-size: 0.8125rem;
		font-weight: 500;
		color: var(--color-text-primary);
	}

	.update-refresh {
		padding: 0.375rem 0.875rem;
		min-height: 2rem;
		min-width: auto;
		background: var(--color-accent);
		border: none;
		border-radius: 0.5rem;
		color: white;
		font-size: 0.8125rem;
		font-weight: 600;
		cursor: pointer;
		transition: background-color 0.15s ease;
	}

	.update-refresh:hover {
		background: var(--color-accent-hover);
	}

	.update-dismiss {
		display: flex;
		align-items: center;
		justify-content: center;
		width: 1.75rem;
		height: 1.75rem;
		min-height: 1.75rem;
		min-width: 1.75rem;
		padding: 0;
		background: transparent;
		border: none;
		border-radius: 0.375rem;
		color: var(--color-text-muted);
		cursor: pointer;
		transition: color 0.15s ease, background-color 0.15s ease;
	}

	.update-dismiss:hover {
		color: var(--color-text-primary);
		background: var(--color-surface-tertiary);
	}

	.update-dismiss svg {
		width: 1rem;
		height: 1rem;
	}
</style>
