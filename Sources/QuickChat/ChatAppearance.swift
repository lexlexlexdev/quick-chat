import AppKit
import Carbon
import SwiftUI

enum ChatAppearance {
    static let fontFamilyKey = "QuickChat.chatFontFamily"
    static let fontSizeKey = "QuickChat.chatFontSize"
    static let defaultFamily = "Helvetica"
    static let defaultSize = 14
    static let sizeRange = 10...32

    static let fontFamilies = Array(Set(NSFontManager.shared.availableFontFamilies + [defaultFamily]))
        .sorted { $0.localizedStandardCompare($1) == .orderedAscending }

    static func availableFamily(_ family: String) -> String {
        fontFamilies.contains(family) ? family : defaultFamily
    }
}

/// Handles chat shortcuts before the text editor or transcript receives them.
struct ChatPanelKeys: NSViewRepresentable {
    let showingHistory: Bool
    let resizeText: (Int) -> Void
    let moveHistorySelection: (Int) -> Void
    let openHistorySelection: () -> Void
    let dismissHistory: () -> Void

    func makeNSView(context: Context) -> KeyScope { KeyScope(frame: .zero) }

    func updateNSView(_ view: KeyScope, context: Context) { view.actions = self }

    final class KeyScope: NSView {
        var actions: ChatPanelKeys?
        private var monitor: Any?
        private var scrollDistance: CGFloat = 0

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .scrollWheel]) { [weak self] event in
                guard let self else { return event }
                return self.handle(event)
            }
        }

        deinit {
            if let monitor { NSEvent.removeMonitor(monitor) }
        }

        private func handle(_ event: NSEvent) -> NSEvent? {
            guard event.window === window, let actions else { return event }
            let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
            if event.type == .scrollWheel {
                guard modifiers == .command, !actions.showingHistory else {
                    scrollDistance = 0
                    return event
                }
                if event.phase == .began || event.phase == .cancelled || event.phase == .ended {
                    scrollDistance = 0
                }
                guard event.momentumPhase.isEmpty else { return nil }
                let delta = event.scrollingDeltaY
                guard delta != 0 else { return nil }
                if event.hasPreciseScrollingDeltas {
                    if delta.sign != scrollDistance.sign { scrollDistance = 0 }
                    scrollDistance += delta
                    let steps = Int(scrollDistance / 24)
                    if steps != 0 {
                        scrollDistance -= CGFloat(steps) * 24
                        actions.resizeText(steps)
                    }
                } else {
                    actions.resizeText(delta > 0 ? 1 : -1)
                }
                return nil
            }

            if modifiers == .command || modifiers == [.command, .shift] {
                switch event.charactersIgnoringModifiers {
                case "+", "=": actions.resizeText(1); return nil
                case "-": actions.resizeText(-1); return nil
                default: break
                }
            }

            guard actions.showingHistory, modifiers.isEmpty else { return event }
            switch Int(event.keyCode) {
            case kVK_UpArrow: actions.moveHistorySelection(-1)
            case kVK_DownArrow: actions.moveHistorySelection(1)
            case kVK_Return, kVK_ANSI_KeypadEnter:
                if !event.isARepeat { actions.openHistorySelection() }
            case kVK_Escape: actions.dismissHistory()
            default: return event
            }
            return nil
        }
    }
}
