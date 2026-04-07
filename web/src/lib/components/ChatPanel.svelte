<!--
  ChatPanel — AI-powered architecture chat using NIM / OpenAI-compatible API.

  Mobile: slide-up drawer from bottom (80% height, like iOS sheet).
  Desktop: sidebar panel, 400px wide.

  Features:
  - Streaming SSE responses rendered character by character
  - localStorage persistence with graceful fallback
  - Offline detection and error state handling
  - Auto-scroll to latest message
-->
<script lang="ts">
	import { search } from '$lib/search';

	interface Props {
		/** Whether the panel is open */
		open: boolean;
		/** Callback to close the panel */
		onclose: () => void;
		/** Optional pre-loaded message to auto-send when panel opens (task 9.7: tap-to-explore) */
		initialMessage?: string;
	}

	let { open, onclose, initialMessage = '' }: Props = $props();

	/** Track which initial message we've already auto-sent to avoid duplicates */
	let lastSentInitial = $state('');

	interface ChatMessage {
		role: 'user' | 'assistant' | 'system';
		content: string;
	}

	const STORAGE_KEY = 'breakdex-brain-chat';

	let messages = $state<ChatMessage[]>([]);
	let inputText = $state('');
	let isStreaming = $state(false);
	let errorMessage = $state<string | null>(null);
	let isOnline = $state(true);
	let messagesContainer = $state<HTMLDivElement | null>(null);
	let inputEl = $state<HTMLTextAreaElement | null>(null);

	/** Load conversation from localStorage on mount */
	$effect(() => {
		try {
			const stored = localStorage.getItem(STORAGE_KEY);
			if (stored) {
				messages = JSON.parse(stored);
			}
		} catch {
			// localStorage unavailable or corrupt — start fresh
		}

		// Online/offline detection
		const handleOnline = () => (isOnline = true);
		const handleOffline = () => (isOnline = false);
		isOnline = typeof navigator !== 'undefined' ? navigator.onLine : true;
		window.addEventListener('online', handleOnline);
		window.addEventListener('offline', handleOffline);

		return () => {
			window.removeEventListener('online', handleOnline);
			window.removeEventListener('offline', handleOffline);
		};
	});

	/** Persist messages to localStorage after each change */
	$effect(() => {
		if (messages.length === 0) return;
		try {
			localStorage.setItem(STORAGE_KEY, JSON.stringify(messages));
		} catch {
			// Quota exceeded — continue in-memory only
		}
	});

	/** Auto-scroll to bottom when messages change */
	$effect(() => {
		// Track messages length to trigger scroll
		const _len = messages.length;
		const _streaming = isStreaming;
		if (messagesContainer) {
			// Use requestAnimationFrame so DOM has updated
			requestAnimationFrame(() => {
				messagesContainer?.scrollTo({
					top: messagesContainer.scrollHeight,
					behavior: 'smooth'
				});
			});
		}
	});

	/** Focus input when panel opens */
	$effect(() => {
		if (open) {
			requestAnimationFrame(() => inputEl?.focus());
		}
	});

	/** Auto-send initialMessage when panel opens (task 9.7: tap-to-explore) */
	$effect(() => {
		if (open && initialMessage && initialMessage !== lastSentInitial) {
			lastSentInitial = initialMessage;
			// Clear previous conversation for fresh exploration context
			messages = [];
			// Delay slightly to ensure DOM is ready
			requestAnimationFrame(() => {
				inputText = initialMessage;
				sendMessage();
			});
		}
	});

	/**
	 * Find relevant components to include as context.
	 * Uses the search index to find components related to the user's message.
	 */
	function findContextComponents(message: string): string[] {
		const results = search(message);
		return results
			.slice(0, 10)
			.filter((r) => (r.score ?? 1) < 0.6)
			.map((r) => r.item.component.name);
	}

	/**
	 * Send message and stream the response.
	 */
	async function sendMessage() {
		const text = inputText.trim();
		if (!text || isStreaming) return;

		if (!isOnline) {
			errorMessage = 'Chat requires an internet connection. Browse and search work offline.';
			return;
		}

		errorMessage = null;
		const userMessage: ChatMessage = { role: 'user', content: text };
		messages = [...messages, userMessage];
		inputText = '';

		// Auto-resize textarea back
		if (inputEl) inputEl.style.height = '2.75rem';

		const contextComponents = findContextComponents(text);

		// Prepare history (last 10 messages to stay within limits)
		const history = messages.slice(-10).map(({ role, content }) => ({ role, content }));

		// Add placeholder assistant message for streaming
		const assistantMessage: ChatMessage = { role: 'assistant', content: '' };
		messages = [...messages, assistantMessage];
		isStreaming = true;

		try {
			const response = await fetch('/api/chat', {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({
					message: text,
					contextComponents,
					history: history.slice(0, -1) // exclude the just-added user message from history
				})
			});

			if (!response.ok) {
				// Remove the empty assistant message
				messages = messages.slice(0, -1);
				isStreaming = false;

				if (response.status === 503) {
					errorMessage =
						'Chat requires an AI provider. Configure NIM_API_KEY in your deployment.';
				} else if (response.status === 502) {
					errorMessage = 'AI provider temporarily unavailable. Try again shortly.';
				} else if (response.status === 429) {
					const retryAfter = response.headers.get('Retry-After');
					errorMessage = `Rate limit exceeded. Try again in ${retryAfter ?? 'a few'} minutes.`;
				} else {
					errorMessage = `Error: ${response.statusText || 'Unknown error'}`;
				}
				return;
			}

			// Read SSE stream
			const reader = response.body?.getReader();
			const decoder = new TextDecoder();

			if (!reader) {
				messages = messages.slice(0, -1);
				isStreaming = false;
				errorMessage = 'Failed to read response stream.';
				return;
			}

			let buffer = '';
			while (true) {
				const { done, value } = await reader.read();
				if (done) break;

				buffer += decoder.decode(value, { stream: true });
				const lines = buffer.split('\n');
				// Keep the last potentially incomplete line in the buffer
				buffer = lines.pop() ?? '';

				for (const line of lines) {
					if (line.startsWith('data: ')) {
						const data = line.slice(6).trim();
						if (data === '[DONE]') continue;

						try {
							const parsed = JSON.parse(data);
							const delta = parsed.choices?.[0]?.delta?.content;
							if (delta) {
								// Update the last message (assistant) in place
								const updated = [...messages];
								const last = updated[updated.length - 1];
								updated[updated.length - 1] = {
									...last,
									content: last.content + delta
								};
								messages = updated;
							}
						} catch {
							// Skip malformed SSE data
						}
					}
				}
			}
		} catch (err) {
			// Remove empty assistant message on network error
			if (messages.length > 0 && messages[messages.length - 1].content === '') {
				messages = messages.slice(0, -1);
			}
			errorMessage = 'Connection lost. Your search still works offline.';
		} finally {
			isStreaming = false;
		}
	}

	function clearChat() {
		messages = [];
		try {
			localStorage.removeItem(STORAGE_KEY);
		} catch {
			// Ignore
		}
	}

	function dismissError() {
		errorMessage = null;
	}

	function handleInputKeydown(e: KeyboardEvent) {
		if (e.key === 'Enter' && !e.shiftKey) {
			e.preventDefault();
			sendMessage();
		}
	}

	function autoResize(e: Event) {
		const el = e.target as HTMLTextAreaElement;
		el.style.height = '2.75rem';
		el.style.height = Math.min(el.scrollHeight, 120) + 'px';
	}
</script>

{#if open}
	<!-- Backdrop -->
	<!-- svelte-ignore a11y_no_static_element_interactions -->
	<div class="chat-backdrop" onclick={onclose} onkeydown={() => {}}></div>

	<aside class="chat-panel" role="complementary" aria-label="AI Chat">
		<!-- Header -->
		<header class="chat-header">
			<h2 class="chat-title">Architecture Assistant</h2>
			<div class="chat-header-actions">
				{#if messages.length > 0}
					<button class="chat-header-btn" onclick={clearChat} title="Clear conversation">
						<svg viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
							<path
								fill-rule="evenodd"
								d="M8.75 1A2.75 2.75 0 006 3.75v.443c-.795.077-1.584.176-2.365.298a.75.75 0 10.23 1.482l.149-.022.841 10.518A2.75 2.75 0 007.596 19h4.807a2.75 2.75 0 002.742-2.53l.841-10.519.149.023a.75.75 0 00.23-1.482A41.03 41.03 0 0014 4.193V3.75A2.75 2.75 0 0011.25 1h-2.5zM10 4c.84 0 1.673.025 2.5.075V3.75c0-.69-.56-1.25-1.25-1.25h-2.5c-.69 0-1.25.56-1.25 1.25v.325C8.327 4.025 9.16 4 10 4zM8.58 7.72a.75.75 0 00-1.5.06l.3 7.5a.75.75 0 101.5-.06l-.3-7.5zm4.34.06a.75.75 0 10-1.5-.06l-.3 7.5a.75.75 0 101.5.06l.3-7.5z"
								clip-rule="evenodd"
							/>
						</svg>
					</button>
				{/if}
				<button class="chat-header-btn" onclick={onclose} title="Close chat">
					<svg viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
						<path
							d="M6.28 5.22a.75.75 0 00-1.06 1.06L8.94 10l-3.72 3.72a.75.75 0 101.06 1.06L10 11.06l3.72 3.72a.75.75 0 101.06-1.06L11.06 10l3.72-3.72a.75.75 0 00-1.06-1.06L10 8.94 6.28 5.22z"
						/>
					</svg>
				</button>
			</div>
		</header>

		<!-- Messages -->
		<div class="chat-messages" bind:this={messagesContainer}>
			{#if messages.length === 0}
				<div class="chat-welcome">
					<p class="chat-welcome-title">Ask about the architecture</p>
					<p class="chat-welcome-hint">
						Try: "What tables does the review engine depend on?" or "How does combo
						sequencing work?"
					</p>
				</div>
			{/if}

			{#each messages as msg, i}
				<div class="chat-bubble {msg.role}" class:streaming={isStreaming && i === messages.length - 1 && msg.role === 'assistant'}>
					<div class="chat-bubble-content">
						{#if msg.content}
							{msg.content}
						{:else if isStreaming && msg.role === 'assistant'}
							<span class="typing-indicator">
								<span></span><span></span><span></span>
							</span>
						{/if}
					</div>
				</div>
			{/each}
		</div>

		<!-- Error banner -->
		{#if errorMessage}
			<div class="chat-error">
				<span>{errorMessage}</span>
				<button class="chat-error-dismiss" onclick={dismissError} aria-label="Dismiss error">
					<svg viewBox="0 0 20 20" fill="currentColor">
						<path
							d="M6.28 5.22a.75.75 0 00-1.06 1.06L8.94 10l-3.72 3.72a.75.75 0 101.06 1.06L10 11.06l3.72 3.72a.75.75 0 101.06-1.06L11.06 10l3.72-3.72a.75.75 0 00-1.06-1.06L10 8.94 6.28 5.22z"
						/>
					</svg>
				</button>
			</div>
		{/if}

		<!-- Offline banner -->
		{#if !isOnline}
			<div class="chat-offline">
				Chat requires an internet connection. Browse and search work offline.
			</div>
		{/if}

		<!-- Input area -->
		<div class="chat-input-area">
			<textarea
				bind:this={inputEl}
				bind:value={inputText}
				onkeydown={handleInputKeydown}
				oninput={autoResize}
				placeholder={isOnline ? 'Ask about the architecture...' : 'Offline — search still works'}
				disabled={!isOnline || isStreaming}
				class="chat-textarea"
				rows="1"
			></textarea>
			<button
				class="chat-send"
				onclick={sendMessage}
				disabled={!inputText.trim() || isStreaming || !isOnline}
				aria-label="Send message"
			>
				<svg viewBox="0 0 20 20" fill="currentColor" aria-hidden="true">
					<path
						d="M3.105 2.289a.75.75 0 00-.826.95l1.414 4.925A1.5 1.5 0 005.135 9.25h6.115a.75.75 0 010 1.5H5.135a1.5 1.5 0 00-1.442 1.086l-1.414 4.926a.75.75 0 00.826.95 28.896 28.896 0 0015.293-7.154.75.75 0 000-1.115A28.897 28.897 0 003.105 2.289z"
					/>
				</svg>
			</button>
		</div>
	</aside>
{/if}

<style>
	/* ===== Backdrop ===== */
	.chat-backdrop {
		position: fixed;
		inset: 0;
		z-index: 55;
		background: rgba(0, 0, 0, 0.5);
	}

	/* ===== Panel ===== */
	.chat-panel {
		position: fixed;
		z-index: 60;
		display: flex;
		flex-direction: column;
		background: var(--color-surface-primary);
		border: 1px solid var(--color-border-default);
	}

	/* Mobile: slide-up drawer */
	@media (max-width: 1023px) {
		.chat-panel {
			bottom: 0;
			left: 0;
			right: 0;
			height: 80vh;
			border-radius: 1rem 1rem 0 0;
			animation: slide-up 0.25s ease-out;
		}
	}

	/* Desktop: right sidebar */
	@media (min-width: 1024px) {
		.chat-panel {
			top: 0;
			right: 0;
			bottom: 0;
			width: 400px;
			border-left: 1px solid var(--color-border-default);
			animation: slide-right 0.2s ease-out;
		}
	}

	@keyframes slide-up {
		from {
			transform: translateY(100%);
		}
		to {
			transform: translateY(0);
		}
	}

	@keyframes slide-right {
		from {
			transform: translateX(100%);
		}
		to {
			transform: translateX(0);
		}
	}

	/* ===== Header ===== */
	.chat-header {
		display: flex;
		align-items: center;
		justify-content: space-between;
		min-height: 3rem;
		padding: 0 0.75rem;
		border-bottom: 1px solid var(--color-border-default);
		flex-shrink: 0;
	}

	.chat-title {
		font-size: 0.875rem;
		font-weight: 600;
		color: var(--color-text-primary);
	}

	.chat-header-actions {
		display: flex;
		gap: 0.25rem;
	}

	.chat-header-btn {
		display: flex;
		align-items: center;
		justify-content: center;
		width: 2rem;
		height: 2rem;
		min-height: 2rem;
		min-width: 2rem;
		padding: 0;
		background: transparent;
		border: none;
		border-radius: 0.375rem;
		color: var(--color-text-muted);
		cursor: pointer;
		transition: color 0.15s ease, background-color 0.15s ease;
	}

	.chat-header-btn:hover {
		color: var(--color-text-primary);
		background: var(--color-surface-tertiary);
	}

	.chat-header-btn svg {
		width: 1rem;
		height: 1rem;
	}

	/* ===== Messages area ===== */
	.chat-messages {
		flex: 1;
		overflow-y: auto;
		padding: 1rem 0.75rem;
		display: flex;
		flex-direction: column;
		gap: 0.75rem;
	}

	/* ===== Welcome state ===== */
	.chat-welcome {
		display: flex;
		flex-direction: column;
		align-items: center;
		justify-content: center;
		text-align: center;
		padding: 2rem 1rem;
		flex: 1;
	}

	.chat-welcome-title {
		font-size: 1rem;
		font-weight: 600;
		color: var(--color-text-primary);
		margin-bottom: 0.5rem;
	}

	.chat-welcome-hint {
		font-size: 0.8125rem;
		color: var(--color-text-muted);
		line-height: 1.5;
		max-width: 20rem;
	}

	/* ===== Chat bubbles ===== */
	.chat-bubble {
		max-width: 85%;
		padding: 0.625rem 0.875rem;
		border-radius: 0.75rem;
		font-size: 0.8125rem;
		line-height: 1.6;
		white-space: pre-wrap;
		word-break: break-word;
	}

	.chat-bubble.user {
		align-self: flex-end;
		background: var(--color-accent);
		color: white;
		border-bottom-right-radius: 0.25rem;
	}

	.chat-bubble.assistant {
		align-self: flex-start;
		background: var(--color-surface-tertiary);
		color: var(--color-text-primary);
		border-bottom-left-radius: 0.25rem;
	}

	.chat-bubble-content {
		min-height: 1.2em;
	}

	/* ===== Typing indicator ===== */
	.typing-indicator {
		display: inline-flex;
		gap: 0.25rem;
		align-items: center;
		height: 1.2em;
	}

	.typing-indicator span {
		width: 0.375rem;
		height: 0.375rem;
		border-radius: 50%;
		background: var(--color-text-muted);
		animation: typing-dot 1.2s infinite ease-in-out;
	}

	.typing-indicator span:nth-child(2) {
		animation-delay: 0.2s;
	}

	.typing-indicator span:nth-child(3) {
		animation-delay: 0.4s;
	}

	@keyframes typing-dot {
		0%,
		60%,
		100% {
			opacity: 0.3;
			transform: scale(0.8);
		}
		30% {
			opacity: 1;
			transform: scale(1);
		}
	}

	/* ===== Error banner ===== */
	.chat-error {
		display: flex;
		align-items: center;
		gap: 0.5rem;
		padding: 0.5rem 0.75rem;
		background: color-mix(in srgb, var(--color-error) 12%, transparent);
		border-top: 1px solid color-mix(in srgb, var(--color-error) 25%, transparent);
		font-size: 0.75rem;
		color: var(--color-error);
		flex-shrink: 0;
	}

	.chat-error span {
		flex: 1;
	}

	.chat-error-dismiss {
		display: flex;
		align-items: center;
		justify-content: center;
		width: 1.5rem;
		height: 1.5rem;
		min-height: 1.5rem;
		min-width: 1.5rem;
		padding: 0;
		background: transparent;
		border: none;
		border-radius: 0.25rem;
		color: var(--color-error);
		cursor: pointer;
	}

	.chat-error-dismiss svg {
		width: 0.875rem;
		height: 0.875rem;
	}

	/* ===== Offline banner ===== */
	.chat-offline {
		padding: 0.5rem 0.75rem;
		background: color-mix(in srgb, var(--color-warning) 10%, transparent);
		border-top: 1px solid color-mix(in srgb, var(--color-warning) 25%, transparent);
		font-size: 0.75rem;
		color: var(--color-warning);
		flex-shrink: 0;
	}

	/* ===== Input area ===== */
	.chat-input-area {
		display: flex;
		align-items: flex-end;
		gap: 0.5rem;
		padding: 0.5rem 0.75rem;
		padding-bottom: calc(0.5rem + env(safe-area-inset-bottom, 0px));
		border-top: 1px solid var(--color-border-default);
		background: var(--color-surface-secondary);
		flex-shrink: 0;
	}

	.chat-textarea {
		flex: 1;
		min-height: 2.75rem; /* 44px touch target */
		max-height: 7.5rem;
		padding: 0.625rem 0.75rem;
		background: var(--color-surface-tertiary);
		border: 1px solid var(--color-border-default);
		border-radius: 0.5rem;
		color: var(--color-text-primary);
		font-size: 0.8125rem;
		line-height: 1.5;
		resize: none;
		outline: none;
		font-family: inherit;
		transition: border-color 0.15s ease;
	}

	.chat-textarea:focus {
		border-color: var(--color-accent);
	}

	.chat-textarea::placeholder {
		color: var(--color-text-muted);
	}

	.chat-textarea:disabled {
		opacity: 0.5;
		cursor: not-allowed;
	}

	.chat-send {
		display: flex;
		align-items: center;
		justify-content: center;
		width: 2.75rem;
		height: 2.75rem;
		min-height: 2.75rem;
		min-width: 2.75rem;
		padding: 0;
		background: var(--color-accent);
		border: none;
		border-radius: 0.5rem;
		color: white;
		cursor: pointer;
		transition: background-color 0.15s ease, opacity 0.15s ease;
		flex-shrink: 0;
	}

	.chat-send:hover:not(:disabled) {
		background: var(--color-accent-hover);
	}

	.chat-send:disabled {
		opacity: 0.4;
		cursor: not-allowed;
	}

	.chat-send svg {
		width: 1.125rem;
		height: 1.125rem;
	}
</style>
