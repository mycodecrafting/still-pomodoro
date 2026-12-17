import AppKit
import Combine
import SwiftUI
import UserNotifications

@main
struct StillApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    // Not observed here on purpose: the label and menu observe the model themselves, and observing it from
    // the scene made MenuBarExtra's write-back through `isInserted` re-evaluate the scene in a tight loop.
    let model = AppModel.shared
    @AppStorage("menuBar") private var menuBar = true
    var body: some Scene {
        MenuBarExtra(isInserted: $menuBar) {
            TimerMenu(model: model)
        } label: {
            StatusLabel(model: model)
        }
        .menuBarExtraStyle(.menu)
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()
    @Published var timer = TimerState()
    @Published var sound = UserDefaults.standard.object(forKey: "sound") as? Bool ?? true {
        didSet { UserDefaults.standard.set(sound, forKey: "sound") }
    }
    @Published var notify = UserDefaults.standard.object(forKey: "notify") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notify, forKey: "notify") }
    }
    /// A session ended and the next one is waiting for play. The slab stays out and the menu bar names the
    /// phase until the user starts it or hovers.
    var awaiting = false { willSet { if newValue != awaiting { objectWillChange.send() } } }
    @Published var edge = UserDefaults.standard.string(forKey: "edge") ?? "Right" {
        didSet {
            UserDefaults.standard.set(edge, forKey: "edge")
            lastInteraction = Date()
            reposition?()
        }
    }
    @Published var screenID = UserDefaults.standard.string(forKey: "screen") ?? "" {
        didSet {
            UserDefaults.standard.set(screenID, forKey: "screen")
            lastInteraction = Date()
            reposition?()
        }
    }
    @Published var screens: [NSScreen] = NSScreen.screens
    @Published var offset = min(0.9, max(0.1, UserDefaults.standard.object(forKey: "offset") as? Double ?? 0.75)) {
        didSet {
            UserDefaults.standard.set(offset, forKey: "offset")
            lastInteraction = Date()
            reposition?()
        }
    }
    /// Mouse over the widget, and the last moment anything asked for attention. Both keep it unfolded.
    var hovering = false { didSet { lastInteraction = Date() } }
    var lastInteraction = Date()
    /// Slid into the edge after a few idle seconds, leaving a slim lit tab.
    var folded = false { willSet { if newValue != folded { objectWillChange.send() } } }
    var showSettings: (() -> Void)?
    var reposition: (() -> Void)?
    var onTick: (() -> Void)?
    private var ticker: AnyCancellable?
    init() {
        let defaults = UserDefaults.standard
        timer.focusMinutes = max(1, min(120, defaults.object(forKey: "focus") as? Int ?? 25))
        timer.breakMinutes = max(1, min(60, defaults.object(forKey: "break") as? Int ?? 5))
        timer.longBreakMinutes = max(1, min(60, defaults.object(forKey: "longBreak") as? Int ?? 15))
        timer.cycles = max(2, min(8, defaults.object(forKey: "cycles") as? Int ?? 4))
        timer.autoStartBreaks = defaults.bool(forKey: "autoBreaks")
        timer.autoStartFocus = defaults.bool(forKey: "autoFocus")
        timer.reset()
        ticker = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self else { return }
            // Publish only when something visible changed: never while idle, once a second while running.
            var next = self.timer
            let finished = next.tick()
            if next.display != self.timer.display || next.phase != self.timer.phase
                || next.isRunning != self.timer.isRunning
            {
                self.timer = next
            }
            if finished {
                if self.sound { NSSound(named: "Glass")?.play() }
                self.awaiting = !next.isRunning
                if self.notify { self.postNotification(for: next) }
                // Let the new phase settle (colour, ring, lip) before the slab slides out to show it,
                // so the unfold is a single clean motion instead of five animations at once.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.lastInteraction = Date() }
            }
            self.onTick?()
        }
    }
    func toggle() {
        timer.toggle()
        lastInteraction = Date()
        awaiting = false
    }
    private func postNotification(for timer: TimerState) {
        let content = UNMutableNotificationContent()
        let minutes = Int(timer.duration / 60)
        if timer.phase == .focus {
            content.title = "Break over"
            content.body =
                timer.isRunning
                ? "Focus for \(minutes) minutes has begun." : "Ready for the next \(minutes) minutes of focus?"
        } else {
            content.title = "Focus complete"
            content.body =
                timer.isRunning
                ? "Breathe. Your \(minutes) minute break has begun." : "Step away and breathe for \(minutes) minutes."
        }
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "still.phase", content: content, trigger: nil))
    }
    func saveDurations() {
        saveRhythm()
        timer.reset()
    }
    func saveRhythm() {
        let defaults = UserDefaults.standard
        defaults.set(timer.focusMinutes, forKey: "focus")
        defaults.set(timer.breakMinutes, forKey: "break")
        defaults.set(timer.longBreakMinutes, forKey: "longBreak")
        defaults.set(timer.cycles, forKey: "cycles")
        defaults.set(timer.autoStartBreaks, forKey: "autoBreaks")
        defaults.set(timer.autoStartFocus, forKey: "autoFocus")
    }
    static func id(_ screen: NSScreen) -> String {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.stringValue ?? ""
    }
}

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    let model = AppModel.shared
    var panel: FloatingPanel!
    var settingsWindow: NSWindow?
    static let idleDelay: TimeInterval = 5
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        panel = FloatingPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false  // The system shadow adds a light hairline along the bezel side.
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: WidgetView(model: model))
        model.reposition = { [weak self] in self?.position() }
        model.showSettings = { [weak self] in self?.openSettings() }
        model.onTick = { [weak self] in self?.tick() }
        UNUserNotificationCenter.current().delegate = self
        if model.notify { UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in } }
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification,
            object: nil)
        position()
        panel.orderFrontRegardless()
    }
    @objc func screensChanged() {
        model.screens = NSScreen.screens
        position()
    }
    func tick() {
        // The panel never moves; the slab slides inside it (see WidgetView) so only one animation system runs.
        if model.hovering || model.timer.isRunning { model.awaiting = false }
        model.folded =
            !model.hovering && !model.awaiting && Date().timeIntervalSince(model.lastInteraction) > Self.idleDelay
    }
    /// Accessory apps count as active, so banners would otherwise be suppressed.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner])
    }
    func position() {
        guard
            let screen = NSScreen.screens.first(where: { AppModel.id($0) == model.screenID }) ?? NSScreen.screens.first
        else { return }
        let frame = Attachment.frame(
            edge: model.edge, screen: screen.frame, offset: model.offset,
            topLeft: screen.auxiliaryTopLeftArea, topRight: screen.auxiliaryTopRightArea)
        panel.setFrame(frame, display: true)
    }
    func openSettings() {
        if settingsWindow == nil {
            let hosting = NSHostingView(rootView: SettingsView(model: model))
            let fitting = hosting.fittingSize
            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: fitting),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered,
                defer: false)
            window.contentMinSize = NSSize(width: fitting.width, height: 420)
            window.contentMaxSize = NSSize(width: fitting.width, height: fitting.height)
            window.title = "Still"
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.appearance = NSAppearance(named: .darkAqua)
            window.isReleasedWhenClosed = false
            window.setFrameAutosaveName("StillSettings")
            window.contentView = hosting
            if !window.setFrameUsingName("StillSettings") { window.center() }
            // Never taller than the display; the form scrolls when the content does not fit.
            let available = (window.screen ?? NSScreen.main)?.visibleFrame.height ?? fitting.height
            window.setContentSize(NSSize(width: fitting.width, height: min(fitting.height, available - 24)))
            window.setFrame(window.constrainFrameRect(window.frame, to: window.screen), display: false)
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}

// Physical screen coordinates keep the attachment flush, including beside the Dock/menu bar.
enum Attachment {
    static func isVertical(_ edge: String) -> Bool { edge == "Left" || edge == "Right" }
    static func size(_ edge: String) -> NSSize {
        isVertical(edge) ? NSSize(width: 64, height: 224) : NSSize(width: 248, height: 52)
    }
    /// How much of the slab stays out when folded into its edge.
    static let peek: CGFloat = 10
    static func frame(edge: String, screen: NSRect, offset: Double, topLeft: NSRect? = nil, topRight: NSRect? = nil)
        -> NSRect
    {
        let size = size(edge)
        let fraction = min(0.9, max(0.1, offset))
        var x = screen.minX + (screen.width - size.width) * fraction
        var y = screen.minY + (screen.height - size.height) * (1 - fraction)
        switch edge {
        case "Left": x = screen.minX
        case "Right": x = screen.maxX - size.width
        case "Top":
            y = screen.maxY - size.height
            // Keep the entire control out of the camera housing on notched displays.
            let safeAreas = [topLeft, topRight].compactMap { $0 }.filter { $0.width >= size.width }
            if let nearest = safeAreas.min(by: {
                abs(min(max(x, $0.minX), $0.maxX - size.width) - x)
                    < abs(min(max(x, $1.minX), $1.maxX - size.width) - x)
            }) {
                x = min(max(x, nearest.minX), nearest.maxX - size.width)
            }
        default: y = screen.minY
        }
        return NSRect(origin: NSPoint(x: x, y: y), size: size)
    }
}
