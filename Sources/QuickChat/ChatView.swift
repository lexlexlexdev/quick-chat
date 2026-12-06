import AppKit
import SwiftUI

struct ChatView: View {
    @ObservedObject var model: ChatModel
    let focusRequest: Int
    let openSettings: () -> Void
    let hide: () -> Void
    @FocusState private var composerFocused: Bool
    @State private var showingHistory = false
    @State private var highlightedChat: UUID?
    @AppStorage(ChatAppearance.fontFamilyKey) private var fontFamily = ChatAppearance.defaultFamily
    @AppStorage(ChatAppearance.fontSizeKey) private var fontSize = ChatAppearance.defaultSize

    private var chatFontFamily: String { ChatAppearance.availableFamily(fontFamily) }

    private var chatFont: Font {
        let size = CGFloat(fontSize)
        let font = NSFontManager.shared.font(withFamily: chatFontFamily, traits: [], weight: 5, size: size)
        return Font(font ?? .systemFont(ofSize: size))
    }

    private var isResumeCommand: Bool {
        model.draft.trimmingCharacters(in: .whitespacesAndNewlines) == "/resume"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            VStack(alignment: .leading, spacing: 12) {
                if let error = model.historyError {
                    HStack {
                        Label(error, systemImage: "exclamationmark.circle")
                        Spacer()
                        Button("Retry", action: model.retryHistory)
                    }
                    .font(.callout)
                }
                ZStack {
                    TranscriptView(chatID: model.activeChatID, exchanges: model.exchanges,
                                   source: model.activeSource, activity: model.replyActivity,
                                   fontFamily: chatFontFamily, fontSize: fontSize)
                    if model.exchanges.isEmpty { emptyState }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if model.account != nil && model.historyLoaded { composer }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .accessibilityHidden(showingHistory)
        .allowsHitTesting(!showingHistory)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(nsColor: PopupSurface.color), in: panelShape)
        .overlay { panelShape.strokeBorder(.primary.opacity(0.10)).allowsHitTesting(false) }
        .overlay(alignment: .topTrailing) {
            if showingHistory {
                ZStack(alignment: .topTrailing) {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { showingHistory = false }
                        .accessibilityHidden(true)
                    ChatHistoryList(model: model, highlightedChat: highlightedChat, select: selectHistoryChat)
                        .padding(.top, 48)
                        .padding(.trailing, 20)
                }
            }
        }
        .clipShape(panelShape)
        .background(ChatPanelKeys(showingHistory: showingHistory, resizeText: resizeText,
                                  moveHistorySelection: moveHistorySelection,
                                  openHistorySelection: { if let highlightedChat { selectHistoryChat(highlightedChat) } },
                                  dismissHistory: { showingHistory = false }))
        .onChange(of: focusRequest, initial: true) { _, _ in
            showingHistory = false
            focusComposer()
        }
        .onChange(of: model.ready) { _, ready in if ready { focusComposer() } }
        .onChange(of: model.historyLoaded) { _, loaded in if loaded { focusComposer() } }
        .onChange(of: model.activeChatID) { _, _ in if !showingHistory { focusComposer() } }
        .onChange(of: showingHistory) { _, shown in if !shown { focusComposer() } }
        .onExitCommand {
            if showingHistory { showingHistory = false } else { hide() }
        }
    }

    private var panelShape: RoundedRectangle { RoundedRectangle(cornerRadius: 22, style: .continuous) }

    private var header: some View {
        HStack(spacing: 6) {
            Text("Quick Chat")
                .font(.system(size: 15, weight: .semibold))
                .allowsHitTesting(false)
            Spacer(minLength: 0)
            iconButton("History", icon: "clock.arrow.circlepath",
                       tooltip: "History. Type /resume and press Enter to open it from the composer.", action: showHistory)
            iconButton("New chat", icon: "square.and.pencil") { model.newChat(); focusComposer() }
            iconButton("Settings", icon: "gearshape", action: openSettings)
            iconButton("Hide chat", icon: "xmark", action: hide)
        }
        .frame(height: 32)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .background { PanelDragRegion().accessibilityHidden(true) }
    }

    private func iconButton(_ label: String, icon: String, tooltip: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 30, height: 30)
                .contentShape(Rectangle())
        }
            .buttonStyle(.borderless)
            .accessibilityLabel(label)
        .help(tooltip ?? label)
    }

    private struct PanelDragRegion: NSViewRepresentable {
        func makeNSView(context: Context) -> NSView { DragView() }
        func updateNSView(_ view: NSView, context: Context) {}

        private final class DragView: NSView {
            override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

            override func mouseDown(with event: NSEvent) {
                window?.performDrag(with: event)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            if let status = model.accountStatus {
                ProgressView().controlSize(.small)
                Text(status.rawValue).foregroundStyle(.secondary)
            } else if model.account == nil {
                Text("Connect ChatGPT").font(.system(size: 20, weight: .semibold))
                if let error = model.accountError {
                    Text(error).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Use an eligible ChatGPT plan. No API key is required.").foregroundStyle(.secondary)
                }
                Button("Open Settings", action: openSettings).buttonStyle(.borderedProminent)
            } else if !model.historyLoaded {
                EmptyView()
            } else if model.models.isEmpty {
                Text("No models available").font(.system(size: 20, weight: .semibold))
                Text(model.modelError ?? "Reload the model list, then pick a model in the composer.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Reload models", action: model.reloadModels).buttonStyle(.bordered)
            } else if model.currentModel == nil {
                Image(systemName: "bubble.left")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
                Text("Pick a model").font(.system(size: 20, weight: .semibold))
                Text("Choose one in the composer to start chatting.").foregroundStyle(.secondary)
            } else {
                Text("Ask a question")
                    .font(.system(size: 22, weight: .semibold))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var draftBinding: Binding<String> {
        Binding(get: { model.draft }, set: { model.draft = $0 })
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: draftBinding)
                    .font(chatFont)
                    .scrollContentBackground(.hidden)
                    .focused($composerFocused)
                    .accessibilityLabel("Message")
                    .frame(height: max(42, CGFloat(fontSize) * 2.5))
                    .background(ComposerReturnKeys(focused: composerFocused && !showingHistory, send: submitComposer))
                if model.draft.isEmpty {
                    Text("Message ChatGPT…")
                        .font(chatFont)
                        .foregroundStyle(.secondary)
                        .padding(.top, 1).padding(.leading, 5)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            HStack(spacing: 12) {
                ModelMenu(model: model)
                ReasoningMenu(model: model)
                Spacer(minLength: 8)
                if model.replying && !isResumeCommand {
                    stopButton
                } else {
                    sendButton
                }
            }
            if !model.models.isEmpty, let error = model.modelError {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .background(.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.10)).allowsHitTesting(false) }
    }

    private var sendButton: some View {
        let enabled = model.canSend || isResumeCommand
        return Button(action: submitComposer) {
            Text("Enter")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(enabled ? Color.primary : Color.secondary)
                .padding(.horizontal, 9)
                .frame(minHeight: 24)
                .background(.primary.opacity(enabled ? 0.085 : 0), in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(isResumeCommand ? "Open history" : "Send message")
        .help(isResumeCommand ? "Open history with Enter." : "Send with Enter. Use Shift–Enter for a new line.")
    }

    private var stopButton: some View {
        Button(action: model.stop) {
            Image(systemName: "stop.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(minWidth: 34, minHeight: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Stop reply")
        .help("Stop reply")
    }

    private func focusComposer() {
        guard model.account != nil, !showingHistory else { return }
        composerFocused = false
        Task { @MainActor in if !showingHistory { composerFocused = true } }
    }

    private func resizeText(_ steps: Int) {
        let range = ChatAppearance.sizeRange
        fontSize = min(range.upperBound, max(range.lowerBound, fontSize + steps))
    }

    private func submitComposer() {
        if isResumeCommand {
            model.draft = ""
            showHistory()
        } else {
            model.send()
        }
    }

    private func showHistory() {
        let entries = model.history
        highlightedChat = entries.first(where: { $0.id == model.activeChatID })?.id ?? entries.first?.id
        composerFocused = false
        showingHistory = true
    }

    private func moveHistorySelection(_ offset: Int) {
        let entries = model.history
        guard !entries.isEmpty else { return }
        let current = entries.firstIndex { $0.id == highlightedChat } ?? 0
        highlightedChat = entries[min(entries.count - 1, max(0, current + offset))].id
    }

    private func selectHistoryChat(_ id: UUID) {
        model.selectChat(id)
        if model.activeChatID == id { showingHistory = false }
    }
}

// MARK: - Composer controls

private struct ModelMenu: View {
    @ObservedObject var model: ChatModel

    var body: some View {
        Menu {
            if !model.models.isEmpty {
                Picker("Model", selection: $model.selectedModel) {
                    ForEach(model.models) { option in
                        Text(option.name).tag(option.id)
                    }
                }
                .pickerStyle(.inline)
                Divider()
            }
            Button("Reload models", action: model.reloadModels)
        } label: {
            composerLabel(title, icon: "brain")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .disabled(model.accountStatus != nil || model.replying)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("Model")
        .accessibilityValue(title)
        .help("Model")
    }

    private var title: String {
        if let current = model.currentModel { return current.name }
        if model.accountStatus == .loadingModels { return "Loading models…" }
        return model.models.isEmpty ? "No models" : "Choose model"
    }
}

private struct ReasoningMenu: View {
    @ObservedObject var model: ChatModel

    var body: some View {
        if let current = model.currentModel, let selected = model.selectedReasoning {
            Menu {
                Picker("Reasoning effort", selection: Binding(
                    get: { model.selectedReasoning ?? selected },
                    set: { model.selectedReasoning = $0 }
                )) {
                    ForEach(current.reasoningLevels, id: \.self) { level in
                        Text(level.label).tag(level)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                composerLabel(selected.label, icon: "lightbulb")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize(horizontal: true, vertical: false)
            .disabled(model.replying)
            .accessibilityLabel("Reasoning effort")
            .accessibilityValue(selected.label)
            .help("Reasoning effort")
        }
    }
}

private func composerLabel(_ text: String, icon: String) -> some View {
    Label(text, systemImage: icon)
        .labelStyle(.titleAndIcon)
        .symbolVariant(.none)
        .lineLimit(1)
        .font(.caption)
        .foregroundStyle(.secondary)
        .contentShape(Rectangle())
}

// MARK: - History

private struct ChatHistoryList: View {
    @ObservedObject var model: ChatModel
    let highlightedChat: UUID?
    let select: (UUID) -> Void
    @State private var hovered: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let entries = model.history
        VStack(alignment: .leading, spacing: 2) {
            if entries.isEmpty {
                Text("No conversations yet")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(entries) { entry in
                                row(entry).id(entry.id)
                            }
                        }
                    }
                    .frame(height: min(CGFloat(entries.count) * 31, 280))
                    .onChange(of: highlightedChat, initial: true) { _, id in
                        if let id { proxy.scrollTo(id) }
                    }
                }
                Text("↑ ↓ Move    ↩ Open    Esc Close")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
            }
        }
        .padding(6)
        .frame(width: 244)
        .background(Color(nsColor: .windowBackgroundColor))
        .clipShape(listShape)
        .overlay { listShape.strokeBorder(.primary.opacity(0.12)).allowsHitTesting(false) }
        .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: model.activeChatID)
    }

    private var listShape: RoundedRectangle { RoundedRectangle(cornerRadius: 10, style: .continuous) }

    private func row(_ entry: ChatHistoryEntry) -> some View {
        let isActive = entry.id == model.activeChatID
        return Button { select(entry.id) } label: {
            HStack {
                Text(entry.title)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if model.isStreaming(entry.id) {
                    Spacer(minLength: 4)
                    Image(systemName: "ellipsis.circle")
                        .accessibilityHidden(true)
                }
            }
                .font(.callout)
                .foregroundStyle(isActive ? Color.accentColor : Color.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background {
                    if highlightedChat == entry.id {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.accentColor.opacity(0.18))
                    } else if hovered == entry.id {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(.primary.opacity(0.055))
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in
            if inside {
                hovered = entry.id
            } else if hovered == entry.id {
                hovered = nil
            }
        }
        .accessibilityLabel(entry.title)
        .accessibilityValue(model.isStreaming(entry.id) ? "Reply in progress" : "")
        .accessibilityAddTraits(highlightedChat == entry.id ? AccessibilityTraits.isSelected : [])
        .help(entry.title)
    }
}

struct AccountSettingsView: View {
    @ObservedObject var model: ChatModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("ChatGPT account", systemImage: "person.crop.circle")
                .font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.accentColor)
            if let account = model.account {
                Text(account).textSelection(.enabled)
                HStack {
                    Button("Reconnect", action: model.signIn)
                    Button("Sign out", action: model.signOut)
                }.disabled(model.hasRunningReplies || model.accountStatus != nil)
            } else if model.accountStatus == nil {
                Text("Use an eligible ChatGPT plan. No API key is required.").foregroundStyle(.secondary)
                Button("Continue with ChatGPT", action: model.signIn).buttonStyle(.borderedProminent)
            }
            if let status = model.accountStatus, status != .loadingModels {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(status.rawValue).foregroundStyle(.secondary)
                    if status == .signingIn { Button("Cancel", action: model.cancelSignIn) }
                }
            }
            if let error = model.accountError {
                Label(error, systemImage: "exclamationmark.circle").foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.callout)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.06)).allowsHitTesting(false) }
    }
}
