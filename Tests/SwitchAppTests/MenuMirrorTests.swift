import AppKit
import Carbon.HIToolbox
import XCTest
@testable import SwitchApp

final class MenuShortcutTests: XCTestCase {
    private func key(_ value: Int) -> String { String(Character(UnicodeScalar(UInt32(value))!)) }

    func testCommandIsImpliedAndTheLetterKeepsShiftOutOfTheKey() {
        // Finder: New Finder Window reports "N" and 0, New Folder "N" and 1 (measured).
        XCTAssertEqual(MenuShortcut.from(character: "N", virtualKey: nil, modifiers: 0),
                       MenuShortcut(keyEquivalent: "n", modifiers: [.command]))
        XCTAssertEqual(MenuShortcut.from(character: "N", virtualKey: nil, modifiers: 1),
                       MenuShortcut(keyEquivalent: "n", modifiers: [.command, .shift]))
    }

    func testEachModifierBit() {
        XCTAssertEqual(MenuShortcut.from(character: "W", virtualKey: nil, modifiers: 2)?.modifiers, [.command, .option])
        XCTAssertEqual(MenuShortcut.from(character: "O", virtualKey: nil, modifiers: 4)?.modifiers, [.command, .control])
        XCTAssertEqual(MenuShortcut.from(character: "T", virtualKey: nil, modifiers: 5)?.modifiers, [.command, .shift, .control])
        XCTAssertEqual(MenuShortcut.from(character: "F", virtualKey: nil, modifiers: 8)?.modifiers, [])
    }

    func testNoCharacterMeansNoShortcut() {
        // Finder: New Smart Folder reports no character and 8 (measured).
        XCTAssertNil(MenuShortcut.from(character: nil, virtualKey: nil, modifiers: 8))
        XCTAssertNil(MenuShortcut.from(character: "", virtualKey: nil, modifiers: 0))
    }

    func testKeysWithoutACharacterComeFromTheKeyCode() {
        // Finder: Move to Trash reports an empty character and key code 51 (measured).
        XCTAssertEqual(MenuShortcut.from(character: "", virtualKey: kVK_Delete, modifiers: 0),
                       MenuShortcut(keyEquivalent: key(NSBackspaceCharacter), modifiers: [.command]))
        XCTAssertEqual(MenuShortcut.from(character: nil, virtualKey: kVK_LeftArrow, modifiers: 0)?.keyEquivalent,
                       key(NSLeftArrowFunctionKey))
        XCTAssertEqual(MenuShortcut.from(character: nil, virtualKey: kVK_F5, modifiers: 8)?.keyEquivalent,
                       key(NSF5FunctionKey))
    }
}

final class MenuMirrorLayoutTests: XCTestCase {
    func testTitlesAreAsWideAsTheRealOnes() {
        // Finder's menu bar (measured): the Apple menu 34 wide, "Finder" 41.1 of text in 62,
        // "ファイル" 48 in 69; Chrome's "Chrome" 50.9 in 72.
        let widths = MenuMirrorLayout.titleWidths(textWidths: [9, 41.1, 48, 50.9], firstIsAppleMenu: true)
        XCTAssertEqual(widths, [34, 62, 69, 72])
        XCTAssertEqual(MenuMirrorLayout.titleWidths(textWidths: [9], firstIsAppleMenu: false), [30])
    }

    func testEachTitleStartsAPointBeforeThePreviousEnds() {
        // Finder (measured): Apple at 10 width 34, Finder at 43, ファイル at 104 after 62.
        let frames = MenuMirrorLayout.titleFrames(widths: [34, 62, 69], height: 30)
        XCTAssertEqual(frames.map(\.minX), [0, 33, 94])
        XCTAssertEqual(frames.map(\.height), [30, 30, 30])
        XCTAssertEqual(MenuMirrorLayout.stripWidth(widths: [34, 62, 69]), 163)
        XCTAssertEqual(MenuMirrorLayout.stripWidth(widths: []), 0)
    }

    func testTheStripIsInTheMiddleOfTheMenuBar() {
        // The wide display here: 5120 x 1440 with a 30-point menu bar (measured).
        let frame = MenuMirrorLayout.stripFrame(width: 600, screen: CGRect(x: 0, y: 0, width: 5120, height: 1440),
                                                visible: CGRect(x: 0, y: 0, width: 5120, height: 1410))
        XCTAssertEqual(frame, CGRect(x: 2260, y: 1410, width: 600, height: 30))
        let second = MenuMirrorLayout.stripFrame(width: 200, screen: CGRect(x: -1000, y: 0, width: 1000, height: 800),
                                                 visible: CGRect(x: -1000, y: 70, width: 1000, height: 705))
        XCTAssertEqual(second, CGRect(x: -600, y: 775, width: 200, height: 25))
    }

    func testBelowANotchTheTitlesSitOnGlassCenteredOnIt() {
        // The built-in display here (measured): 1728 x 1117, the menu bar 33 tall, the notch
        // between 771.5 and 956.5; the titles 237 wide.
        let frame = MenuMirrorLayout.belowMenuBarFrame(contentWidth: 237, centerX: (771.5 + 956.5) / 2,
                                                     screen: CGRect(x: 0, y: 0, width: 1728, height: 1117),
                                                     visible: CGRect(x: 0, y: 0, width: 1728, height: 1084))
        XCTAssertEqual(frame, CGRect(x: 738, y: 1051, width: 253, height: 33))
        XCTAssertNil(MenuMirrorLayout.belowMenuBarFrame(contentWidth: 237, centerX: 864,
                                                      screen: CGRect(x: 0, y: 0, width: 1728, height: 1117),
                                                      visible: CGRect(x: 0, y: 0, width: 1728, height: 1117)))
    }

    // The built-in display here (measured): 1728 x 1117, a 33-point menu bar, the notch 771.5-956.5.
    private let notched = (screen: CGRect(x: 0, y: 0, width: 1728, height: 1117), visible: CGRect(x: 0, y: 0, width: 1728, height: 1084))
    // The wide display: 5120 x 1440, a 30-point menu bar, no notch.
    private let wide = (screen: CGRect(x: 0, y: 0, width: 5120, height: 1440), visible: CGRect(x: 0, y: 0, width: 5120, height: 1410))

    private func spot(_ placement: MenuMirrorPlacement, _ display: (screen: CGRect, visible: CGRect),
                      notch: (minX: CGFloat, maxX: CGFloat)? = nil, covered: String? = nil) -> MenuMirrorLayout.Spot {
        MenuMirrorLayout.spot(for: placement, contentWidth: 237, screen: display.screen, visible: display.visible,
                              notch: notch, covered: { _ in covered })
    }

    func testAutomaticUsesTheMenuBarWhereItsMiddleIsFree() {
        XCTAssertEqual(spot(.automatic, wide), .inMenuBar(CGRect(x: 2442, y: 1410, width: 237, height: 30)))
    }

    func testAutomaticShowsNothingOnADisplayWithANotch() {
        XCTAssertEqual(spot(.automatic, notched, notch: (771.5, 956.5)), .nowhere("the display has a notch"))
        XCTAssertEqual(spot(.belowMenuBar, notched, notch: (771.5, 956.5)), .belowMenuBar(CGRect(x: 738, y: 1051, width: 253, height: 33)),
                       "chosen by the user, it still goes below the notch")
    }

    func testAutomaticGoesBelowWhereTheMiddleIsTaken() {
        XCTAssertEqual(spot(.automatic, wide, covered: "the menu Help"), .belowMenuBar(CGRect(x: 2434, y: 1380, width: 253, height: 30)))
    }

    func testInTheMenuBarStaysThereEvenBehindANotchButNeverCoversItems() {
        XCTAssertEqual(spot(.inMenuBar, notched, notch: (771.5, 956.5)), .inMenuBar(CGRect(x: 746, y: 1084, width: 237, height: 33)))
        XCTAssertEqual(spot(.inMenuBar, wide, covered: "the menu Help"), .nowhere("it would cover the menu Help"))
    }

    func testBelowTheMenuBarIsCenteredOnTheDisplayWithoutANotch() {
        XCTAssertEqual(spot(.belowMenuBar, wide), .belowMenuBar(CGRect(x: 2434, y: 1380, width: 253, height: 30)))
        XCTAssertEqual(spot(.belowMenuBar, wide, covered: "the menu Help"), .belowMenuBar(CGRect(x: 2434, y: 1380, width: 253, height: 30)),
                       "below the menu bar covers nothing in it")
    }

    func testNoMenuBarMeansNowhereWhateverThePlacement() {
        let hidden = (screen: CGRect(x: 0, y: 0, width: 1728, height: 1117), visible: CGRect(x: 0, y: 0, width: 1728, height: 1117))
        for placement in MenuMirrorPlacement.allCases {
            XCTAssertEqual(spot(placement, hidden), .nowhere("the display shows no menu bar"))
        }
    }

    func testNoMenuBarMeansNoStrip() {
        let hidden = MenuMirrorLayout.stripFrame(width: 600, screen: CGRect(x: 0, y: 0, width: 1000, height: 800),
                                                 visible: CGRect(x: 0, y: 0, width: 1000, height: 800))
        XCTAssertNil(hidden, "a menu bar that hides itself leaves no room")
        XCTAssertNil(MenuMirrorLayout.stripFrame(width: 0, screen: CGRect(x: 0, y: 0, width: 1000, height: 800),
                                                 visible: CGRect(x: 0, y: 0, width: 1000, height: 770)))
    }
}

@MainActor
final class MirroredMenuBuilderTests: XCTestCase {
    func testTheMenuShowsWhatTheApplicationSays() {
        let builder = MirroredMenuBuilder()
        let menu = builder.menu(title: "ファイル", items: [
            MirroredMenuItem(title: "新規Finderウインドウ", shortcut: MenuShortcut(keyEquivalent: "n", modifiers: [.command])),
            MirroredMenuItem(title: "新規フォルダ", isEnabled: false, shortcut: MenuShortcut(keyEquivalent: "n", modifiers: [.command, .shift])),
            MirroredMenuItem(title: "", isSeparator: true),
            MirroredMenuItem(title: "科学計算", mark: "✓"),
            MirroredMenuItem(title: "一部", mark: "-")
        ])
        XCTAssertFalse(menu.autoenablesItems, "the application decides what is enabled")
        XCTAssertEqual(menu.items.map(\.title), ["新規Finderウインドウ", "新規フォルダ", "", "科学計算", "一部"])
        XCTAssertEqual(menu.items.map(\.isEnabled), [true, false, false, true, true], "AppKit reports a separator as disabled")
        XCTAssertTrue(menu.items[2].isSeparatorItem)
        XCTAssertEqual(menu.items[1].keyEquivalent, "n")
        XCTAssertEqual(menu.items[1].keyEquivalentModifierMask, [.command, .shift])
        XCTAssertEqual(menu.items.map(\.state), [.off, .off, .off, .on, .mixed])
    }

    func testChoosingAnItemChoosesItInTheApplication() throws {
        let builder = MirroredMenuBuilder()
        var chosen: [String] = []
        var failures: [Error] = []
        builder.onFailure = { failures.append($0) }
        let menu = builder.menu(title: "表示", items: [
            MirroredMenuItem(title: "基本", perform: { chosen.append("基本") }),
            MirroredMenuItem(title: "壊れた", perform: { throw MenuChoiceError(title: "壊れた", code: -25204) })
        ])
        builder.chooseForTesting(menu.items[0])
        XCTAssertEqual(chosen, ["基本"])
        XCTAssertTrue(failures.isEmpty)

        builder.chooseForTesting(menu.items[1])
        XCTAssertEqual(failures as? [MenuChoiceError], [MenuChoiceError(title: "壊れた", code: -25204)], "a failure is told, not swallowed")
    }

    func testASubmenuIsReadWhenItOpens() throws {
        let builder = MirroredMenuBuilder()
        var reads = 0
        let menu = builder.menu(title: "ファイル", items: [
            MirroredMenuItem(title: "このアプリケーションで開く", submenu: {
                reads += 1
                return [MirroredMenuItem(title: "テキストエディット")]
            })
        ])
        let submenu = try XCTUnwrap(menu.items[0].submenu)
        XCTAssertNil(menu.items[0].representedObject, "an item with a submenu only opens it, and has nothing to choose")
        XCTAssertFalse(menu.items[0].target === builder)
        XCTAssertEqual(reads, 0, "nothing is read before the submenu opens")

        submenu.delegate?.menuNeedsUpdate?(submenu)
        XCTAssertEqual(submenu.items.map(\.title), ["テキストエディット"])
        submenu.delegate?.menuNeedsUpdate?(submenu)
        XCTAssertEqual(reads, 1, "it is read once each time the menu is made")
    }
}

final class MenuAlternatesTests: XCTestCase {
    func testOnlyTheKnownIdentifiersAreAlternates() {
        for identifier in ["_systemInformationRequested:", "_forceQuitRequested:", "_restartNowRequested:",
                           "_shutDownNowRequested:", "_logOutNowRequested:",
                           "alternateArrangeInFront:", "zoomAll:", "closeAll:", "miniaturizeAll:", "NSAlternateQuitMenuItem",
                           "performCloseOtherTabs:"] {
            XCTAssertTrue(MenuAlternates.isAlternate(identifier), identifier)
        }
        for identifier in ["_aboutThisMacRequested:", "_logOutRequested:", "performClose:", "arrangeInFront:",
                           "_NS:571", "commandDispatch:", ""] {
            XCTAssertFalse(MenuAlternates.isAlternate(identifier), "\(identifier) is shown as an item")
        }
        XCTAssertFalse(MenuAlternates.isAlternate(nil))
    }

    func testModifierFlagsWithoutAKey() {
        XCTAssertEqual(MenuShortcut.flags(0), [.command])
        XCTAssertEqual(MenuShortcut.flags(10), [.option], "no Command, with Option")
        XCTAssertEqual(MenuShortcut.flags(3), [.command, .shift, .option])
    }

    @MainActor
    func testNSMenuGetsTheAlternatesAndTheirKeys() {
        var about = MirroredMenuItem(title: "このMacについて")
        about.modifiers = [.command]
        var information = MirroredMenuItem(title: "システム情報")
        information.modifiers = [.option]
        information.isAlternate = true
        var close = MirroredMenuItem(title: "閉じる", shortcut: MenuShortcut(keyEquivalent: "w", modifiers: [.command]))
        close.modifiers = [.command]
        var closeAll = MirroredMenuItem(title: "すべてを閉じる", shortcut: MenuShortcut(keyEquivalent: "w", modifiers: [.command, .option]))
        closeAll.modifiers = [.command, .option]
        closeAll.isAlternate = true
        let menu = MirroredMenuBuilder().menu(title: "test", items: [about, information, close, closeAll])
        XCTAssertEqual(menu.items.map(\.isAlternate), [false, true, false, true])
        XCTAssertEqual(menu.items[1].keyEquivalent, "")
        XCTAssertEqual(menu.items[1].keyEquivalentModifierMask, [.option], "System Information appears with ⌥ alone")
        XCTAssertEqual(menu.items[3].keyEquivalent, "w")
        XCTAssertEqual(menu.items[3].keyEquivalentModifierMask, [.command, .option])
    }
}

@MainActor
final class MenuMirrorControllerTests: XCTestCase {
    func testOffOrWithoutPermissionNothingIsShown() {
        for (enabled, trusted) in [(false, true), (true, false), (false, false)] {
            let mirror = MenuMirrorController(isEnabled: { enabled }, isTrusted: { trusted },
                                              menuBarAppearance: { nil }, onFailure: { _ in XCTFail("nothing to report") })
            mirror.refresh()
            XCTAssertFalse(mirror.isVisibleForTesting, "enabled \(enabled), trusted \(trusted)")
            XCTAssertTrue(mirror.titlesForTesting.isEmpty)
        }
    }

    func testTheTitlesUseTheMenuBarStyle() {
        let view = MenuMirrorTitlesView(frame: NSRect(x: 0, y: 0, width: 400, height: 30))
        view.setTitles(["Apple", "Finder", "ファイル"], firstIsAppleMenu: true)
        XCTAssertEqual(view.titleFrames.count, 3)
        XCTAssertEqual(view.titleFrames[0].width, MenuMirrorLayout.appleMenuWidth)
        XCTAssertEqual(view.titleFrames.map(\.height), [30, 30, 30])
        XCTAssertEqual(view.contentWidth, MenuMirrorLayout.stripWidth(widths: view.titleFrames.map(\.width)))
    }

    func testTheAppleLogoIsAsLargeAndAsHighAsTheRealOne() {
        // The real logo, measured on a 2x screenshot: 25 x 31 pixels, its middle 0.75 points above the bar's.
        let font = NSFont.menuBarFont(ofSize: MenuMirrorTitlesView.appleLogoPointSize)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: MenuMirrorTitlesView.appleLogo, attributes: [.font: font]))
        let ink = CTLineGetImageBounds(line, nil)
        XCTAssertEqual(ink.width, 12.5, accuracy: 0.25)
        XCTAssertEqual(ink.height, 15.5, accuracy: 0.25)

        let view = MenuMirrorTitlesView(frame: NSRect(x: 0, y: 0, width: 400, height: 30))
        view.setTitles(["Apple", "Finder"], firstIsAppleMenu: true)
        let frame = view.titleFrames[0]
        let origin = view.textOrigin(at: 0, in: frame)
        let baseline = origin.y - font.descender
        XCTAssertEqual(baseline + ink.midY, frame.midY + 0.75, accuracy: 0.01)
        XCTAssertEqual(origin.x + ink.midX, frame.midX, accuracy: 0.01, "centered from side to side, as the real one is")
    }
}
