<!--
  OfflineBanner — Amber notification bar shown when the device is offline.

  Informs the user that Browse, Graph, and Search still work offline,
  while Chat and Ideate (NIM-powered) need connectivity.
  Dismissible — once closed, stays hidden until the next offline event.
-->
<script lang="ts">
	import { online } from '$lib/stores/online.svelte';

	let dismissed = $state(false);

	// Reset dismissed state when connectivity returns then drops again
	$effect(() => {
		if (online.isOnline) {
			dismissed = false;
		}
	});

	const visible = $derived(!online.isOnline && !dismissed);
</script>

{#if visible}
	<div class="offline-banner" role="alert" aria-live="polite">
		<svg class="offline-icon" viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
			<path
				fill-rule="evenodd"
				d="M8.485 2.495c.673-1.167 2.357-1.167 3.03 0l6.28 10.875c.673 1.167-.17 2.625-1.516 2.625H3.72c-1.345 0-2.189-1.458-1.515-2.625L8.485 2.495zM10 5a.75.75 0 01.75.75v3.5a.75.75 0 01-1.5 0v-3.5A.75.75 0 0110 5zm0 9a1 1 0 100-2 1 1 0 000 2z"
				clip-rule="evenodd"
			/>
		</svg>
		<span class="offline-text">
			You're offline — Browse, Graph, and Search still work. Chat and Ideate need connectivity.
		</span>
		<button
			class="offline-dismiss"
			onclick={() => (dismissed = true)}
			aria-label="Dismiss offline notice"
		>
			<svg viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
				<path
					d="M6.28 5.22a.75.75 0 00-1.06 1.06L8.94 10l-3.72 3.72a.75.75 0 101.06 1.06L10 11.06l3.72 3.72a.75.75 0 101.06-1.06L11.06 10l3.72-3.72a.75.75 0 00-1.06-1.06L10 8.94 6.28 5.22z"
				/>
			</svg>
		</button>
	</div>
{/if}

<style>
	.offline-banner {
		position: fixed;
		top: 0;
		left: 0;
		right: 0;
		z-index: 100;
		display: flex;
		align-items: center;
		gap: 0.5rem;
		padding: 0.625rem 0.75rem;
		background: color-mix(in srgb, var(--color-warning) 15%, var(--color-surface-primary));
		border-bottom: 1px solid color-mix(in srgb, var(--color-warning) 30%, transparent);
		font-size: 0.8125rem;
		color: var(--color-warning);
		animation: slide-down 0.25s ease-out;
	}

	@keyframes slide-down {
		from {
			transform: translateY(-100%);
		}
		to {
			transform: translateY(0);
		}
	}

	.offline-icon {
		width: 1.125rem;
		height: 1.125rem;
		flex-shrink: 0;
	}

	.offline-text {
		flex: 1;
		line-height: 1.4;
	}

	.offline-dismiss {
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
		color: var(--color-warning);
		cursor: pointer;
		flex-shrink: 0;
		transition: background-color 0.15s ease;
	}

	.offline-dismiss:hover {
		background: color-mix(in srgb, var(--color-warning) 15%, transparent);
	}

	.offline-dismiss svg {
		width: 1rem;
		height: 1rem;
	}
</style>
