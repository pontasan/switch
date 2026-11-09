import AppKit
import Security

/// A menu item as an application's nib file stores it.
struct NibMenuItem: Equatable, Codable {
    /// Lower case, with Shift in `modifiers`, as MenuShortcut has it.
    let keyEquivalent: String
    let modifiers: NSEvent.ModifierFlags
    let isAlternate: Bool
    /// The identifier given to the item in the nib (NSMenuItemIdentifier), which Accessibility
    /// reports in place of "_NS:<n>".
    var identifier: String?

    /// From the stored key and modifier mask. An upper-case key means Shift, as in NSMenuItem.
    init(storedKey: String, storedMask: Int, isAlternate: Bool, identifier: String? = nil) {
        var modifiers = NSEvent.ModifierFlags(rawValue: UInt(max(0, storedMask)))
            .intersection([.command, .option, .control, .shift])
        if storedKey != storedKey.lowercased() { modifiers.insert(.shift) }
        self.keyEquivalent = storedKey.lowercased()
        self.modifiers = modifiers
        self.isAlternate = isAlternate
        self.identifier = identifier
    }

    private enum CodingKeys: String, CodingKey { case key, modifiers, alternate, identifier }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        keyEquivalent = try values.decode(String.self, forKey: .key)
        modifiers = NSEvent.ModifierFlags(rawValue: try values.decode(UInt.self, forKey: .modifiers))
        isAlternate = try values.decode(Bool.self, forKey: .alternate)
        identifier = try values.decodeIfPresent(String.self, forKey: .identifier)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(keyEquivalent, forKey: .key)
        try values.encode(modifiers.rawValue, forKey: .modifiers)
        try values.encode(isAlternate, forKey: .alternate)
        try values.encodeIfPresent(identifier, forKey: .identifier)
    }
}

/// Which items of another application's menus are alternates, read from the nib files in its
/// bundle. Accessibility names an item loaded from a nib by the identifier the nib gives it, or
/// else "_NS:<n>", where n is the item's object number in that nib (measured: Terminal's _NS:863
/// is object 863 of its MainMenu.nib, an alternate; iTerm2's "Copy with Styles" is the
/// NSMenuItemIdentifier of an alternate in its MainMenu.nib). Object numbers repeat between nibs,
/// so an item counts only where its key and modifiers are the ones Accessibility reports, and
/// only when every such item is an alternate. Nothing depends on where an item is in its menu.
struct NibMenuTable: Equatable, Codable {
    /// Every menu item of every nib, by object number.
    var items: [Int: [NibMenuItem]] = [:]
    /// The items that have an identifier, by it.
    var identified: [String: [NibMenuItem]] = [:]

    static let empty = NibMenuTable()

    func isAlternate(identifier: String?, keyEquivalent: String, modifiers: NSEvent.ModifierFlags) -> Bool {
        guard let identifier else { return false }
        let stored: [NibMenuItem]
        if identifier.hasPrefix("_NS:"), let number = Int(identifier.dropFirst(4)) {
            stored = items[number] ?? []
        } else {
            stored = identified[identifier] ?? []
        }
        let same = stored.filter { $0.keyEquivalent == keyEquivalent && $0.modifiers == modifiers }
        return !same.isEmpty && same.allSatisfy(\.isAlternate)
    }

    /// Only the numbers and identifiers that have an alternate: for the others, isAlternate is
    /// false whether they are kept or not.
    func alternatesOnly() -> NibMenuTable {
        NibMenuTable(items: items.filter { $0.value.contains(where: \.isAlternate) },
                     identified: identified.filter { $0.value.contains(where: \.isAlternate) })
    }

    mutating func add(_ nib: [Int: NibMenuItem]) {
        for (number, item) in nib {
            items[number, default: []].append(item)
            if let identifier = item.identifier { identified[identifier, default: []].append(item) }
        }
    }
}

/// Reads the nib files of application bundles and keeps what it read, in memory while Switch runs
/// and on disk for the next time it starts.
///
/// What it read is kept under the application's cdhash: the hash of its code signature, which
/// covers its Info.plist, its executable and its CodeResources, the list of the hashes of every
/// file it seals, nibs among them. Updating or installing the application again changes it
/// (measured: changing a nib of a copy of Stickies and signing it again changed the cdhash).
/// Reading it took 2 to 14 ms (Xcode, Keynote, Finder, Excel, iTerm2; macOS 27.2).
/// An application whose signature seals no files (Eclipse, or one not signed) has no such hash;
/// what is read for it is kept only for that run of the application, not on disk.
final class NibMenuTables: @unchecked Sendable {
    /// Where the tables are kept on disk. A table that cannot be read there is read from the
    /// application again and written over.
    let directory: URL?
    private let lock = NSLock()
    private var tables: [String: NibMenuTable] = [:]

    init(directory: URL? = NibMenuTables.defaultDirectory) {
        self.directory = directory
    }

    /// In Caches, named by the form of what is kept, so another form starts again.
    static var defaultDirectory: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("com.tranworks.switch/NibMenuTables-1", isDirectory: true)
    }

    func table(forBundleAt bundle: URL?, processIdentifier: pid_t) -> NibMenuTable {
        guard let bundle else { return .empty }
        let hash = Self.sealedHash(of: bundle)
        let key = hash.map { "\(Self.name(of: bundle))-\($0)" } ?? "pid-\(processIdentifier)-\(bundle.path)"
        lock.lock()
        if let table = tables[key] {
            lock.unlock()
            return table
        }
        lock.unlock()
        let file = hash == nil ? nil : directory?.appendingPathComponent(key + ".json")
        let table = file.flatMap(Self.load) ?? {
            let table = Self.read(bundle)
            if let file { save(table, to: file, replacingOthersOf: bundle) }
            return table
        }()
        lock.lock()
        tables[key] = table
        lock.unlock()
        return table
    }

    /// The cdhash, when the signature seals the files of the bundle.
    static func sealedHash(of bundle: URL) -> String? {
        let sealed = bundle.appendingPathComponent("Contents/_CodeSignature/CodeResources")
        guard FileManager.default.fileExists(atPath: sealed.path) else { return nil }
        var code: SecStaticCode?
        var information: CFDictionary?
        guard SecStaticCodeCreateWithPath(bundle as CFURL, [], &code) == errSecSuccess, let code,
              SecCodeCopySigningInformation(code, [], &information) == errSecSuccess,
              let unique = (information as? [String: Any])?[kSecCodeInfoUnique as String] as? Data,
              !unique.isEmpty else { return nil }
        return unique.map { String(format: "%02x", $0) }.joined()
    }

    /// Every nib of the bundle, keeping only what can make an item an alternate.
    static func read(_ bundle: URL) -> NibMenuTable {
        var table = NibMenuTable()
        for file in nibFiles(in: bundle) {
            guard let data = try? Data(contentsOf: file, options: .mappedIfSafe),
                  let items = NibFile.menuItems(in: data) else { continue }
            table.add(items)
        }
        return table.alternatesOnly()
    }

    /// The part of a file name that stands for the bundle, the same for each version of it.
    private static func name(of bundle: URL) -> String {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in bundle.standardizedFileURL.path.utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x100000001b3
        }
        return String(format: "%016llx", hash)
    }

    private static func load(_ file: URL) -> NibMenuTable? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(NibMenuTable.self, from: data)
    }

    /// Written in full or not at all; the tables of earlier versions of the bundle are removed.
    private func save(_ table: NibMenuTable, to file: URL, replacingOthersOf bundle: URL) {
        guard let directory, let data = try? JSONEncoder().encode(table) else { return }
        let manager = FileManager.default
        try? manager.createDirectory(at: directory, withIntermediateDirectories: true)
        guard (try? data.write(to: file, options: .atomic)) != nil else { return }
        let prefix = Self.name(of: bundle) + "-"
        for other in (try? manager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        where other.lastPathComponent.hasPrefix(prefix) && other.lastPathComponent != file.lastPathComponent {
            try? manager.removeItem(at: other)
        }
    }

    /// The compiled nibs of the bundle, including those of the frameworks and plug-ins inside it:
    /// on their own, inside a nib folder (keyedobjects.nib, not the copies for older systems), or
    /// inside a compiled storyboard. Translated copies have the same objects as the base one, so
    /// only Base and English are read.
    static func nibFiles(in bundle: URL) -> [URL] {
        let contents = bundle.appendingPathComponent("Contents", isDirectory: true)
        guard let walker = FileManager.default.enumerator(at: contents, includingPropertiesForKeys: [.isRegularFileKey]) else {
            return []
        }
        var files: [URL] = []
        for case let file as URL in walker {
            let path = file.path
            guard path.hasSuffix(".nib"),
                  (try? file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
            let folder = file.deletingLastPathComponent().lastPathComponent
            if folder.hasSuffix(".nib") && file.lastPathComponent != "keyedobjects.nib" { continue }
            let languages = path.split(separator: "/").filter { $0.hasSuffix(".lproj") }
            if languages.contains(where: { !["Base.lproj", "en.lproj", "English.lproj"].contains($0) }) { continue }
            files.append(file)
        }
        return files.sorted { $0.path < $1.path }
    }
}

/// The two forms a compiled nib takes: NIBArchive, and a keyed archive in a binary property list.
enum NibFile {
    static func menuItems(in data: Data) -> [Int: NibMenuItem]? {
        if data.starts(with: Array("NIBArchive".utf8)) { return NIBArchive.menuItems(in: data) }
        if data.starts(with: Array("bplist00".utf8)) { return KeyedArchive.menuItems(in: data) }
        return nil
    }
}

/// Bounds-checked reading of little- and big-endian numbers.
private struct ByteReader {
    let bytes: [UInt8]

    func byte(_ at: Int) -> UInt8? { at >= 0 && at < bytes.count ? bytes[at] : nil }

    func little(_ at: Int, _ count: Int) -> UInt64? {
        guard at >= 0, count > 0, at + count <= bytes.count else { return nil }
        var value: UInt64 = 0
        for index in (0..<count).reversed() { value = value << 8 | UInt64(bytes[at + index]) }
        return value
    }

    func big(_ at: Int, _ count: Int) -> UInt64? {
        guard at >= 0, count > 0, count <= 8, at + count <= bytes.count else { return nil }
        var value: UInt64 = 0
        for index in 0..<count { value = value << 8 | UInt64(bytes[at + index]) }
        return value
    }

    func slice(_ at: Int, _ count: Int) -> ArraySlice<UInt8>? {
        guard at >= 0, count >= 0, at + count <= bytes.count else { return nil }
        return bytes[at..<(at + count)]
    }
}

/// NIBArchive, which Apple does not document. Read as it is commonly described: a header of ten
/// 32-bit numbers, then tables of objects, keys, values and classes. Numbers in the tables are
/// 7 bits a byte, the last byte marked by its top bit. Checked against the nibs of Finder,
/// Stickies and Activity Monitor (macOS 27.2).
private enum NIBArchive {
    private enum Value {
        case integer(Int)
        case bool(Bool)
        case bytes(ArraySlice<UInt8>)
        case object(Int)
        case other
    }

    static func menuItems(in data: Data) -> [Int: NibMenuItem]? {
        let reader = ByteReader(bytes: [UInt8](data))
        var header: [Int] = []
        for index in 0..<10 {
            guard let value = reader.little(10 + index * 4, 4) else { return nil }
            header.append(Int(value))
        }
        let (objectCount, objectsAt, keyCount, keysAt, valueCount, valuesAt, classCount, classesAt) =
            (header[2], header[3], header[4], header[5], header[6], header[7], header[8], header[9])

        func varint(_ at: inout Int) -> Int? {
            var value = 0
            var shift = 0
            while shift < 63 {
                guard let byte = reader.byte(at) else { return nil }
                at += 1
                value |= Int(byte & 0x7f) << shift
                shift += 7
                if byte & 0x80 != 0 { return value }
            }
            return nil
        }

        var keys: [String] = []
        var at = keysAt
        for _ in 0..<keyCount {
            guard let length = varint(&at), let name = reader.slice(at, length) else { return nil }
            keys.append(String(decoding: name, as: UTF8.self))
            at += length
        }

        var values: [(key: Int, value: Value)] = []
        at = valuesAt
        for _ in 0..<valueCount {
            guard let key = varint(&at), let type = reader.byte(at) else { return nil }
            at += 1
            let value: Value
            switch type {
            case 0: guard let v = reader.little(at, 1) else { return nil }; value = .integer(Int(Int8(truncatingIfNeeded: v))); at += 1
            case 1: guard let v = reader.little(at, 2) else { return nil }; value = .integer(Int(Int16(truncatingIfNeeded: v))); at += 2
            case 2: guard let v = reader.little(at, 4) else { return nil }; value = .integer(Int(Int32(truncatingIfNeeded: v))); at += 4
            case 3: guard let v = reader.little(at, 8) else { return nil }; value = .integer(Int(Int64(bitPattern: v))); at += 8
            case 4: value = .bool(false)
            case 5: value = .bool(true)
            case 6: at += 4; value = .other
            case 7: at += 8; value = .other
            case 8:
                guard let length = varint(&at), let bytes = reader.slice(at, length) else { return nil }
                value = .bytes(bytes); at += length
            case 9: value = .other
            case 10: guard let v = reader.little(at, 4) else { return nil }; value = .object(Int(v)); at += 4
            default: return nil
            }
            values.append((key, value))
        }

        var classes: [String] = []
        at = classesAt
        for _ in 0..<classCount {
            guard let length = varint(&at), let extra = varint(&at) else { return nil }
            at += extra * 4
            guard let name = reader.slice(at, length) else { return nil }
            classes.append(String(decoding: name.prefix { $0 != 0 }, as: UTF8.self))
            at += length
        }

        var objects: [(classIndex: Int, first: Int, count: Int)] = []
        at = objectsAt
        for _ in 0..<objectCount {
            guard let classIndex = varint(&at), let first = varint(&at), let count = varint(&at) else { return nil }
            objects.append((classIndex, first, count))
        }

        func fields(_ object: Int) -> [String: Value] {
            guard objects.indices.contains(object) else { return [:] }
            let entry = objects[object]
            guard entry.first >= 0, entry.count >= 0, entry.first + entry.count <= values.count else { return [:] }
            var result: [String: Value] = [:]
            for (key, value) in values[entry.first..<(entry.first + entry.count)] where keys.indices.contains(key) {
                result[keys[key]] = value
            }
            return result
        }

        func string(_ value: Value?) -> String {
            switch value {
            case .bytes(let bytes): return String(decoding: bytes, as: UTF8.self)
            case .object(let object):
                if case .bytes(let bytes) = fields(object)["NS.bytes"] { return String(decoding: bytes, as: UTF8.self) }
                return ""
            default: return ""
            }
        }

        var items: [Int: NibMenuItem] = [:]
        for (number, object) in objects.enumerated() where classes.indices.contains(object.classIndex)
            && classes[object.classIndex] == "NSMenuItem" {
            let item = fields(number)
            var mask = 0
            if case .integer(let value) = item["NSKeyEquivModMask"] { mask = value }
            var isAlternate = false
            if case .bool(let value) = item["NSIsAlternate"] { isAlternate = value }
            let identifier = string(item["NSMenuItemIdentifier"])
            items[number] = NibMenuItem(storedKey: string(item["NSKeyEquiv"]), storedMask: mask, isAlternate: isAlternate,
                                        identifier: identifier.isEmpty ? nil : identifier)
        }
        return items
    }
}

/// A keyed archive in a binary property list (the format CoreFoundation documents in
/// CFBinaryPList.c). Object numbers are the places in "$objects", which is what "_NS:<n>" names.
private enum KeyedArchive {
    private indirect enum Value {
        case integer(Int)
        case bool(Bool)
        case string(String)
        case uid(Int)
        case array([Int])
        case dictionary([(key: Int, value: Int)])
        case other
    }

    static func menuItems(in data: Data) -> [Int: NibMenuItem]? {
        let reader = ByteReader(bytes: [UInt8](data))
        let count = reader.bytes.count
        guard count >= 40, let offsetSize = reader.byte(count - 26).map(Int.init),
              let referenceSize = reader.byte(count - 25).map(Int.init),
              let objectCount = reader.big(count - 24, 8).map(Int.init),
              let topObject = reader.big(count - 16, 8).map(Int.init),
              let tableAt = reader.big(count - 8, 8).map(Int.init),
              objectCount > 0, objectCount < count else { return nil }

        func offset(_ object: Int) -> Int? {
            guard object >= 0, object < objectCount else { return nil }
            return reader.big(tableAt + object * offsetSize, offsetSize).map(Int.init)
        }

        func length(_ marker: UInt8, _ at: inout Int) -> Int? {
            let low = Int(marker & 0x0f)
            guard low == 0x0f else { return low }
            guard let intMarker = reader.byte(at), intMarker >> 4 == 0x1 else { return nil }
            let size = 1 << Int(intMarker & 0x0f)
            guard let value = reader.big(at + 1, size) else { return nil }
            at += 1 + size
            return Int(value)
        }

        func value(_ object: Int) -> Value {
            guard var at = offset(object), let marker = reader.byte(at) else { return .other }
            at += 1
            switch marker >> 4 {
            case 0x0:
                return marker == 0x09 ? .bool(true) : marker == 0x08 ? .bool(false) : .other
            case 0x1:
                let size = 1 << Int(marker & 0x0f)
                guard let raw = reader.big(at, size) else { return .other }
                return .integer(size == 8 ? Int(Int64(bitPattern: raw)) : Int(raw))
            case 0x5:
                guard let length = length(marker, &at), let bytes = reader.slice(at, length) else { return .other }
                return .string(String(decoding: bytes, as: UTF8.self))
            case 0x6:
                guard let length = length(marker, &at), let bytes = reader.slice(at, length * 2) else { return .other }
                var units: [UInt16] = []
                var index = bytes.startIndex
                while index < bytes.endIndex {
                    units.append(UInt16(bytes[index]) << 8 | UInt16(bytes[index + 1]))
                    index += 2
                }
                return .string(String(decoding: units, as: UTF16.self))
            case 0x8:
                guard let raw = reader.big(at, Int(marker & 0x0f) + 1) else { return .other }
                return .uid(Int(raw))
            case 0xA:
                guard let length = length(marker, &at) else { return .other }
                var references: [Int] = []
                for index in 0..<length {
                    guard let reference = reader.big(at + index * referenceSize, referenceSize) else { return .other }
                    references.append(Int(reference))
                }
                return .array(references)
            case 0xD:
                guard let length = length(marker, &at) else { return .other }
                var pairs: [(key: Int, value: Int)] = []
                for index in 0..<length {
                    guard let key = reader.big(at + index * referenceSize, referenceSize),
                          let entry = reader.big(at + (length + index) * referenceSize, referenceSize) else { return .other }
                    pairs.append((Int(key), Int(entry)))
                }
                return .dictionary(pairs)
            default:
                return .other
            }
        }

        func dictionary(_ object: Int) -> [String: Int] {
            guard case .dictionary(let pairs) = value(object) else { return [:] }
            var result: [String: Int] = [:]
            for pair in pairs {
                if case .string(let key) = value(pair.key) { result[key] = pair.value }
            }
            return result
        }

        guard let objectsReference = dictionary(topObject)["$objects"],
              case .array(let archived) = value(objectsReference) else { return nil }

        /// The archived object a value names: by UID within "$objects".
        func archivedObject(_ reference: Int?) -> Int? {
            guard let reference else { return nil }
            if case .uid(let index) = value(reference), archived.indices.contains(index) { return archived[index] }
            return reference
        }

        func string(_ reference: Int?) -> String {
            guard let object = archivedObject(reference) else { return "" }
            switch value(object) {
            case .string(let string): return string
            case .dictionary: return string(dictionary(object)["NS.string"])
            default: return ""
            }
        }

        var classNames: [Int: String] = [:]
        var items: [Int: NibMenuItem] = [:]
        for (number, object) in archived.enumerated() {
            let fields = dictionary(object)
            guard let classReference = fields["$class"], case .uid(let classIndex) = value(classReference) else { continue }
            if classNames[classIndex] == nil, archived.indices.contains(classIndex),
               let nameReference = dictionary(archived[classIndex])["$classname"], case .string(let name) = value(nameReference) {
                classNames[classIndex] = name
            }
            guard classNames[classIndex] == "NSMenuItem" else { continue }
            var mask = 0
            if let reference = fields["NSKeyEquivModMask"], case .integer(let value) = value(reference) { mask = value }
            var isAlternate = false
            if let reference = fields["NSIsAlternate"], case .bool(let value) = value(reference) { isAlternate = value }
            let identifier = string(fields["NSMenuItemIdentifier"])
            items[number] = NibMenuItem(storedKey: string(fields["NSKeyEquiv"]), storedMask: mask, isAlternate: isAlternate,
                                        identifier: identifier.isEmpty ? nil : identifier)
        }
        return items
    }
}
