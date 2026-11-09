import AppKit
import XCTest
@testable import SwitchApp

private final class FakeLoginItem: LoginItem {
    var isEnabled = false
    var needsApproval = false
    var registered = 0
    var failure: Error?
    func register() throws {
        if let failure { throw failure }
        registered += 1
        isEnabled = true
    }
    func unregister() throws { isEnabled = false }
}

@MainActor
final class LaunchAtLoginTests: XCTestCase {
    private func defaults() -> UserDefaults {
        let name = "com.tranworks.switch.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    func testTheFirstLaunchTurnsItOn() {
        let item = FakeLoginItem()
        LaunchAtLogin(item: item, defaults: defaults()).setUpOnFirstLaunch()
        XCTAssertTrue(item.isEnabled)
    }

    func testTurningItOffLasts() {
        let item = FakeLoginItem()
        let store = defaults()
        let launchAtLogin = LaunchAtLogin(item: item, defaults: store)
        launchAtLogin.setUpOnFirstLaunch()
        launchAtLogin.toggle()
        XCTAssertFalse(item.isEnabled)
        LaunchAtLogin(item: item, defaults: store).setUpOnFirstLaunch()
        XCTAssertFalse(item.isEnabled, "the next launch must not turn it back on")
    }

    func testTheMenuShowsTheStateAndChangesIt() {
        let item = FakeLoginItem()
        let launchAtLogin = LaunchAtLogin(item: item, defaults: defaults())
        XCTAssertEqual(launchAtLogin.makeMenuItem().state, .off)
        launchAtLogin.toggle()
        XCTAssertEqual(launchAtLogin.makeMenuItem().state, .on)
        let titles = MenuBarController.makeMenu(launchAtLogin: launchAtLogin).items.map(\.title)
        XCTAssertEqual(titles.filter { !$0.isEmpty }, [MenuBarController.aboutTitle, LaunchAtLogin.title, MenuBarController.quitTitle])
    }

    func testAFailedChangeIsReported() {
        struct Refused: Error {}
        let item = FakeLoginItem()
        item.failure = Refused()
        var reported: [String] = []
        LaunchAtLogin(item: item, defaults: defaults(), onFailure: { reported.append($0) }).toggle()
        XCTAssertEqual(reported.count, 1)
    }
}

@MainActor
final class SwitchSettingsTests: XCTestCase {
    private func defaults() -> UserDefaults {
        let name = "com.tranworks.switch.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    func testTheDefaultsAreWhatSwitchHasAlwaysDone() {
        let settings = SwitchSettings(defaults: defaults())
        XCTAssertTrue(settings.arrangesWindows)
        XCTAssertFalse(settings.centersWindows)
        XCTAssertTrue(settings.minimizesOtherWindows)
        XCTAssertFalse(settings.centersPanel)
        XCTAssertFalse(settings.mirrorsMenu)
        XCTAssertEqual(settings.menuMirrorPlacement, .automatic)
    }

    private func menuMirrorChoices(_ settings: SwitchSettings) throws -> NSMenu {
        try XCTUnwrap(settings.makeMenu().items.first { $0.title == SwitchSettings.menuMirrorTitle }?.submenu)
    }

    func testOffAndThePlacesAreOneChoiceInOneSubmenu() throws {
        let store = defaults()
        let settings = SwitchSettings(defaults: store)
        var told = 0
        settings.onChange = { told += 1 }
        let choices = try menuMirrorChoices(settings)
        XCTAssertEqual(choices.items.map(\.title), ["Off", "Automatic", "In Menu Bar", "Below Menu Bar on Glass"],
                       "every place is in view while it is off")
        XCTAssertEqual(choices.items.map(\.state), [.on, .off, .off, .off])

        let below = choices.items[3]
        NSApp.sendAction(try XCTUnwrap(below.action), to: below.target, from: below)
        var next = SwitchSettings(defaults: store)
        XCTAssertTrue(next.mirrorsMenu, "choosing a place turns it on")
        XCTAssertEqual(next.menuMirrorPlacement, .belowMenuBar, "the next launch must keep it")
        XCTAssertEqual(try menuMirrorChoices(settings).items.map(\.state), [.off, .off, .off, .on])

        let off = try menuMirrorChoices(settings).items[0]
        NSApp.sendAction(try XCTUnwrap(off.action), to: off.target, from: off)
        next = SwitchSettings(defaults: store)
        XCTAssertFalse(next.mirrorsMenu)
        XCTAssertEqual(next.menuMirrorPlacement, .belowMenuBar, "the place is kept for next time")
        XCTAssertEqual(try menuMirrorChoices(settings).items.map(\.state), [.on, .off, .off, .off])
        XCTAssertEqual(told, 2)
    }

    func testEveryChangeIsTold() {
        let settings = SwitchSettings(defaults: defaults())
        var told = 0
        settings.onChange = { told += 1 }
        settings.setMenuMirror(.automatic)
        XCTAssertTrue(settings.mirrorsMenu)
        settings.toggleArrangesWindows()
        settings.toggleCentersWindows()
        settings.toggleMinimizesOtherWindows()
        settings.toggleCentersPanel()
        XCTAssertEqual(told, 5)
    }

    func testCenteringWindowsAndArrangingThemAreNeverOnTogether() {
        let store = defaults()
        let settings = SwitchSettings(defaults: store)
        settings.toggleCentersWindows()
        var next = SwitchSettings(defaults: store)
        XCTAssertTrue(next.centersWindows, "the next launch must keep it")
        XCTAssertFalse(next.arrangesWindows)
        XCTAssertTrue(next.minimizesOtherWindows, "minimizing is a separate choice")

        next.toggleArrangesWindows()
        next = SwitchSettings(defaults: store)
        XCTAssertTrue(next.arrangesWindows)
        XCTAssertFalse(next.centersWindows)

        next.toggleArrangesWindows()
        XCTAssertFalse(next.arrangesWindows)
        XCTAssertFalse(next.centersWindows, "turning one off does not turn the other on")
        next.toggleCentersWindows()
        next.toggleCentersWindows()
        XCTAssertFalse(next.centersWindows)
        XCTAssertFalse(next.arrangesWindows, "turning centering off leaves both off")
    }

    func testEachChoiceLastsAndLeavesTheOthersAlone() {
        let store = defaults()
        SwitchSettings(defaults: store).toggleArrangesWindows()
        var next = SwitchSettings(defaults: store)
        XCTAssertFalse(next.arrangesWindows, "the next launch must keep it")
        XCTAssertTrue(next.minimizesOtherWindows)
        XCTAssertFalse(next.centersPanel)

        next.toggleMinimizesOtherWindows()
        next.toggleCentersPanel()
        next = SwitchSettings(defaults: store)
        XCTAssertFalse(next.minimizesOtherWindows)
        XCTAssertTrue(next.centersPanel)

        next.toggleArrangesWindows()
        XCTAssertTrue(SwitchSettings(defaults: store).arrangesWindows, "it can be turned back on")
    }

    func testThePanelHasAWayToTheSettings() {
        let settings = SwitchSettings(defaults: defaults())
        let panel = WindowPanelController(onApply: { _, _ in }, onRequestPermission: {},
                                          settingsMenu: { settings.makeMenu() })
        XCTAssertFalse(panel.settingsButtonForTesting.isHidden)
        XCTAssertNotNil(panel.settingsButtonForTesting.image)
        XCTAssertEqual(panel.settingsButtonForTesting.image?.accessibilityDescription, SwitchSettings.title)
        XCTAssertEqual(settings.makeMenu().items.map(\.title), settings.makeMenuItem().submenu?.items.map(\.title))
        let without = WindowPanelController(onApply: { _, _ in }, onRequestPermission: {})
        XCTAssertTrue(without.settingsButtonForTesting.isHidden)
    }

    func testTheMenuShowsTheStateAndChangesIt() throws {
        let settings = SwitchSettings(defaults: defaults())
        let menu = MenuBarController.makeMenu(settings: settings)
        let submenu = try XCTUnwrap(menu.items.first { $0.title == SwitchSettings.title }?.submenu)
        XCTAssertEqual(submenu.items.map(\.title),
                       [SwitchSettings.arrangesWindowsTitle, SwitchSettings.centersWindowsTitle,
                        SwitchSettings.minimizesOtherWindowsTitle, SwitchSettings.centersPanelTitle,
                        SwitchSettings.menuMirrorTitle])
        XCTAssertEqual(submenu.items.map(\.state), [.on, .off, .on, .off, .off])

        for item in submenu.items where item.submenu == nil {
            XCTAssertTrue(item.target === settings)
            NSApp.sendAction(try XCTUnwrap(item.action), to: item.target, from: item)
        }
        XCTAssertFalse(settings.arrangesWindows)
        XCTAssertTrue(settings.centersWindows)
        XCTAssertFalse(settings.minimizesOtherWindows)
        XCTAssertTrue(settings.centersPanel)
        XCTAssertFalse(settings.mirrorsMenu, "the app menu is chosen in its own submenu")

        let reopened = try XCTUnwrap(MenuBarController.makeMenu(settings: settings).items.first { $0.title == SwitchSettings.title }?.submenu)
        XCTAssertEqual(reopened.items.map(\.state), [.off, .on, .off, .on, .off])
    }
}

@MainActor
final class MenuBarControllerTests: XCTestCase {
    func testMenuOffersAWayToQuit() throws {
        let menu = MenuBarController.makeMenu()
        XCTAssertEqual(menu.items.last?.title, MenuBarController.quitTitle)
        XCTAssertEqual(menu.items.last?.action, #selector(NSApplication.terminate(_:)))
    }

    func testMenuOffersAboutFirst() throws {
        let about = try XCTUnwrap(MenuBarController.makeMenu().items.first)
        XCTAssertEqual(about.title, MenuBarController.aboutTitle)
        XCTAssertTrue(about.target === AboutPanel.shared)
        XCTAssertEqual(about.action, #selector(AboutPanel.show))
    }

    func testAboutSaysTheVersionFromTheBundleOnce() throws {
        let plistURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Info.plist")
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: plistURL), format: nil) as? [String: Any])
        let options = AboutPanel.options(info: plist)
        XCTAssertEqual(options[.applicationVersion] as? String, plist["CFBundleShortVersionString"] as? String)
        XCTAssertEqual(options[.applicationVersion] as? String, "1.3.0")
        XCTAssertEqual(options[.version] as? String, "")
    }

    func testStatusItemShowsATemplateIconAndReportsClicks() throws {
        var anchors: [NSRect] = []
        let controller = MenuBarController(onClick: { anchors.append($0) })
        defer { controller.invalidate() }
        XCTAssertEqual(controller.imageForTesting?.isTemplate, true)
        controller.clickForTesting()
        XCTAssertEqual(anchors.count, 1)
    }

    func testStatusItemButtonActuallyDrawsTheIcon() throws {
        let controller = MenuBarController(onClick: { _ in })
        defer { controller.invalidate() }
        let button = try XCTUnwrap(controller.buttonForTesting)
        button.layoutSubtreeIfNeeded()
        XCTAssertGreaterThan(button.bounds.width, 0)
        XCTAssertGreaterThan(button.bounds.height, 0)

        let bitmap = try XCTUnwrap(button.bitmapImageRepForCachingDisplay(in: button.bounds))
        button.cacheDisplay(in: button.bounds, to: bitmap)
        var inkPixels = 0
        for x in 0..<bitmap.pixelsWide {
            for y in 0..<bitmap.pixelsHigh where (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.1 {
                inkPixels += 1
            }
        }
        XCTAssertGreaterThan(inkPixels, 10, "the menu bar button rendered blank")
    }

    func testBundleIsAMenuBarOnlyAppWithItsOwnIdentity() throws {
        let plistURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Info.plist")
        let plist = try XCTUnwrap(try PropertyListSerialization.propertyList(from: Data(contentsOf: plistURL), format: nil) as? [String: Any])
        XCTAssertEqual(plist["CFBundleIdentifier"] as? String, "com.tranworks.switch")
        XCTAssertEqual(plist["CFBundleExecutable"] as? String, "SwitchApp")
        XCTAssertEqual(plist["LSUIElement"] as? Bool, true)
    }
}
