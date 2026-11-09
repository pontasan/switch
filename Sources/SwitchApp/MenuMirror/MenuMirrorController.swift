import AppKit
import ApplicationServices
import os

/// A copy of the front application's menu bar titles in the middle of the menu bar, for a
/// wide display where the real ones are far to the left. Clicking a title opens that menu,
/// read from the application at that moment, and choosing an item chooses it in the application.
///
/// Off by default. It needs the Accessibility permission Switch already uses, and without
/// it shows nothing: it never asks for the permission and never reports its absence.
@MainActor
final class MenuMirrorController {
    private static let log = Logger(subsystem: "com.tranworks.switch", category: "menu-mirror")

    private let isEnabled: () -> Bool
    private let placement: () -> MenuMirrorPlacement
    private let isTrusted: () -> Bool
    private let menuBarAppearance: () -> NSAppearance?
    private let builder = MirroredMenuBuilder()
    private let window: NSPanel
    private let titlesView: MenuMirrorTitlesView
    private var menus: [AccessibilityMenus.TopMenu] = []
    private var processIdentifier: pid_t?
    /// What the front application's nib files say about its menu items, read with its menus.
    private var nibTable = NibMenuTable.empty
    private let nibTables = NibMenuTables()
    private var reading = 0
    private var observers: [NSObjectProtocol] = []
    private var openMenu: (menu: NSMenu, index: Int)?
    private var nextTitle: Int?

    init(isEnabled: @escaping () -> Bool,
         placement: @escaping () -> MenuMirrorPlacement = { .automatic },
         isTrusted: @escaping () -> Bool = { AXIsProcessTrusted() },
         menuBarAppearance: @escaping () -> NSAppearance?,
         onFailure: @escaping (Error) -> Void) {
        self.isEnabled = isEnabled
        self.placement = placement
        self.isTrusted = isTrusted
        self.menuBarAppearance = menuBarAppearance
        builder.onFailure = onFailure
        window = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        // Above the menu bar (layer 24, measured) and below the menus that open from it.
        window.level = .statusBar
        window.isOpaque = false
        window.backgroundColor = .clear
        // Set even though it is the default: left unset, the window server passes clicks on its
        // clear pixels to what is below, so only the letters of a title opened its menu.
        window.ignoresMouseEvents = false
        window.hasShadow = false
        window.hidesOnDeactivate = false
        window.isReleasedWhenClosed = false
        window.becomesKeyOnlyIfNeeded = true
        // Not in full screen Spaces, where the real menu bar is hidden too.
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        titlesView = MenuMirrorTitlesView()
        window.contentView = NSView()
        titlesView.onClick = { [weak self] index in self?.open(index) }
    }

    /// Follows the front application, the Spaces and the displays from now on.
    func start() {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification] {
            observers.append(workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            })
        }
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        })
        refresh()
    }

    var isVisibleForTesting: Bool { window.isVisible }
    var titlesForTesting: [String] { titlesView.titles }

    /// Reads the front application again and shows its titles, or hides them.
    func refresh() {
        reading += 1
        let current = reading
        guard isEnabled(), isTrusted(),
              let front = NSWorkspace.shared.frontmostApplication,
              front.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            hide()
            return
        }
        let pid = front.processIdentifier
        let bundle = front.bundleURL
        let nibTables = nibTables
        Task.detached {
            let read = AccessibilityMenus.read(processIdentifier: pid)
            // Read once for each version of the application, and kept on disk under its cdhash.
            let nibTable = read == nil ? NibMenuTable.empty : nibTables.table(forBundleAt: bundle, processIdentifier: pid)
            await MainActor.run { [weak self] in
                guard let self, current == self.reading else { return }
                guard let read else {
                    self.hide()
                    return
                }
                self.nibTable = nibTable
                self.show(read, of: pid)
            }
        }
    }

    private func hide() {
        menus = []
        processIdentifier = nil
        nibTable = .empty
        window.orderOut(nil)
    }

    private func show(_ front: AccessibilityMenus.FrontApplication, of pid: pid_t) {
        guard let screen = Self.screen(for: front.focusedWindowFrame) else {
            hide()
            return
        }
        // The first menu is the Apple menu, which Accessibility calls "Apple" (measured with a Japanese system).
        titlesView.setTitles(front.menus.map(\.title), firstIsAppleMenu: front.menus.first?.title == AppleMenu.title)
        let notch: (minX: CGFloat, maxX: CGFloat)?
        // Judged for the display in use. Its header says these areas are empty where nothing
        // beside them is hidden, and Swift makes them optional; either way, no notch.
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea, !left.isEmpty, !right.isEmpty {
            notch = (left.maxX, right.minX)
        } else {
            notch = nil
        }
        let primaryHeight = NSScreen.screens.first?.frame.height ?? screen.frame.height
        let spot = MenuMirrorLayout.spot(for: placement(), contentWidth: titlesView.contentWidth,
                                         screen: screen.frame, visible: screen.visibleFrame, notch: notch) { frame in
            Self.coveredItem(WindowLayout.accessibilityFrame(appKitFrame: frame, primaryScreenHeight: primaryHeight), menus: front.menus)
        }
        switch spot {
        case .nowhere(let reason):
            Self.log.info("not shown: \(reason, privacy: .public)")
            hide()
            return
        case .inMenuBar(let frame):
            window.appearance = menuBarAppearance()
            place(in: frame, onGlass: false)
        case .belowMenuBar(let frame):
            // The glass sits over windows, so it takes the appearance of the system, not the menu bar.
            window.appearance = nil
            place(in: frame, onGlass: true)
        }
        menus = front.menus
        processIdentifier = pid
        window.orderFrontRegardless()
    }

    var isOnGlassForTesting: Bool { titlesView.superview !== window.contentView }

    private func place(in frame: CGRect, onGlass: Bool) {
        window.setFrame(frame, display: false)
        let bounds = NSRect(origin: .zero, size: frame.size)
        guard onGlass else {
            if window.contentView !== titlesView {
                titlesView.removeFromSuperview()
                window.contentView = titlesView
            }
            titlesView.frame = bounds
            return
        }
        let titlesFrame = bounds.insetBy(dx: MenuMirrorLayout.glassPadding, dy: 0)
        let cornerRadius = frame.height / 2
        if #available(macOS 26, *) {
            let glass = (window.contentView as? NSGlassEffectView) ?? NSGlassEffectView()
            // The more see-through of the two styles.
            glass.style = .clear
            glass.cornerRadius = cornerRadius
            let holder = glass.contentView ?? NSView()
            if titlesView.superview !== holder { holder.addSubview(titlesView) }
            glass.contentView = holder
            if window.contentView !== glass { window.contentView = glass }
            glass.frame = bounds
            holder.frame = bounds
        } else {
            // Glass came with macOS 26. Before it, the blur that menus and panels have.
            let blur = (window.contentView as? NSVisualEffectView) ?? NSVisualEffectView()
            blur.material = .menu
            blur.blendingMode = .behindWindow
            blur.state = .active
            blur.wantsLayer = true
            blur.layer?.cornerRadius = cornerRadius
            blur.layer?.masksToBounds = true
            if titlesView.superview !== blur { blur.addSubview(titlesView) }
            if window.contentView !== blur { window.contentView = blur }
            blur.frame = bounds
        }
        titlesView.frame = titlesFrame
        window.display()
    }

    /// The display the focused window is on, whose menu bar is the one in use. The first
    /// display, which has the menu bar, for an application without a window.
    private static func screen(for windowFrame: CGRect?) -> NSScreen? {
        let screens = NSScreen.screens
        guard let primary = screens.first else { return nil }
        guard let windowFrame else { return primary }
        let center = CGPoint(x: windowFrame.midX, y: primary.frame.height - windowFrame.midY)
        return WindowLayout.screenIndex(containing: center, in: screens.map(\.frame)).map { screens[$0] }
    }

    private static func coveredItem(_ strip: CGRect, menus: [AccessibilityMenus.TopMenu]) -> String? {
        if let menu = menus.first(where: { $0.frame.map { $0.width > 0 && $0.intersects(strip) } ?? false }) {
            return "the menu \(menu.title)"
        }
        // Menu bar items of every application sit at the status window level (25).
        let own = ProcessInfo.processInfo.processIdentifier
        let windows = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
        for info in windows where (info[kCGWindowLayer as String] as? Int) == Int(CGWindowLevelForKey(.statusWindow))
            && (info[kCGWindowOwnerPID as String] as? pid_t) != own {
            guard let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds), rect.intersects(strip) else { continue }
            return "a menu bar item of \(info[kCGWindowOwnerName as String] as? String ?? "another application")"
        }
        return nil
    }

    private func open(_ index: Int) {
        guard menus.indices.contains(index), let pid = processIdentifier else { return }
        let menu = menus[index]
        let current = reading
        let nibTable = nibTable
        titlesView.highlighted = index
        Task.detached {
            let items = AccessibilityMenus.items(under: menu.element, nibs: nibTable)
            await MainActor.run { [weak self] in
                guard let self, current == self.reading, pid == self.processIdentifier else { return }
                guard !items.isEmpty else {
                    // The application has rebuilt its menus since they were read.
                    self.titlesView.highlighted = nil
                    self.refresh()
                    return
                }
                self.popUp(self.builder.menu(title: menu.title, items: items), at: index)
            }
        }
    }

    /// Shows the menu below its title and waits until it closes. As in the real menu bar,
    /// moving to another title while a menu is open opens that one instead.
    private func popUp(_ menu: NSMenu, at index: Int) {
        let titleFrame = titlesView.titleFrames[index]
        openMenu = (menu, index)
        nextTitle = nil
        // Checked every frame: the pointer cannot be followed from events while the menu
        // tracks them itself.
        let follow = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.followPointer() }
        }
        RunLoop.main.add(follow, forMode: .eventTracking)
        menu.popUp(positioning: nil, at: NSPoint(x: titleFrame.minX, y: 0), in: titlesView)
        follow.invalidate()
        openMenu = nil
        titlesView.highlighted = nil
        if let next = nextTitle {
            nextTitle = nil
            open(next)
        }
    }

    private func followPointer() {
        guard let (menu, index) = openMenu, nextTitle == nil,
              let over = titleIndex(at: NSEvent.mouseLocation), over != index else { return }
        nextTitle = over
        // Closing with the animation takes about 250 ms before the next menu can open, and
        // without it about 17 ms (measured, 2026-11-09). The real menu bar switches at once.
        menu.cancelTrackingWithoutAnimation()
    }

    private func titleIndex(at screenPoint: NSPoint) -> Int? {
        guard window.isVisible, window.frame.contains(screenPoint) else { return nil }
        let point = titlesView.convert(window.convertPoint(fromScreen: screenPoint), from: nil)
        return titlesView.titleFrames.firstIndex { $0.contains(point) }
    }
}

/// The titles, drawn as the menu bar draws them: the Apple menu as the Apple logo, the
/// application menu in bold, and the open menu highlighted.
@MainActor
final class MenuMirrorTitlesView: NSView {
    private(set) var titles: [String] = []
    private(set) var titleFrames: [CGRect] = []
    private var firstIsAppleMenu = false
    var onClick: (Int) -> Void = { _ in }
    var highlighted: Int? {
        didSet { needsDisplay = true }
    }

    static let appleLogo = "\u{F8FF}"
    private static let font = NSFont.menuBarFont(ofSize: 0)
    private static let boldFont = NSFont.boldSystemFont(ofSize: font.pointSize)

    // Measured on a 2x screenshot of the real menu bar beside this one (macOS 27.2, 2026-11-09).
    /// The real Apple logo is 12.5 x 15.5 points; the logo character is that size at 20.4 points
    /// (8.0 x 9.85 at the menu bar's 13).
    static let appleLogoPointSize: CGFloat = 20.4
    /// The real logo's middle is this far above the middle of the menu bar.
    static let appleLogoLift: CGFloat = 0.75
    /// The real titles are this much higher than text centered by its line height.
    static let titleLift: CGFloat = 0.5

    var contentWidth: CGFloat {
        MenuMirrorLayout.stripWidth(widths: titleFrames.map(\.width))
    }

    func setTitles(_ titles: [String], firstIsAppleMenu: Bool) {
        self.titles = titles
        self.firstIsAppleMenu = firstIsAppleMenu
        let widths = MenuMirrorLayout.titleWidths(textWidths: titles.indices.map { text(at: $0).size().width },
                                                  firstIsAppleMenu: firstIsAppleMenu)
        titleFrames = MenuMirrorLayout.titleFrames(widths: widths, height: bounds.height)
        needsDisplay = true
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        titleFrames = titleFrames.map { CGRect(x: $0.minX, y: 0, width: $0.width, height: newSize.height) }
    }

    private func isAppleMenu(_ index: Int) -> Bool { index == 0 && firstIsAppleMenu }

    private func text(at index: Int) -> NSAttributedString {
        if isAppleMenu(index) {
            return NSAttributedString(string: Self.appleLogo,
                                      attributes: [.font: NSFont.menuBarFont(ofSize: Self.appleLogoPointSize),
                                                   .foregroundColor: NSColor.labelColor])
        }
        let font = index == 1 && firstIsAppleMenu ? Self.boldFont : Self.font
        return NSAttributedString(string: titles[index], attributes: [.font: font, .foregroundColor: NSColor.labelColor])
    }

    /// Where to draw a title so that it sits where the real one does. The logo is placed by
    /// the shape it draws, as its line is much taller than the logo itself.
    func textOrigin(at index: Int, in frame: CGRect) -> NSPoint {
        let text = text(at: index)
        if isAppleMenu(index) {
            let font = NSFont.menuBarFont(ofSize: Self.appleLogoPointSize)
            let ink = CTLineGetImageBounds(CTLineCreateWithAttributedString(text), nil)
            let baseline = frame.midY + Self.appleLogoLift - ink.midY
            return NSPoint(x: frame.midX - ink.midX, y: baseline + font.descender)
        }
        let size = text.size()
        return NSPoint(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2 + Self.titleLift)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        for (index, frame) in titleFrames.enumerated() {
            if index == highlighted {
                NSColor.labelColor.withAlphaComponent(0.15).setFill()
                NSBezierPath(roundedRect: frame.insetBy(dx: 1, dy: 3), xRadius: 6, yRadius: 6).fill()
            }
            text(at: index).draw(at: textOrigin(at: index, in: frame))
        }
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard let index = titleFrames.firstIndex(where: { $0.contains(point) }) else { return }
        onClick(index)
    }
}
