import AppKit
import ApplicationServices

struct MenuChoiceError: LocalizedError, Equatable {
    let title: String
    let code: Int32
    var errorDescription: String? { "Could not choose \"\(title)\" in the menu (Accessibility error \(code))." }
}

/// Another application's menu bar, read through Accessibility. Nothing here asks for the
/// permission: without it there is simply no menu bar to read.
///
/// Every read waits for the application's answer, so the menu bar itself is read away from
/// the main thread.
enum AccessibilityMenus {
    struct TopMenu {
        let title: String
        let element: AXUIElement
        /// Where the real title is, in Accessibility coordinates.
        let frame: CGRect?
    }

    struct FrontApplication {
        let menus: [TopMenu]
        /// The focused window's frame, in Accessibility coordinates, to know which display it is on.
        let focusedWindowFrame: CGRect?
    }

    static func read(processIdentifier: pid_t) -> FrontApplication? {
        let application = AXUIElementCreateApplication(processIdentifier)
        guard let bar = element(application, kAXMenuBarAttribute) else { return nil }
        let menus = children(bar).map { item in
            TopMenu(title: string(item, kAXTitleAttribute) ?? "", element: item, frame: frame(of: item))
        }
        guard !menus.isEmpty else { return nil }
        let window = element(application, kAXFocusedWindowAttribute)
        return FrontApplication(menus: menus, focusedWindowFrame: window.flatMap(frame(of:)))
    }

    /// The entries of the menu under a menu bar title or a menu item. `nibs` tells which items
    /// the application's nib files mark as alternates.
    static func items(under element: AXUIElement, nibs: NibMenuTable = .empty) -> [MirroredMenuItem] {
        guard let menu = children(element).first else { return [] }
        return children(menu).map { item($0, nibs: nibs) }
    }

    private static func item(_ element: AXUIElement, nibs: NibMenuTable) -> MirroredMenuItem {
        let title = string(element, kAXTitleAttribute) ?? ""
        let hasSubmenu = !children(element).isEmpty
        let modifiers = number(element, kAXMenuItemCmdModifiersAttribute) ?? 0
        let shortcut = MenuShortcut.from(character: string(element, kAXMenuItemCmdCharAttribute),
                                         virtualKey: number(element, kAXMenuItemCmdVirtualKeyAttribute),
                                         modifiers: modifiers)
        // A custom view, such as Finder's tag colors, also has no title and no shortcut, and
        // cannot be told from a separator while the menu is closed.
        if title.isEmpty && !hasSubmenu && shortcut == nil {
            return MirroredMenuItem(title: "", isSeparator: true)
        }
        var item = MirroredMenuItem(title: title,
                                    isEnabled: (attribute(element, kAXEnabledAttribute) as? Bool) ?? false,
                                    mark: string(element, kAXMenuItemMarkCharAttribute),
                                    shortcut: shortcut)
        item.modifiers = MenuShortcut.flags(modifiers)
        item.identifier = string(element, kAXIdentifierAttribute)
        item.isAlternate = MenuAlternates.isAlternate(item.identifier)
            || nibs.isAlternate(identifier: item.identifier, keyEquivalent: shortcut?.keyEquivalent ?? "",
                                modifiers: item.modifiers)
        if hasSubmenu {
            item.submenu = { items(under: element, nibs: nibs) }
        } else {
            item.perform = {
                let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
                guard result == .success else {
                    throw MenuChoiceError(title: title, code: result.rawValue)
                }
            }
        }
        return item
    }

    private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }

    private static func element(_ parent: AXUIElement, _ name: String) -> AXUIElement? {
        guard let value = attribute(parent, name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    private static func children(_ element: AXUIElement) -> [AXUIElement] {
        (attribute(element, kAXChildrenAttribute) as? [AXUIElement]) ?? []
    }

    private static func string(_ element: AXUIElement, _ name: String) -> String? {
        attribute(element, name) as? String
    }

    private static func number(_ element: AXUIElement, _ name: String) -> Int? {
        (attribute(element, name) as? NSNumber)?.intValue
    }

    private static func frame(of element: AXUIElement) -> CGRect? {
        guard let position = attribute(element, kAXPositionAttribute), let size = attribute(element, kAXSizeAttribute),
              CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero
        var extent = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(size as! AXValue, .cgSize, &extent) else { return nil }
        return CGRect(origin: origin, size: extent)
    }
}
