import AppKit

/// What the user has chosen about how Switch behaves, kept in the user defaults so that it
/// lasts between launches. Each value is read when it is needed, so a change takes effect at
/// the next switch or the next time the panel is placed.
@MainActor
final class SwitchSettings: NSObject {
    static let title = "Settings"
    static let arrangesWindowsTitle = "Arrange Windows Automatically"
    static let centersWindowsTitle = "Center Windows on Display"
    static let minimizesOtherWindowsTitle = "Minimize Other Windows"
    static let centersPanelTitle = "Show Panel in Center of Display"
    static let menuMirrorTitle = "App Menu in Menu Bar"
    static let menuMirrorOffTitle = "Off"

    private static let arrangesWindowsKey = "arrangesWindows"
    private static let centersWindowsKey = "centersWindows"
    private static let minimizesOtherWindowsKey = "minimizesOtherWindows"
    private static let centersPanelKey = "centersPanel"
    private static let mirrorsMenuKey = "mirrorsMenu"
    private static let menuMirrorPlacementKey = "menuMirrorPlacement"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Self.arrangesWindowsKey: true,
            Self.centersWindowsKey: false,
            Self.minimizesOtherWindowsKey: true,
            Self.centersPanelKey: false,
            Self.mirrorsMenuKey: false,
            Self.menuMirrorPlacementKey: MenuMirrorPlacement.automatic.rawValue
        ])
    }

    /// Chosen windows take the size and place of equal columns. Off, they stay as they are.
    var arrangesWindows: Bool { defaults.bool(forKey: Self.arrangesWindowsKey) }
    /// Chosen windows keep their size and move to the center of the display. Turning this on
    /// turns off arranging, and turning arranging on turns this off.
    var centersWindows: Bool { defaults.bool(forKey: Self.centersWindowsKey) }
    /// The chosen application's other windows go to the Dock. Off, they stay behind the chosen ones.
    var minimizesOtherWindows: Bool { defaults.bool(forKey: Self.minimizesOtherWindowsKey) }
    /// The panel opens in the center of the display. Off, it opens below the menu bar icon.
    var centersPanel: Bool { defaults.bool(forKey: Self.centersPanelKey) }
    /// The front application's menu titles are repeated in the middle of the menu bar.
    var mirrorsMenu: Bool { defaults.bool(forKey: Self.mirrorsMenuKey) }
    /// Where those titles go. A value this version does not know reads as automatic.
    var menuMirrorPlacement: MenuMirrorPlacement {
        defaults.string(forKey: Self.menuMirrorPlacementKey).flatMap(MenuMirrorPlacement.init(rawValue:)) ?? .automatic
    }

    /// Told after any choice changes, for what has to follow at once rather than at next use.
    var onChange: () -> Void = {}

    func makeMenu() -> NSMenu {
        let menu = NSMenu(title: Self.title)
        menu.addItem(toggleItem(Self.arrangesWindowsTitle, isOn: arrangesWindows, action: #selector(toggleArrangesWindows)))
        menu.addItem(toggleItem(Self.centersWindowsTitle, isOn: centersWindows, action: #selector(toggleCentersWindows)))
        menu.addItem(toggleItem(Self.minimizesOtherWindowsTitle, isOn: minimizesOtherWindows, action: #selector(toggleMinimizesOtherWindows)))
        menu.addItem(toggleItem(Self.centersPanelTitle, isOn: centersPanel, action: #selector(toggleCentersPanel)))
        // Off and the places are one choice in one submenu: choosing an item closes the menu, so
        // a place that appeared only after turning it on would not be seen (the user's finding).
        let mirrorItem = NSMenuItem(title: Self.menuMirrorTitle, action: nil, keyEquivalent: "")
        let choices = NSMenu(title: Self.menuMirrorTitle)
        let off = toggleItem(Self.menuMirrorOffTitle, isOn: !mirrorsMenu, action: #selector(chooseMenuMirror(_:)))
        choices.addItem(off)
        for placement in MenuMirrorPlacement.allCases {
            let item = toggleItem(placement.title, isOn: mirrorsMenu && placement == menuMirrorPlacement, action: #selector(chooseMenuMirror(_:)))
            item.representedObject = placement.rawValue
            choices.addItem(item)
        }
        mirrorItem.submenu = choices
        menu.addItem(mirrorItem)
        return menu
    }

    func makeMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: Self.title, action: nil, keyEquivalent: "")
        item.submenu = makeMenu()
        return item
    }

    private func toggleItem(_ title: String, isOn: Bool, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = isOn ? .on : .off
        return item
    }

    @objc func toggleArrangesWindows() {
        let isOn = !arrangesWindows
        defaults.set(isOn, forKey: Self.arrangesWindowsKey)
        if isOn { defaults.set(false, forKey: Self.centersWindowsKey) }
        onChange()
    }

    @objc func toggleCentersWindows() {
        let isOn = !centersWindows
        defaults.set(isOn, forKey: Self.centersWindowsKey)
        if isOn { defaults.set(false, forKey: Self.arrangesWindowsKey) }
        onChange()
    }

    @objc func toggleMinimizesOtherWindows() {
        defaults.set(!minimizesOtherWindows, forKey: Self.minimizesOtherWindowsKey)
        onChange()
    }

    @objc func toggleCentersPanel() {
        defaults.set(!centersPanel, forKey: Self.centersPanelKey)
        onChange()
    }

    /// Off, or on in one of the places. Off keeps the last place for the next time it is turned on.
    @objc func chooseMenuMirror(_ sender: NSMenuItem) {
        setMenuMirror((sender.representedObject as? String).flatMap(MenuMirrorPlacement.init(rawValue:)))
    }

    func setMenuMirror(_ placement: MenuMirrorPlacement?) {
        defaults.set(placement != nil, forKey: Self.mirrorsMenuKey)
        if let placement { defaults.set(placement.rawValue, forKey: Self.menuMirrorPlacementKey) }
        onChange()
    }
}
