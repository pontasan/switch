import AppKit
import XCTest
@testable import SwitchApp

final class NibMenuItemsTests: XCTestCase {
    /// Compiled with `xcrun ibtool --compile` (Xcode, macOS 27.2) from a xib with two items:
    /// "PrimaryItem" (⌘W) and "AlternateItem" (⌥⌘W, an alternate). It is a NIBArchive.
    private let compiledNib = Data(base64Encoded: "TklCQXJjaGl2ZQEAAAAKAAAAJAAAADIAAAAjAAAAngAAAGAAAADSAgAADAAAAO0EAACAgIKBgoqCjIGDjYGEjoGFj4GGkIWClYGDloGHl4KDmYGFmoOInYqDp4GDqIGJqYWDroGDr4GKsIKDsoGJs4WDuIGKuYKDu4GIvIuDx4GGyIWGzYaG04aL2YGL2oGL24GL3IGL3YGF3oGG34GYTlNIaWRkZW5JblJlcHJlc2VudGF0aW9uiE5TLmJ5dGVzlFVJTmliRW5jb2RlckVtcHR5S2V5l05TQWNjZXNzaWJpbGl0eU9pZHNLZXlzj05TT2JqZWN0c1ZhbHVlc45OU0lubGluZWRWYWx1ZYtOU01lbnVJdGVtc4lOU09uSW1hZ2WNTlNNbmVtb25pY0xvY4tOU0NsYXNzTmFtZYpOUy5zcGVjaWFsik5TLnNpemV2YWyQTlNWaXNpYmxlV2luZG93c41OU0lzQWx0ZXJuYXRljk5TUmVzb3VyY2VOYW1lmU5TQWNjZXNzaWJpbGl0eUNvbm5lY3RvcnONTlNPYmplY3RzS2V5c41JQk5hbWVzcGFjZUlEjE5TT2lkc1ZhbHVlc5lOU0FjY2Vzc2liaWxpdHlPaWRzVmFsdWVzh05TVGl0bGWKTlNPaWRzS2V5c41OU0Nvbm5lY3Rpb25zoU5TQWxsb3dzS2V5RXF1aXZhbGVudExvY2FsaXphdGlvbopOU0tleUVxdWl2iU5TLmludHZhbI1JQi5vYmplY3RkYXRhnk5TQWxsb3dzS2V5RXF1aXZhbGVudE1pcnJvcmluZ4ZOU01lbnWMSUJEZXNpZ25TaXplhk5TUm9vdJpJQi5zeXN0ZW1Gb250VXBkYXRlVmVyc2lvbppJQkRlc2lnbkltYWdlQ29uZmlndXJhdGlvbpFOU0tleUVxdWl2TW9kTWFza4xOU01peGVkSW1hZ2WaCgEAAACfAAGeCgIAAACMCgQAAACWCgUAAACQCgYAAACEChoAAACVChsAAACSChwAAACPCiIAAACDCiMAAACTCiMAAACJCgMAAACBCIhOU09iamVjdIUFhQWFBYIKBwAAAIIKCQAAAIIKDAAAAIIKGAAAAIkKCAAAAIEIjU5TQXBwbGljYXRpb26UCgoAAACGCgsAAACBCIFNhQWCCgwAAACCChgAAACcCgkAAACXBZsFlAoNAAAAmAoOAAAAoQIAABAAiAL///9/hwoPAAAAogoUAAAAgASBCItQcmltYXJ5SXRlbYEIgXeJChAAAACOChEAAACRCZ0KEgAAAKAJgQiHTlNJbWFnZYEIj05TTWVudUNoZWNrbWFya4oAAosKEwAAAIEIiHsxOCwgMTZ9iQoQAAAAjgoVAAAAkQmdChYAAACgCYEIkE5TTWVudU1peGVkU3RhdGWKAAKLChcAAACBCId7MTgsIDR9nAoJAAAAjQWXBZsFlAoZAAAAmAoOAAAAoQIAABgAiAL///9/hwoPAAAAogoUAAAAgASBCI1BbHRlcm5hdGVJdGVthQWCCgIAAACCCgIAAACCCgkAAACCCgkAAACFBYIKAgAAAIIKBwAAAIIKCQAAAIIKDAAAAIIKGAAAAIUFggodAAAAggoeAAAAggofAAAAggogAAAAggohAAAAmQABmQACmQADmQAEmQAFhQWFBYmATlNPYmplY3QAj4BOU0lCT2JqZWN0RGF0YQCPgE5TQ3VzdG9tT2JqZWN0AImATlNTdHJpbmcAjYBOU011dGFibGVTZXQAj4BOU011dGFibGVBcnJheQCIgE5TQXJyYXkAh4BOU01lbnUAi4BOU01lbnVJdGVtAJGATlNDdXN0b21SZXNvdXJjZQCIgE5TVmFsdWUAiYBOU051bWJlcgA=")!

    func testANIBArchiveGivesItsMenuItemsByObjectNumber() throws {
        XCTAssertTrue(compiledNib.starts(with: Array("NIBArchive".utf8)))
        let items = try XCTUnwrap(NibFile.menuItems(in: compiledNib))
        XCTAssertEqual(items.count, 2)
        let alternates = items.filter { $0.value.isAlternate }
        XCTAssertEqual(alternates.count, 1)
        XCTAssertEqual(alternates.first?.value, NibMenuItem(storedKey: "w", storedMask: Int(NSEvent.ModifierFlags([.command, .option]).rawValue), isAlternate: true))
        XCTAssertEqual(items.filter { !$0.value.isAlternate }.first?.value.modifiers, [.command])
    }

    func testAKeyedArchiveGivesItsMenuItemsByObjectNumber() throws {
        let menu = NSMenu(title: "File")
        menu.addItem(NSMenuItem(title: "Close", action: nil, keyEquivalent: "w"))
        let closeAll = NSMenuItem(title: "Close All", action: nil, keyEquivalent: "w")
        closeAll.keyEquivalentModifierMask = [.command, .option]
        closeAll.isAlternate = true
        menu.addItem(closeAll)
        let save = NSMenuItem(title: "Save As", action: nil, keyEquivalent: "S")
        menu.addItem(save)
        let data = try NSKeyedArchiver.archivedData(withRootObject: menu, requiringSecureCoding: false)
        let items = try XCTUnwrap(NibFile.menuItems(in: data))
        XCTAssertEqual(Set(items.values.map(\.keyEquivalent)), ["w", "s"])
        XCTAssertEqual(items.values.filter(\.isAlternate).map(\.modifiers), [[.command, .option]])
        XCTAssertEqual(items.values.first { $0.keyEquivalent == "s" }?.modifiers, [.command, .shift],
                       "an upper-case key means Shift")

        // The object numbers are the places in "$objects".
        let archive = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let objects = try XCTUnwrap(archive["$objects"] as? [Any])
        for number in items.keys {
            XCTAssertEqual((objects[number] as? [String: Any])?["NSTitle"] != nil, true, "object \(number) is a menu item")
        }
    }

    func testWhatIsNotANibIsNotRead() {
        XCTAssertNil(NibFile.menuItems(in: Data()))
        XCTAssertNil(NibFile.menuItems(in: Data("NIBArchive".utf8)), "a header cut short")
        XCTAssertNil(NibFile.menuItems(in: Data("bplist00".utf8)))
        XCTAssertNil(NibFile.menuItems(in: compiledNib.prefix(200)), "a nib cut short is not read at all")
        XCTAssertNil(NibFile.menuItems(in: Data("<?xml".utf8)))
    }

    func testTheTableNeedsTheSameKeysAndAgreement() {
        var table = NibMenuTable()
        let closeAll = NibMenuItem(storedKey: "w", storedMask: Int(NSEvent.ModifierFlags([.command, .option]).rawValue), isAlternate: true)
        table.add([863: closeAll])
        XCTAssertTrue(table.isAlternate(identifier: "_NS:863", keyEquivalent: "w", modifiers: [.command, .option]))
        XCTAssertFalse(table.isAlternate(identifier: "_NS:863", keyEquivalent: "w", modifiers: [.command]),
                       "another item with the same number in another nib")
        XCTAssertFalse(table.isAlternate(identifier: "_NS:864", keyEquivalent: "w", modifiers: [.command, .option]))
        XCTAssertFalse(table.isAlternate(identifier: "closeAll:", keyEquivalent: "w", modifiers: [.command, .option]))
        XCTAssertFalse(table.isAlternate(identifier: nil, keyEquivalent: "", modifiers: []))

        // An item the nib names (NSMenuItemIdentifier), as iTerm2's "Copy with Styles".
        table.add([1193: NibMenuItem(storedKey: "c", storedMask: Int(NSEvent.ModifierFlags([.command, .option]).rawValue),
                                     isAlternate: true, identifier: "Copy with Styles")])
        XCTAssertTrue(table.isAlternate(identifier: "Copy with Styles", keyEquivalent: "c", modifiers: [.command, .option]))
        XCTAssertFalse(table.isAlternate(identifier: "Copy with Styles", keyEquivalent: "c", modifiers: [.command]))
        XCTAssertFalse(table.isAlternate(identifier: "Copy", keyEquivalent: "c", modifiers: [.command, .option]))

        // Two nibs with the same number and the same keys, one an alternate and one not: shown.
        table.add([863: NibMenuItem(storedKey: "w", storedMask: Int(NSEvent.ModifierFlags([.command, .option]).rawValue), isAlternate: false)])
        XCTAssertFalse(table.isAlternate(identifier: "_NS:863", keyEquivalent: "w", modifiers: [.command, .option]))
    }

    /// A bundle with the compiled nib, a translated copy and a file that is not a nib.
    private func makeBundle(in folder: URL, signed: Bool) throws -> URL {
        let bundle = folder.appendingPathComponent("Test.app")
        let resources = bundle.appendingPathComponent("Contents/Resources/Base.lproj")
        try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        try compiledNib.write(to: resources.appendingPathComponent("MainMenu.nib"))
        try Data("not a nib".utf8).write(to: resources.appendingPathComponent("Broken.nib"))
        let translated = bundle.appendingPathComponent("Contents/Resources/ja.lproj")
        try FileManager.default.createDirectory(at: translated, withIntermediateDirectories: true)
        try compiledNib.write(to: translated.appendingPathComponent("MainMenu.nib"))
        let executable = bundle.appendingPathComponent("Contents/MacOS")
        try FileManager.default.createDirectory(at: executable, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/usr/bin/true"), to: executable.appendingPathComponent("Test"))
        try Data("""
            <?xml version="1.0" encoding="UTF-8"?>
            <plist version="1.0"><dict>
            <key>CFBundleIdentifier</key><string>com.example.nibtest</string>
            <key>CFBundleExecutable</key><string>Test</string>
            <key>CFBundlePackageType</key><string>APPL</string>
            </dict></plist>
            """.utf8).write(to: bundle.appendingPathComponent("Contents/Info.plist"))
        if signed { try sign(bundle) }
        return bundle
    }

    /// Signs ad hoc, which seals every file of the bundle as a Developer ID signature does.
    private func sign(_ bundle: URL) throws {
        let codesign = Process()
        codesign.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        codesign.arguments = ["--force", "--sign", "-", bundle.path]
        codesign.standardError = FileHandle.nullDevice
        try codesign.run()
        codesign.waitUntilExit()
        XCTAssertEqual(codesign.terminationStatus, 0)
    }

    private func temporaryFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        return folder
    }

    func testOnlyWhatCanMakeAnAlternateIsKept() throws {
        let folder = try temporaryFolder()
        let table = NibMenuTables.read(try makeBundle(in: folder, signed: false))
        XCTAssertEqual(table.items.values.map(\.count), [1], "the translated copy and the broken file are not read; the item that is not an alternate is left out")
        XCTAssertTrue(table.isAlternate(identifier: table.items.keys.first.map { "_NS:\($0)" }, keyEquivalent: "w", modifiers: [.command, .option]))
    }

    func testASealedApplicationIsKeptOnDiskUnderItsHash() throws {
        let folder = try temporaryFolder()
        let bundle = try makeBundle(in: folder, signed: true)
        let cache = folder.appendingPathComponent("Cache")
        let first = NibMenuTables(directory: cache).table(forBundleAt: bundle, processIdentifier: 1)
        XCTAssertEqual(first.items.values.map(\.count), [1])
        let hash = try XCTUnwrap(NibMenuTables.sealedHash(of: bundle))
        let files = try FileManager.default.contentsOfDirectory(atPath: cache.path)
        XCTAssertEqual(files.count, 1)
        XCTAssertTrue(files[0].hasSuffix("-\(hash).json"))

        // Switch started again, with the nibs gone: what is on disk is used, whatever the process.
        let nib = bundle.appendingPathComponent("Contents/Resources/Base.lproj/MainMenu.nib")
        try FileManager.default.removeItem(at: nib)
        let again = NibMenuTables(directory: cache)
        XCTAssertEqual(again.table(forBundleAt: bundle, processIdentifier: 2), first)

        // Updated: another hash, read again, and the table of the earlier version removed.
        try sign(bundle)
        XCTAssertNotEqual(NibMenuTables.sealedHash(of: bundle), hash)
        XCTAssertTrue(again.table(forBundleAt: bundle, processIdentifier: 2).items.isEmpty)
        let after = try FileManager.default.contentsOfDirectory(atPath: cache.path)
        XCTAssertEqual(after.count, 1)
        XCTAssertFalse(after[0].contains(hash))
    }

    func testATableThatCannotBeReadOnDiskIsReadAgain() throws {
        let folder = try temporaryFolder()
        let bundle = try makeBundle(in: folder, signed: true)
        let cache = folder.appendingPathComponent("Cache")
        _ = NibMenuTables(directory: cache).table(forBundleAt: bundle, processIdentifier: 1)
        let file = try XCTUnwrap(FileManager.default.contentsOfDirectory(at: cache, includingPropertiesForKeys: nil).first)
        try Data("{".utf8).write(to: file)
        XCTAssertEqual(NibMenuTables(directory: cache).table(forBundleAt: bundle, processIdentifier: 1).items.values.map(\.count), [1])
        XCTAssertNotNil(try JSONDecoder().decode(NibMenuTable.self, from: Data(contentsOf: file)), "written over")
    }

    func testAnApplicationThatSealsNothingIsKeptOnlyForThatRun() throws {
        let folder = try temporaryFolder()
        let bundle = try makeBundle(in: folder, signed: false)
        let cache = folder.appendingPathComponent("Cache")
        let tables = NibMenuTables(directory: cache)
        XCTAssertNil(NibMenuTables.sealedHash(of: bundle))
        let first = tables.table(forBundleAt: bundle, processIdentifier: 10)
        XCTAssertEqual(first.items.values.map(\.count), [1])
        XCTAssertFalse(FileManager.default.fileExists(atPath: cache.path), "nothing on disk")

        try FileManager.default.removeItem(at: bundle.appendingPathComponent("Contents/Resources/Base.lproj/MainMenu.nib"))
        XCTAssertEqual(tables.table(forBundleAt: bundle, processIdentifier: 10), first, "kept while that process runs")
        XCTAssertTrue(tables.table(forBundleAt: bundle, processIdentifier: 11).items.isEmpty, "read again when it starts again")
        XCTAssertTrue(tables.table(forBundleAt: nil, processIdentifier: 11).items.isEmpty)
    }

    func testATableIsTheSameAfterItIsStored() throws {
        var table = NibMenuTable()
        table.add([5: NibMenuItem(storedKey: "C", storedMask: Int(NSEvent.ModifierFlags([.command, .option]).rawValue),
                                  isAlternate: true, identifier: "Copy with Styles")])
        XCTAssertEqual(try JSONDecoder().decode(NibMenuTable.self, from: JSONEncoder().encode(table)), table)
    }
}
