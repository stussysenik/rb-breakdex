## ADDED Requirements

### Requirement: Smart search bar on every page
The application SHALL render a persistent search bar component accessible from every page. The search bar SHALL accept free-text input and perform instant client-side matching against the pre-parsed JSON index. The search index SHALL cover component names, purpose text, semantics text, table column names, screen routes, token identifiers, and animation names.

#### Scenario: Instant search by component name
- **WHEN** the user types "MoveLibrary" into the search bar
- **THEN** results appear within 100ms showing `Arsenal::MoveLibrary` as a match, without any network request

#### Scenario: Search by purpose text
- **WHEN** the user types "spaced repetition"
- **THEN** results include components whose `purpose` field contains those keywords (e.g., `FsrsScheduler`)

#### Scenario: Search by table column name
- **WHEN** the user types "difficulty"
- **THEN** results include table definitions that have a column named "difficulty"

#### Scenario: Search by screen route
- **WHEN** the user types "/moves"
- **THEN** results include screen components whose declared routes contain "/moves"

#### Scenario: Search by semantic field
- **WHEN** the user types "video playback"
- **THEN** results include components whose `semantics` text matches those keywords

#### Scenario: Empty search state
- **WHEN** the search bar is focused but empty
- **THEN** no results are shown and no filtering is applied to the current page

### Requirement: Search result rendering with grouping, scoring, and highlighting
Search results SHALL be grouped by type: Components, Tables, Screens, and Tokens. Within each group, results SHALL be ordered by a relevance score computed from keyword overlap weighted by field: `answers` keys at 3x, `semantics` at 2x, `states` condition names at 2x, and `purpose` at 1x. The matched keywords within each result SHALL be visually highlighted. Each result item SHALL be clickable and navigate to the corresponding detail view.

#### Scenario: Results grouped by type
- **WHEN** the user searches "move" and matches exist across components, tables, and screens
- **THEN** results render in sections labeled "Components", "Tables", "Screens", and "Tokens", with each section containing only its type

#### Scenario: Relevance scoring ranks answers higher than purpose
- **WHEN** component A has `answers "how do I add a move?"` and component B has `purpose "CRUD for moves"`
- **THEN** for the query "add a move", component A appears above component B in the results

#### Scenario: Matched keyword highlighting
- **WHEN** the user searches "video" and `VideoPathResolver` appears in results
- **THEN** the substring "video" is visually highlighted in the result's name and any matched field excerpt

#### Scenario: Click-to-navigate from search result
- **WHEN** the user clicks a search result for `Arsenal::MoveLibrary`
- **THEN** the application navigates to the component detail view for `Arsenal::MoveLibrary` and the search results dismiss

#### Scenario: No results found
- **WHEN** the user searches "quantum entanglement" and no index entries match
- **THEN** the results area displays "No results found" with a suggestion to try the NIM chat for complex questions

### Requirement: NIM chat panel with responsive layout
The application SHALL provide a NIM-powered conversational chat panel. On mobile viewports (< 768px), the panel SHALL render as a slide-up drawer triggered by a chat button. On desktop viewports (>= 768px), the panel SHALL render as a collapsible sidebar. The panel MUST support sending messages, displaying streaming responses, and showing a loading indicator while awaiting a response.

#### Scenario: Mobile chat panel opens as slide-up drawer
- **WHEN** the user taps the chat button on a mobile viewport
- **THEN** a drawer slides up from the bottom of the screen containing the chat interface

#### Scenario: Desktop chat panel opens as sidebar
- **WHEN** the user activates the chat panel on a desktop viewport
- **THEN** a sidebar appears on the right side of the screen containing the chat interface, and the main content area adjusts its width

#### Scenario: User sends a question and receives a streamed response
- **WHEN** the user types "What components depend on moves_dao?" and submits
- **THEN** the chat panel displays the user's message, shows a loading indicator, and streams the response text as it arrives from the Edge Function

#### Scenario: Chat panel is dismissible
- **WHEN** the user closes the chat panel (swipe down on mobile, close button on desktop)
- **THEN** the panel is hidden and the main content area reclaims the full viewport

### Requirement: Chat context injection mirroring Inference engine approach
Each chat request SHALL include a system prompt and relevant DSL context chunks selected by keyword matching against the pre-parsed JSON index. The context selection MUST mirror the Ruby `Inference.find_relevant_components` approach: extract keywords from the user's question, match against Registry fields (purpose, semantics, answers, states), serialize matched component contracts as structured context, and include them in the prompt sent to NIM. The system prompt SHALL instruct the model to act as an architecture expert for the breakdancing practice engine.

#### Scenario: Context injection for a component-specific question
- **WHEN** the user asks "How does the flashcard review system work?"
- **THEN** the Edge Function extracts keywords ["flashcard", "review", "system"], matches them against the JSON index, finds `FlashcardReview` and `FsrsScheduler`, serializes their full contracts, and includes them in the system context sent to NIM

#### Scenario: Context injection for a cross-cutting question
- **WHEN** the user asks "What happens when there is no video for a move?"
- **THEN** the Edge Function extracts keywords ["video", "move"], matches components with relevant `states` declarations (e.g., `when_state :no_video`), and includes those components' contracts plus their state behavior hashes in the context

#### Scenario: Context window limit
- **WHEN** keyword matching returns more than 10 component contracts
- **THEN** only the top 10 by relevance score SHALL be included in the context to stay within token limits, and the system prompt SHALL note that additional components were omitted

### Requirement: Edge Function NIM proxy at /api/chat
The application SHALL expose a `/api/chat` Edge Function endpoint that accepts POST requests with `{ question: string, history: Array<{ role: string, content: string }> }`. The endpoint SHALL extract keywords from the question, select relevant DSL context from the pre-parsed JSON, construct a prompt with system instructions and context, send it to the NIM API, and return a streamed response. The response SHALL include structured component references (names and paths) alongside the answer text.

#### Scenario: Successful chat request with component references
- **WHEN** a POST request arrives at `/api/chat` with `{ question: "What reads from the moves table?" }`
- **THEN** the endpoint returns a streamed response containing the answer text and a `references` array with component names and their detail paths (e.g., `[{ name: "Arsenal::MoveLibrary", path: "/components/arsenal/move-library" }]`)

#### Scenario: Chat request with conversation history
- **WHEN** a POST request includes a `history` array with prior messages
- **THEN** the endpoint includes the conversation history in the prompt sent to NIM so the model can maintain conversational context

#### Scenario: Missing NIM API key
- **WHEN** the `NIM_API_KEY` environment variable is not set
- **THEN** the endpoint returns a 503 status with `{ error: "Chat unavailable — NIM API not configured" }`

#### Scenario: NIM API error
- **WHEN** the NIM API returns a non-200 status
- **THEN** the endpoint returns a 502 status with `{ error: "Chat temporarily unavailable" }` and logs the upstream error for debugging

### Requirement: Conversation persistence in localStorage
The chat panel SHALL persist conversation history in the browser's `localStorage` under a namespaced key. Each conversation entry SHALL store the message role (user or assistant), content, and timestamp. The user SHALL be able to clear the conversation history via a visible control in the chat panel. On panel open, the chat SHALL restore the persisted history.

#### Scenario: Conversation survives page reload
- **WHEN** the user has an active chat conversation and reloads the page
- **THEN** the chat panel restores the full conversation history from `localStorage` when reopened

#### Scenario: User clears conversation history
- **WHEN** the user clicks the "Clear chat" button
- **THEN** all messages are removed from the chat panel and from `localStorage`, and the panel shows the initial empty state

#### Scenario: localStorage quota exceeded
- **WHEN** `localStorage` write fails due to quota limits
- **THEN** the application continues functioning with an in-memory-only conversation and displays a non-blocking warning that history will not persist

### Requirement: Rate limiting on Edge Function NIM proxy
The `/api/chat` Edge Function SHALL enforce per-session rate limits to protect the NIM API key from abuse. The rate limit SHALL be tracked using a session identifier derived from the request. The limit MUST allow at least 30 requests per session per hour. Requests exceeding the limit SHALL receive a 429 status response.

#### Scenario: Request within rate limit
- **WHEN** a session has sent 15 requests in the current hour
- **THEN** the next request is processed normally

#### Scenario: Request exceeding rate limit
- **WHEN** a session has sent 30 requests in the current hour and sends another
- **THEN** the endpoint returns a 429 status with `{ error: "Rate limit exceeded. Try again later.", retryAfter: <seconds until reset> }` and the chat panel displays a user-friendly rate limit message

#### Scenario: Rate limit resets after window expires
- **WHEN** a session hit the rate limit and the hour window has elapsed
- **THEN** the next request is processed normally

### Requirement: Graceful fallback when NIM is unavailable
When the NIM API is unavailable (endpoint unreachable, API key missing, or rate limited), the application SHALL degrade gracefully. The smart search bar SHALL continue functioning against the local JSON index. The chat panel SHALL display a clear message indicating that conversational Q&A is temporarily unavailable and suggest using the search bar for lookups.

#### Scenario: NIM unavailable on chat attempt
- **WHEN** the user opens the chat panel and NIM is unreachable
- **THEN** the chat panel displays "Chat is temporarily unavailable. Use the search bar above for quick lookups against the architecture." and the send button is disabled

#### Scenario: NIM becomes unavailable mid-conversation
- **WHEN** the user is in an active conversation and a request to `/api/chat` fails
- **THEN** an error message appears inline in the chat: "Could not reach the AI service. Your previous messages are preserved. Try again shortly." and the user can retry sending the last message

#### Scenario: Search continues working without NIM
- **WHEN** the NIM API is completely down
- **THEN** the search bar, result rendering, grouping, scoring, and click-to-navigate all continue functioning normally with no degradation
