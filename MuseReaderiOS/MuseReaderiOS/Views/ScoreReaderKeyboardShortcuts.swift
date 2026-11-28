//
//  ScoreReaderKeyboardShortcuts.swift
//  MuseReaderiOS
//

import SwiftUI
import UIKit

struct ScoreReaderKeyboardShortcutView: UIViewRepresentable {
    var isEnabled: Bool
    /// The active percussion staff's drum keys (key → pad); empty elsewhere.
    var drumShortcuts: [String: ScoreDrumPad] = [:]
    var action: (ScoreReaderKeyboardShortcut) -> Void

    func makeUIView(context: Context) -> KeyboardShortcutHostingView {
        let view = KeyboardShortcutHostingView()
        view.isEnabled = isEnabled
        view.drumShortcuts = drumShortcuts
        view.action = action
        return view
    }

    func updateUIView(_ uiView: KeyboardShortcutHostingView, context: Context) {
        uiView.isEnabled = isEnabled
        uiView.drumShortcuts = drumShortcuts
        uiView.action = action
        uiView.refreshFirstResponder()
    }
}

final class KeyboardShortcutHostingView: UIView {
    var isEnabled = true {
        didSet {
            refreshFirstResponder()
        }
    }
    var drumShortcuts: [String: ScoreDrumPad] = [:]
    var action: ((ScoreReaderKeyboardShortcut) -> Void)?

    override var canBecomeFirstResponder: Bool {
        isEnabled
    }

    override var keyCommands: [UIKeyCommand]? {
        guard isEnabled else {
            return nil
        }

        // A drum's key, and Shift with it, come first and replace the reader's own use of that
        // key (A to G enter pitches), as desktop MuseScore's percussion shortcuts do.
        let drumCommands = drumShortcuts.sorted { $0.key < $1.key }.flatMap { key, pad in
            [command(key, title: "Enter \(pad.name)"),
             command(key, modifiers: .shift, title: "Add \(pad.name) to Beat")]
        }
        let drumInputs = Set(drumCommands.map { "\($0.input ?? "") \($0.modifierFlags.rawValue)" })
        return drumCommands + readerCommands.filter {
            !drumInputs.contains("\($0.input ?? "") \($0.modifierFlags.rawValue)")
        }
    }

    private var readerCommands: [UIKeyCommand] {
        [
            command("z", modifiers: .command, title: "Undo"),
            command("z", modifiers: [.command, .shift], title: "Redo"),
            command("y", modifiers: .command, title: "Redo"),
            command("c", modifiers: .command, title: "Copy"),
            command("x", modifiers: .command, title: "Cut"),
            command("v", modifiers: .command, title: "Paste"),
            command("a", modifiers: .command, title: "Select All"),
            command(UIKeyCommand.inputDelete, title: "Delete"),
            command(" ", title: "Play/Pause"),
            command(UIKeyCommand.inputEscape, title: "Clear Selection"),
            command("n", title: "Toggle Note Input"),
            command("a", title: "Enter A"),
            command("b", title: "Enter B"),
            command("c", title: "Enter C"),
            command("d", title: "Enter D"),
            command("e", title: "Enter E"),
            command("f", title: "Enter F"),
            command("g", title: "Enter G"),
            command("0", title: "Enter Rest"),
            command("3", title: "Sixteenth Note"),
            command("4", title: "Eighth Note"),
            command("5", title: "Quarter Note"),
            command("6", title: "Half Note"),
            command("7", title: "Whole Note"),
            command(".", title: "Toggle Dot"),
            command("+", title: "Tie"),
            command("=", modifiers: .shift, title: "Tie"),
            command("s", title: "Slur"),
            command("1", modifiers: .command, title: "Voice 1"),
            command("2", modifiers: .command, title: "Voice 2"),
            command("3", modifiers: .command, title: "Voice 3"),
            command("4", modifiers: .command, title: "Voice 4"),
            command(UIKeyCommand.inputLeftArrow, title: "Previous Element"),
            command(UIKeyCommand.inputUpArrow, title: "Move Pitch Up"),
            command(UIKeyCommand.inputRightArrow, title: "Next Element"),
            command(UIKeyCommand.inputDownArrow, title: "Move Pitch Down"),
            command(UIKeyCommand.inputUpArrow, modifiers: .alternate, title: "Octave Up"),
            command(UIKeyCommand.inputDownArrow, modifiers: .alternate, title: "Octave Down"),
            command(UIKeyCommand.inputUpArrow, modifiers: .command, title: "Half Step Up"),
            command(UIKeyCommand.inputDownArrow, modifiers: .command, title: "Half Step Down"),
            command(UIKeyCommand.inputUpArrow, modifiers: .shift, title: "Half Step Up"),
            command(UIKeyCommand.inputDownArrow, modifiers: .shift, title: "Half Step Down"),
            command(UIKeyCommand.inputPageUp, title: "Previous Page"),
            command(UIKeyCommand.inputPageDown, title: "Next Page")
        ]
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        refreshFirstResponder()
    }

    func refreshFirstResponder() {
        guard window != nil else {
            return
        }

        if isEnabled {
            DispatchQueue.main.async { [weak self] in
                _ = self?.becomeFirstResponder()
            }
        } else if isFirstResponder {
            resignFirstResponder()
        }
    }

    @objc private func performShortcut(_ sender: UIKeyCommand) {
        guard let shortcut = Self.resolveShortcut(input: sender.input ?? "", modifiers: sender.modifierFlags,
                                                  drumShortcuts: drumShortcuts)
        else {
            return
        }

        action?(shortcut)
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard isEnabled else {
            super.pressesBegan(presses, with: event)
            return
        }

        let shortcuts = presses.compactMap(shortcut(for:))
        guard !shortcuts.isEmpty else {
            super.pressesBegan(presses, with: event)
            return
        }

        shortcuts.forEach { action?($0) }
    }

    private func command(
        _ input: String,
        modifiers: UIKeyModifierFlags = [],
        title: String
    ) -> UIKeyCommand {
        UIKeyCommand(
            input: input,
            modifierFlags: modifiers,
            action: #selector(performShortcut(_:)),
            discoverabilityTitle: title
        )
    }

    static func resolveShortcut(input: String, modifiers: UIKeyModifierFlags,
                                drumShortcuts: [String: ScoreDrumPad] = [:]) -> ScoreReaderKeyboardShortcut? {
        let key: ScoreReaderShortcutKey
        switch input {
        case UIKeyCommand.inputDelete: key = .delete
        case UIKeyCommand.inputEscape: key = .escape
        case UIKeyCommand.inputLeftArrow: key = .leftArrow
        case UIKeyCommand.inputRightArrow: key = .rightArrow
        case UIKeyCommand.inputUpArrow: key = .upArrow
        case UIKeyCommand.inputDownArrow: key = .downArrow
        case UIKeyCommand.inputPageUp: key = .pageUp
        case UIKeyCommand.inputPageDown: key = .pageDown
        default: key = .character(input)
        }
        return ScoreReaderKeyboardShortcut.resolve(key, modifiers: Self.modifiers(modifiers),
                                                   drumShortcuts: drumShortcuts)
    }

    private static func modifiers(_ flags: UIKeyModifierFlags) -> ScoreReaderShortcutModifiers {
        var modifiers: ScoreReaderShortcutModifiers = []
        if flags.contains(.command) { modifiers.insert(.command) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.alternate) { modifiers.insert(.alternate) }
        if flags.contains(.control) { modifiers.insert(.control) }
        return modifiers
    }

    /// Keys whose presses arrive outside key commands: Command-1...4, the arrows and Page Up/Down.
    private func shortcut(for press: UIPress) -> ScoreReaderKeyboardShortcut? {
        guard let key = press.key else {
            return nil
        }

        let shortcutKey: ScoreReaderShortcutKey
        switch key.keyCode {
        case .keyboard1: shortcutKey = .character("1")
        case .keyboard2: shortcutKey = .character("2")
        case .keyboard3: shortcutKey = .character("3")
        case .keyboard4: shortcutKey = .character("4")
        case .keyboardLeftArrow: shortcutKey = .leftArrow
        case .keyboardRightArrow: shortcutKey = .rightArrow
        case .keyboardUpArrow: shortcutKey = .upArrow
        case .keyboardDownArrow: shortcutKey = .downArrow
        case .keyboardPageUp: shortcutKey = .pageUp
        case .keyboardPageDown: shortcutKey = .pageDown
        default: return nil
        }
        let modifiers = Self.modifiers(key.modifierFlags)
        // Digits only with Command (voices); plain digits are durations, sent as key commands.
        if case .character = shortcutKey, modifiers != .command {
            return nil
        }
        return ScoreReaderKeyboardShortcut.resolve(shortcutKey, modifiers: modifiers)
    }
}
