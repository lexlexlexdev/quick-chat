# Changelog

## 1.4.0

- Get app updates from the Quick Chat menu bar. Quick Chat checks for new releases and offers to install them.
- Resize chat text with **⌘+**, **⌘−**, or **⌘** and scroll. Choose a chat font in **Settings → Appearance**. Helvetica is the default.
- Type `/resume` and press Enter to open chat history. Use the arrow keys to choose a conversation and Enter to resume it.

## 1.3.1

- Render display equations next to prose in Markdown replies, including when a streamed equation closes after the surrounding text arrives.

## 1.3.0

- Render LaTeX math in Markdown replies with bundled KaTeX. Use `$…$` or `\(…\)` inline and `$$…$$` or `\[…\]` on their own lines for display equations.

## 1.2.0

- Drag the chat panel by any non-button part of its header. Resize it from its corners; Quick Chat remembers the size.
- **⌘⇧]** opens a new chat without interrupting replies. **⌘⇧[** reopens the current chat and its draft. Change or remove either shortcut in **Settings → Keyboard Shortcuts**. Existing custom shortcuts still open a new chat.

## 1.1.0

- Record, change, or remove the global shortcut in **Settings**, alongside the ChatGPT connection.

## 1.0.0

- Read valid ChatGPT reply streams even if the server omits or mislabels `Content-Type`. Report provider errors and unexpected response formats separately.
- Pick GPT-6 Luna or GPT-6.1 Terra and an explicit reasoning level in the chat panel. None is available for both models; the app remembers your selection per model. Configure the global shortcut via **Keyboard Shortcut…** in the menu bar.
- Chats and drafts are stored in local SQLite at `~/Library/Application Support/Quick Chat/history.sqlite3`. History survives restarts and is visible only after connecting the same ChatGPT account registration. Signing out leaves history on disk.
- The global shortcut opens a fresh chat without interrupting replies. Return to any streaming chat through History. **Open Quick Chat** in the menu bar resumes the current chat.
- The waiting indicator shows provider progress and public reasoning summaries when available. Press Enter to send or Shift–Enter for a new line.
- Select text in the popup without dragging the window. Move the popup by dragging the blank space in its header.
- The transcript uses WebKit so text selection extends across paragraphs, code blocks, and messages. Markdown and syntax highlighting run locally in the transcript; the composer and panel controls remain native.
- Load the transcript as a self-contained document and show a reload action if WebKit cannot display it.
- Use the same light and dark surface for the popup and transcript, with a compact header and composer.
- Hide the WebKit pane until the first transcript update is ready, and omit the visible assistant sender label.
- Inset transcript content so the overlay scrollbar doesn’t cover it.
- Reuse the transcript’s WebKit view across chat switches to avoid a white flash.

### Initial implementation

- Open Quick Chat from the menu bar or a shortcut recorded in Settings. No global shortcut is assigned at install.
- Connect an eligible ChatGPT plan in Settings. Quick Chat uses its own Keychain item and does not use an API key as a fallback.
- Stream replies as Markdown with syntax highlighting. Stop keeps the partial reply visible; hiding the panel keeps the conversation open. Chats are not saved when the app quits.

Build with `./build.sh` using Xcode (verified with Xcode 27.1), then open `build/Quick Chat.app`. The minimum runtime version is macOS 14. Set `CODE_SIGN_IDENTITY` to a development signing identity to keep a stable Keychain identity across local rebuilds.
