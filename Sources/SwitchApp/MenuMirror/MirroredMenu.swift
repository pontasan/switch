import AppKit
import Carbon.HIToolbox

/// One entry of another application's menu, as read through Accessibility.
struct MirroredMenuItem {
    var title: String
    var isSeparator = false
    var isEnabled = true
    /// The mark in front of the title, such as a check mark.
    var mark: String?
    var shortcut: MenuShortcut?
    /// The modifier keys Accessibility reports for the item, also when it has no key. An
    /// alternate item without a key (the Apple menu's System Information) differs from the
    /// item before it by these alone.
    var modifiers: NSEvent.ModifierFlags = [.command]
    /// The application's name for the item (kAXIdentifierAttribute), such as
    /// "_aboutThisMacRequested:" in the Apple menu. Nil when it has none.
    var identifier: String?
    /// Shown in place of the item before it while its modifier keys are held (NSMenuItem.isAlternate).
    var isAlternate = false
    /// The entries of its submenu, read when the submenu opens. Nil for an item without one.
    var submenu: (() -> [MirroredMenuItem])?
    /// Carries the item out, as choosing it in the real menu does.
    var perform: () throws -> Void = {}
}

/// A keyboard shortcut shown next to a menu item, in the form NSMenuItem takes it.
struct MenuShortcut: Equatable {
    let keyEquivalent: String
    let modifiers: NSEvent.ModifierFlags

    // kAXMenuItemModifier* in HIServices/AXAttributeConstants.h.
    private static let shiftBit = 1 << 0
    private static let optionBit = 1 << 1
    private static let controlBit = 1 << 2
    private static let noCommandBit = 1 << 3

    /// Keys that have no character of their own. Applications report them by key code
    /// (Finder's Move to Trash: an empty character and key code 51).
    private static let keysByCode: [Int: String] = {
        func key(_ value: Int) -> String { String(Character(UnicodeScalar(UInt32(value))!)) }
        var keys: [Int: String] = [
            kVK_Delete: key(NSBackspaceCharacter),
            kVK_ForwardDelete: key(NSDeleteFunctionKey),
            kVK_Return: "\r",
            kVK_ANSI_KeypadEnter: key(NSEnterCharacter),
            kVK_Tab: "\t",
            kVK_Escape: "\u{1b}",
            kVK_Space: " ",
            kVK_LeftArrow: key(NSLeftArrowFunctionKey),
            kVK_RightArrow: key(NSRightArrowFunctionKey),
            kVK_DownArrow: key(NSDownArrowFunctionKey),
            kVK_UpArrow: key(NSUpArrowFunctionKey),
            kVK_Home: key(NSHomeFunctionKey),
            kVK_End: key(NSEndFunctionKey),
            kVK_PageUp: key(NSPageUpFunctionKey),
            kVK_PageDown: key(NSPageDownFunctionKey),
            kVK_Help: key(NSHelpFunctionKey)
        ]
        let functionKeys = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
                            kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]
        for (index, code) in functionKeys.enumerated() {
            keys[code] = key(NSF1FunctionKey + index)
        }
        return keys
    }()

    /// What Accessibility reports, made into a shortcut. Nil when the item has none.
    /// `modifiers` is the kAXMenuItemCmdModifiersAttribute value: Command unless told otherwise.
    static func from(character: String?, virtualKey: Int?, modifiers: Int) -> MenuShortcut? {
        let key: String
        if let virtualKey, let named = keysByCode[virtualKey] {
            key = named
        } else if let character, !character.isEmpty, character.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }) {
            // An upper-case key equivalent would add Shift by itself; Shift comes from the modifiers.
            key = character.lowercased()
        } else {
            return nil
        }
        return MenuShortcut(keyEquivalent: key, modifiers: flags(modifiers))
    }

    /// The kAXMenuItemCmdModifiersAttribute value as modifier flags: Command unless told otherwise.
    static func flags(_ modifiers: Int) -> NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers & noCommandBit == 0 { flags.insert(.command) }
        if modifiers & shiftBit != 0 { flags.insert(.shift) }
        if modifiers & optionBit != 0 { flags.insert(.option) }
        if modifiers & controlBit != 0 { flags.insert(.control) }
        return flags
    }
}

/// Where the titles of the copied menu bar go. The sizes are measured from the real menu bar
/// (macOS 27.2, Finder and Chrome): each title is 21 points wider than its text, rounded to the
/// nearest point (Finder 41.1 → 62, Chrome 50.9 → 72), the Apple menu is 34 points wide, and each
/// title starts one point before the previous one ends.
enum MenuMirrorLayout {
    static let titlePadding: CGFloat = 21
    static let appleMenuWidth: CGFloat = 34
    static let overlap: CGFloat = 1

    static func titleWidths(textWidths: [CGFloat], firstIsAppleMenu: Bool) -> [CGFloat] {
        textWidths.enumerated().map { index, width in
            index == 0 && firstIsAppleMenu ? appleMenuWidth : (width + titlePadding).rounded()
        }
    }

    /// The frames of the titles inside the strip, from its left edge.
    static func titleFrames(widths: [CGFloat], height: CGFloat) -> [CGRect] {
        var x: CGFloat = 0
        return widths.map { width in
            defer { x += width - overlap }
            return CGRect(x: x, y: 0, width: width, height: height)
        }
    }

    static func stripWidth(widths: [CGFloat]) -> CGFloat {
        guard !widths.isEmpty else { return 0 }
        return widths.reduce(0, +) - overlap * CGFloat(widths.count - 1)
    }

    /// Space between the bottom of the menu bar and the glass below it: none, so that the glass
    /// touches the menu bar (the user's choice; it was 4).
    static let belowGap: CGFloat = 0
    /// Space between the glass's rounded ends and the first and last titles.
    static let glassPadding: CGFloat = 8

    /// On glass just below the menu bar, centered on `centerX` (the notch's middle on a display
    /// with one), as tall as the menu bar. Nil when the screen shows no menu bar.
    static func belowMenuBarFrame(contentWidth: CGFloat, centerX: CGFloat, screen: CGRect, visible: CGRect) -> CGRect? {
        let height = screen.maxY - visible.maxY
        guard height > 0, contentWidth > 0 else { return nil }
        let width = contentWidth + glassPadding * 2
        return CGRect(x: (centerX - width / 2).rounded(), y: visible.maxY - belowGap - height, width: width, height: height)
    }

    enum Spot: Equatable {
        case inMenuBar(CGRect)
        case belowMenuBar(CGRect)
        case nowhere(String)
    }

    /// Where the titles go for the chosen placement. `notch` is the notch's left and right edges
    /// on a display with one. `covered` names what a frame in the menu bar would cover, if anything.
    static func spot(for placement: MenuMirrorPlacement, contentWidth: CGFloat, screen: CGRect, visible: CGRect,
                     notch: (minX: CGFloat, maxX: CGFloat)?, covered: (CGRect) -> String?) -> Spot {
        let inBar = stripFrame(width: contentWidth, screen: screen, visible: visible)
        let below = belowMenuBarFrame(contentWidth: contentWidth, centerX: notch.map { ($0.minX + $0.maxX) / 2 } ?? screen.midX,
                                      screen: screen, visible: visible)
        guard let inBar, let below else { return .nowhere("the display shows no menu bar") }
        switch placement {
        case .inMenuBar:
            // Chosen by the user, so it stays in the menu bar even behind a notch. It still
            // never covers the real menu or other menu bar items.
            if let item = covered(inBar) { return .nowhere("it would cover \(item)") }
            return .inMenuBar(inBar)
        case .belowMenuBar:
            return .belowMenuBar(below)
        case .automatic:
            // A display with a notch is a laptop's own, where the real menu is near enough
            // (the user's choice). Its middle would be behind the notch (measured: the titles
            // 746-983, the notch 771.5-956.5).
            if notch != nil { return .nowhere("the display has a notch") }
            // The middle is taken by the real menu or other items on a narrow display.
            if covered(inBar) != nil { return .belowMenuBar(below) }
            return .inMenuBar(inBar)
        }
    }

    /// In the middle of the menu bar of this screen, as tall as the menu bar. Nil when the
    /// screen shows no menu bar, as when it hides itself.
    static func stripFrame(width: CGFloat, screen: CGRect, visible: CGRect) -> CGRect? {
        let height = screen.maxY - visible.maxY
        guard height > 0, width > 0 else { return nil }
        return CGRect(x: (screen.midX - width / 2).rounded(), y: visible.maxY, width: width, height: height)
    }
}

/// Where the copied menu titles go.
enum MenuMirrorPlacement: String, CaseIterable {
    /// In the menu bar where its middle is free, below it on glass where the middle is taken,
    /// and not at all on a display with a notch.
    case automatic
    case inMenuBar
    case belowMenuBar

    var title: String {
        switch self {
        case .automatic: return "Automatic"
        case .inMenuBar: return "In Menu Bar"
        case .belowMenuBar: return "Below Menu Bar on Glass"
        }
    }
}

/// The alternates every application has, known by their identifiers (kAXIdentifierAttribute).
/// Accessibility does not tell which items are alternates while a menu is closed (macOS 14 and
/// later, Apple's FB13141185), so these are written here. Other alternates are shown as items.
///
/// Only identifiers decide: not where an item is, nor what is next to it. NSMenu itself pairs an
/// alternate with the item before it when both have the same key and other modifiers, and shows
/// it as an item when they do not (measured: an alternate first in the menu, after a separator,
/// or with another key is shown under all 16 combinations of ⇧⌃⌥⌘).
enum MenuAlternates {
    /// The Apple menu, the same in every application (macOS 27.2, read in Finder, Google Chrome and
    /// pterm): System Information (⌥), Force Quit <application> (⇧), Restart (⌥), Shut Down (⌥)
    /// and Log Out <user> (⌥). An NSMenu made with these showed the same items as the real menu
    /// under all 16 combinations of ⇧⌃⌥⌘. When a later macOS changes the Apple menu, this
    /// changes with it; until then, a missing or new item is shown as read.
    static let appleMenu: Set<String> = [
        "_systemInformationRequested:", "_forceQuitRequested:", "_restartNowRequested:",
        "_shutDownNowRequested:", "_logOutNowRequested:"
    ]

    /// The ones AppKit adds to applications' menus (their titles are AppKit's own, in its
    /// MenuCommands.loctable): Arrange in Front, Zoom All, Close All, Minimize All, Quit and Keep
    /// Windows and Close Other Tabs. Read in 36 applications on macOS 27.2, each was hidden until
    /// a key was held wherever NSMenu pairs it with the item before it.
    static let standard: Set<String> = [
        "alternateArrangeInFront:", "zoomAll:", "closeAll:", "miniaturizeAll:", "NSAlternateQuitMenuItem",
        "performCloseOtherTabs:"
    ]

    static func isAlternate(_ identifier: String?) -> Bool {
        guard let identifier else { return false }
        return appleMenu.contains(identifier) || standard.contains(identifier)
    }
}

/// What Accessibility calls the Apple menu, also on a Japanese system.
enum AppleMenu {
    static let title = "Apple"
}

/// Makes AppKit menus from the items read from another application. Submenus are read only
/// when they open, as the application builds some of them only then.
@MainActor
final class MirroredMenuBuilder: NSObject, NSMenuDelegate {
    /// Told when choosing an item did not reach the application.
    var onFailure: (Error) -> Void = { _ in }

    private final class LazyMenu: NSMenu {
        var load: (() -> [MirroredMenuItem])?
    }

    private final class Choice: NSObject {
        let perform: () throws -> Void
        init(_ perform: @escaping () throws -> Void) { self.perform = perform }
    }

    func menu(title: String, items: [MirroredMenuItem]) -> NSMenu {
        let menu = NSMenu(title: title)
        fill(menu, with: items)
        return menu
    }

    private func fill(_ menu: NSMenu, with items: [MirroredMenuItem]) {
        // The application decides what is enabled; AppKit must not decide it again.
        menu.autoenablesItems = false
        for item in items {
            menu.addItem(menuItem(for: item))
        }
    }

    private func menuItem(for item: MirroredMenuItem) -> NSMenuItem {
        if item.isSeparator { return .separator() }
        let menuItem = NSMenuItem(title: item.title, action: nil, keyEquivalent: "")
        menuItem.isEnabled = item.isEnabled
        menuItem.keyEquivalentModifierMask = item.modifiers
        menuItem.isAlternate = item.isAlternate
        switch item.mark {
        case nil: menuItem.state = .off
        case "-": menuItem.state = .mixed
        default: menuItem.state = .on
        }
        if let shortcut = item.shortcut {
            menuItem.keyEquivalent = shortcut.keyEquivalent
            menuItem.keyEquivalentModifierMask = shortcut.modifiers
        }
        if let load = item.submenu {
            let submenu = LazyMenu(title: item.title)
            submenu.load = load
            submenu.delegate = self
            menuItem.submenu = submenu
        } else {
            menuItem.target = self
            menuItem.action = #selector(choose(_:))
            menuItem.representedObject = Choice(item.perform)
        }
        return menuItem
    }

    nonisolated func menuNeedsUpdate(_ menu: NSMenu) {
        MainActor.assumeIsolated {
            guard let lazy = menu as? LazyMenu, let load = lazy.load else { return }
            lazy.load = nil
            lazy.removeAllItems()
            fill(lazy, with: load())
        }
    }

    @objc private func choose(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? Choice else { return }
        do {
            try choice.perform()
        } catch {
            onFailure(error)
        }
    }

    func chooseForTesting(_ item: NSMenuItem) { choose(item) }
}
