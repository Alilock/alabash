import SwiftUI
import AVFoundation
import LocalAuthentication
import ServiceManagement
import OSLog

final class ShieldWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    weak var guardApp: GuardApp?

    override func sendEvent(_ event: NSEvent) {
        if let guardApp, guardApp.waitingForInput {
            let cause: String
            switch event.type {
            case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
                guard guardApp.movedPointer(dx: event.deltaX, dy: event.deltaY) else { return }
                cause = tr("Pointer movement", "Siçan hərəkəti")
            case .keyDown:
                cause = tr("Keyboard", "Klaviatura")
            case .leftMouseDown, .rightMouseDown, .otherMouseDown:
                cause = tr("Click", "Klik")
            case .scrollWheel:
                guard event.momentumPhase.isEmpty,
                      event.scrollingDeltaX != 0 || event.scrollingDeltaY != 0 else { return }
                cause = tr("Scroll", "Sürüşdürmə")
            case .magnify, .rotate, .swipe, .smartMagnify:
                cause = tr("Trackpad gesture", "Trekpad jesti")
            default: super.sendEvent(event); return
            }
            let enter = event.type == .keyDown && (event.keyCode == 36 || event.keyCode == 76)
            guardApp.firstContact(cause, enter: enter)
            return
        }
        switch event.type {
        case .keyDown:
            if event.keyCode == 36 || event.keyCode == 76 {
                if !event.isARepeat { guardApp?.authenticate() }
            } else { guardApp?.warn() }
            return
        case .leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel, .mouseMoved:
            guardApp?.warn()
        default: break
        }
        super.sendEvent(event)
    }
}

@MainActor
final class GuardApp: NSObject, NSApplicationDelegate, ObservableObject {
    @AppStorage("automatic") var automatic = false { didSet { prepareCamera() } }
    @AppStorage("camera") var useCamera = false
    @AppStorage("delay") var delay = 10
    @AppStorage("onContact") var onContact = true
    @AppStorage("autoOpen") var autoOpen = false
    @AppStorage("sound") var sound = false
    @AppStorage("awake") var awake = false
    @AppStorage("greeting") var greeting = Greeting.lunch
    @AppStorage("customGreeting") var customGreeting = ""
    @AppStorage("welcomed") var welcomed = false
    @AppStorage("hotkey") var hotkey = false
    @AppStorage("checkUpdates") var checkUpdates = false
    @AppStorage("lastCheck") private var lastCheck = 0.0
    @AppStorage("newVersion") private var newVersion = ""
    @Published private(set) var checking = false
    @Published private(set) var updateNote: String?
    @Published private(set) var pausedUntil: Date? { didSet { resetChecks() } }
    private var shortcut: Shortcut?

    var update: String? { try? Release(tag_name: newVersion).newerVersion(than: Release.current) }
    var guardMode: GuardMode {
        get { !automatic ? .manual : onContact ? .contact : .immediate }
        set {
            pausedUntil = nil
            if newValue != .manual { onContact = newValue == .contact }
            automatic = newValue != .manual
        }
    }

    func pause(minutes: Int) {
        pausedUntil = minutes > 0 ? Date().addingTimeInterval(Double(minutes * 60)) : nil
    }

    func setShortcut(_ on: Bool) {
        shortcut = on ? Shortcut { [weak self] in self?.cover() } : nil
        hotkey = shortcut != nil
        error = on && !hotkey ? tr("Shortcut unavailable.", "Qısayol əlçatan deyil.") : nil
    }

    func checkRelease(manual: Bool = false) {
        guard !checking, manual || (checkUpdates && Date().timeIntervalSince1970 - lastCheck >= 86400) else { return }
        checking = true
        lastCheck = Date().timeIntervalSince1970
        updateNote = nil
        Task {
            defer { checking = false }
            do {
                newVersion = try await Release.latest() ?? ""
                if newVersion.isEmpty { updateNote = tr("Up to date", "Son versiyadır") }
            } catch {
                updateNote = tr("Could not check GitHub. Try again later.", "GitHub-a qoşulmaq olmadı. Sonra yenidən sına.")
            }
        }
    }

    @Published var login = SMAppService.mainApp.status == .enabled
    @Published var authenticating = false
    @Published var message: String?
    @Published var cameraNote: String?
    @Published var error: String?

    private lazy var status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private var previewWindow: NSWindow?
    private var shields: [ShieldWindow] = []
    private(set) var waitingForInput = false
    private var pointerTravel = CGPoint.zero
    @Published private(set) var trigger: String?
    @Published private(set) var mode: DogMode = .welcome { didSet { updatePaw() } }

    private func updatePaw() {
        let paw = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "Alabaş")
        let active = (automatic && pausedUntil == nil) || !shields.isEmpty
        let image = active ? paw?.withSymbolConfiguration(.init(paletteColors:[mode.color])) : paw
        if active { image?.isTemplate = false }
        status.button?.image = image
        status.button?.toolTip = active ? "Alabaş · " + (mode == .welcome ? tr("Ready", "Hazır") : mode.title) : "Alabaş"
    }
    private var previousApp: NSRunningApplication?
    private var sleepActivity: NSObjectProtocol?
    private var sleepTimer: Timer?
    private var alarm: Timer?
    private var lastSound = Date.distantPast
    private let camera = Camera()
    @Published private(set) var owner: FaceProfile?
    @Published private(set) var configuring = false
    private var quietUntil = Date.distantPast
    private var checkID: UUID?
    private var idleGuard = IdleGuard()
    private var resetAt = ProcessInfo.processInfo.systemUptime
    private var bark: AVAudioPlayer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            owner = try ProfileStore.load()
            if owner == nil { useCamera = false }
        } catch { cameraNote = tr("Could not read your profile from Keychain. Timer protection still works.", "Keychain-dən üz profilini oxumaq olmadı. Taymer işləyəcək.") }
        let button = status.button!
        updatePaw()
        button.target = self
        button.action = #selector(showMenu)
        popover.behavior = .transient
        let host = NSHostingController(rootView: ControlView(guardApp: self))
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        Timer.scheduledTimer(timeInterval: 0.5, target: self, selector: #selector(tick),
                             userInfo: nil, repeats: true).tolerance = 0.1
        if owner != nil || automatic { welcomed = true }
        if hotkey { setShortcut(true) }
        prepareCamera()
        checkRelease()
        if !welcomed || !automatic || cameraNote != nil || error != nil { showMenu() }
    }

    @objc func showMenu() {
        guard shields.isEmpty, let button = status.button else { return }
        if popover.isShown { popover.performClose(nil); return }
        checkRelease()
        login = SMAppService.mainApp.status == .enabled
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !popover.isShown { showMenu() }
        return true
    }

    func preview(alert: Bool = false) {
        popover.performClose(nil)
        previewWindow?.close()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 940, height: 570),
                              styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = tr("Alabaş • Preview", "Alabaş • Önizləmə")
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: ScenePreview(guardApp: self, mode: alert ? .alert : .patrol) { [weak window] in window?.close() })
        previewWindow = window
        window.center()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func setLogin(_ on: Bool) {
        let service = SMAppService.mainApp
        do {
            if on { try service.register() }
            else { try service.unregister() }
            error = nil
        } catch {
            self.error = tr("Could not change startup. Check System Settings → Login Items.", "Avtomatik başlanğıc dəyişmədi. System Settings → Login Items bölməsini yoxla.")
        }
        login = service.status == .enabled
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    func setCamera(_ on: Bool) {
        useCamera = on
        cameraNote = nil
        prepareCamera()
    }

    func prepareCamera(test: Bool = false) {
        resetChecks()
        guard automatic || test, useCamera, let owner else { return }
        cameraNote = nil
        guard test || camera.authorization != .authorized else { return }
        configuring = true
        Task {
            guard await camera.requestAccess() else {
                finishSetup(tr("Camera access is off. Allow Alabaş in System Settings → Privacy & Security → Camera. The timer still works.", "Kamera icazəsi yoxdur. System Settings → Privacy & Security → Camera bölməsində Alabaşa icazə ver. Hazırda taymer işləyir."))
                return
            }
            cameraNote = tr("Look at the camera. Checking…", "Kameraya bax. Yoxlayıram…")
            capture { scan in
                let log = Logger(subsystem: "local.alabash.guard", category: "camera")
                if case .unavailable = scan { log.error("Camera self-test failed") }
                else { log.notice("Camera self-test received video") }
                switch scan {
                case .face:
                    self.finishSetup(scan.matches(owner) ? tr("Camera works. I recognize you.", "Kamera işləyir. Səni tanıdım.") : tr("Camera works. Face did not match.", "Kamera işləyir. Üz profilə uyğun gəlmədi."))
                case .noFace, .unclear:
                    self.finishSetup(tr("Camera works. No clear face detected.", "Kamera işləyir. Üz aydın görünmədi."))
                case .unavailable:
                    self.finishSetup(tr("Camera check failed despite permission. Try again.", "İcazə var, amma kamera yoxlaması alınmadı. Yenidən sına."))
                }
            }
        }
    }

    func configureFace(remove: Bool = false) {
        guard !configuring, shields.isEmpty else { return }
        resetChecks()
        configuring = true
        popover.performClose(nil)
        Task {
            do {
                let reason = remove ? tr("Authenticate to delete your face profile.", "Üz profilini silmək üçün hesabını təsdiqlə.") : tr("Authenticate to set up face recognition.", "Üzünü Alabaşa tanıtmaq üçün hesabını təsdiqlə.")
                guard try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) else {
                    finishSetup(tr("Authentication failed.", "Təsdiq alınmadı."))
                    return
                }
                if remove { saveProfile(nil); return }
                guard await camera.requestAccess() else {
                    finishSetup(tr("Allow Alabaş in System Settings → Privacy & Security → Camera.", "System Settings → Privacy & Security → Camera bölməsində icazə ver."))
                    return
                }
                let prompt = NSAlert()
                prompt.messageText = tr("Look at the camera", "Kameraya bax")
                prompt.informativeText = tr("Make sure only you are in view. Look at the camera for two seconds. No photos are saved. A numeric face profile stays in Keychain on this Mac.", "Kadrda yalnız sən ol. Başladıqdan sonra 2 saniyə kameraya bax. Şəkillər saxlanmır. Üz profilin bu Mac-in Keychain yaddaşına yazılacaq.")
                prompt.addButton(withTitle: tr("Start", "Başla"))
                prompt.addButton(withTitle: tr("Cancel", "Ləğv et"))
                NSApp.activate(ignoringOtherApps: true)
                guard prompt.runModal() == .alertFirstButtonReturn else { finishSetup(nil); return }
                capture(enrolling: true) { scan in
                    guard case .face(let sample) = scan else {
                        self.finishSetup(tr("No clear face detected. Try again alone in good lighting.", "Üz aydın görünmədi. İşıqlı yerdə təkbaşına yenidən sına."))
                        return
                    }
                    self.saveProfile(sample)
                }
            } catch { finishSetup(tr("Authentication failed. Profile unchanged.", "Təsdiq alınmadı. Profil dəyişmədi.")) }
        }
    }

    private func saveProfile(_ profile: FaceProfile?) {
        do {
            try ProfileStore.save(profile)
            owner = profile
            useCamera = profile != nil
            if profile == nil { autoOpen = false }
            finishSetup(profile == nil ? tr("Profile deleted. Face recognition is off.", "Profil silindi. Taymer aktivdir.") : tr("Face profile saved.", "Üzünü tanıdım. Mühafizə hazırdır."))
        } catch { finishSetup(tr("Could not change your profile in Keychain.", "Profili Keychain-də dəyişmək olmadı.")) }
    }

    private func finishSetup(_ note: String?) {
        cameraNote = note
        configuring = false
        resetChecks()
        if !popover.isShown { showMenu() }
    }

    private func capture(enrolling: Bool = false, retryUnclear: Bool = false, result: @escaping (FaceScan) -> Void) {
        let id = UUID()
        checkID = id
        camera.capture(enrolling: enrolling, retryUnclear: retryUnclear) { scan in
            DispatchQueue.main.async {
                guard self.checkID == id else { return }
                if case .unclear = scan {
                    if self.waitingForInput { self.mode = .unclear }
                    return
                }
                self.checkID = nil
                result(scan)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + (enrolling ? 8 : retryUnclear ? 5 : 4)) {
            guard self.checkID == id else { return }
            self.camera.cancel()
            self.checkID = nil
            result(retryUnclear && self.mode == .unclear ? .unclear : .unavailable)
        }
    }

    private var idle: Double {
        let elapsed = CGEventSource.secondsSinceLastEventType(.hidSystemState,
                                                              eventType: CGEventType(rawValue: ~0)!)
        return min(elapsed, ProcessInfo.processInfo.systemUptime - resetAt)
    }

    private func resetChecks() {
        if checkID != nil { camera.cancel(); checkID = nil }
        if shields.isEmpty { mode = .welcome }
        idleGuard = IdleGuard()
        resetAt = ProcessInfo.processInfo.systemUptime
    }

    @objc private func tick() {
        // Focus transitions and camera results are not input events.
        guard shields.isEmpty, !configuring else { return }
        if let end = pausedUntil {
            if Date() >= end { pausedUntil = nil }
            return
        }
        guard automatic else { return }
        let seconds = idle
        switch idleGuard.step(idle: seconds, delay: Double(delay), camera: useCamera && owner != nil,
                              now: ProcessInfo.processInfo.systemUptime) {
        case .wait: break
        case .cover: cover(waitForInput: onContact)
        case .checkCamera:
            mode = .checking
            capture { scan in
                guard self.automatic else { self.resetChecks(); return }
                if let owner = self.owner, scan.matches(owner) {
                    self.mode = .welcome
                    self.idleGuard.recognizedOwner()
                } else {
                    self.cover(waitForInput: self.onContact)
                }
            }
        }
    }

    func movedPointer(dx: CGFloat, dy: CGFloat) -> Bool {
        pointerTravel.x += dx
        pointerTravel.y += dy
        return hypot(pointerTravel.x, pointerTravel.y) >= 6
    }

    func firstContact(_ cause: String, enter: Bool) {
        guard waitingForInput, checkID == nil, mode == .patrol else { return }
        guard useCamera, let owner else {
            reveal(cause, mode: enter ? .secured : .alert)
            if enter { authenticate() } else { warn() }
            return
        }
        mode = .checking
        capture(retryUnclear: true) { scan in
            guard self.waitingForInput else { return }
            if scan.matches(owner), self.autoOpen {
                self.mode = .welcome
                DispatchQueue.main.asyncAfter(deadline: .now()+0.45) {
                    if self.waitingForInput && self.mode == .welcome { self.dismissShields() }
                }
                return
            }
            switch scan {
            case .unclear:
                self.reveal(cause, mode: .secured)
                self.message = tr("Face unclear. Press Return to open.", "Üz aydın görünmədi. Açmaq üçün Return bas.")
            case .unavailable:
                self.reveal(cause, mode: .secured)
                self.message = tr("Camera unavailable. Press Return to open.", "Kamera əlçatan deyil. Açmaq üçün Return bas.")
            case .face where scan.matches(owner):
                self.reveal(cause, mode: .secured)
                if enter { self.authenticate() }
            case .face, .noFace:
                self.reveal(cause, mode: .alert)
                if self.sound, Date().timeIntervalSince(self.lastSound) >= 8 { self.playBark() }
            }
        }
    }

    private func reveal(_ cause: String, mode: DogMode) {
        trigger = cause
        waitingForInput = false
        self.mode = mode
        if mode == .secured && useCamera { quietUntil = .distantFuture }
    }

    func cover(waitForInput: Bool = false) {
        guard !configuring, shields.isEmpty, !NSScreen.screens.isEmpty else { return }
        resetChecks()
        guard LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else {
            error = tr("macOS authentication is unavailable. The screen is still accessible.", "macOS hesabı təsdiqləyə bilmir. Örtük açılmadı.")
            automatic = false
            if !popover.isShown { showMenu() }
            return
        }
        error = nil
        message = nil
        pointerTravel = .zero
        waitingForInput = waitForInput
        mode = waitForInput ? .patrol : .secured
        quietUntil = .distantPast
        previousApp = NSWorkspace.shared.frontmostApplication
        popover.performClose(nil)
        previewWindow?.close()
        NSApp.presentationOptions = [.hideDock, .hideMenuBar, .disableProcessSwitching, .disableHideApplication]
        displayShields()
        if awake {
            sleepActivity = ProcessInfo.processInfo.beginActivity(options: .idleSystemSleepDisabled,
                                                                   reason: tr("Alabaş • short break", "Alabaş • qısa fasilə"))
            sleepTimer = Timer.scheduledTimer(timeInterval: 900, target: self,
                                               selector: #selector(endActivity), userInfo: nil, repeats: false)
        }
    }

    private func displayShields() {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }
        let old = shields
        shields = screens.map { screen in
            let window = ShieldWindow(contentRect: screen.frame, styleMask: .borderless,
                                      backing: .buffered, defer: false)
            window.guardApp = self
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.level = .statusBar
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .canJoinAllApplications]
            window.acceptsMouseMovedEvents = true
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: ShieldView(guardApp: self))
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            return window
        }
        old.forEach { $0.close() }
        if !authenticating {
            NSApp.activate(ignoringOtherApps: true)
            shields.first?.makeKeyAndOrderFront(nil)
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if waitingForInput, !(NSApp.keyWindow is ShieldWindow) {
            shields.first?.makeKeyAndOrderFront(nil)
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        if !shields.isEmpty { displayShields() }
    }

    @objc private func endActivity() {
        sleepTimer?.invalidate()
        sleepTimer = nil
        if let sleepActivity { ProcessInfo.processInfo.endActivity(sleepActivity) }
        sleepActivity = nil
    }

    func playBark(preview: Bool = false) {
        if bark == nil, let url = Bundle.main.url(forResource: "Bark", withExtension: "wav") {
            bark = try? AVAudioPlayer(contentsOf: url)
        }
        if !preview { lastSound = Date() }
        if bark?.play() != true { NSSound.beep() }
    }

    func warn() {
        guard sound, !authenticating, alarm == nil, checkID == nil,
              Date() >= quietUntil, Date().timeIntervalSince(lastSound) >= 8 else { return }
        let deadline = Date().addingTimeInterval(1.5)
        func scheduleBark() {
            alarm = Timer.scheduledTimer(withTimeInterval: max(0.01, deadline.timeIntervalSinceNow),
                                         repeats: false) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.alarm = nil
                    self?.mode = .alert
                    self?.playBark()
                }
            }
        }
        guard useCamera, let owner else { scheduleBark(); return }
        message = tr("Checking…", "Yoxlayıram…")
        capture(retryUnclear: true) { scan in
            if scan.matches(owner) {
                self.mode = .secured
                self.quietUntil = Date().addingTimeInterval(10)
                self.message = tr("Welcome back! Press Return to open.", "Xoş gəldin! Açmaq üçün Return bas.")
            } else {
                self.message = nil
                switch scan {
                case .unavailable, .unclear: self.quietUntil = .distantFuture
                default: scheduleBark()
                }
            }
        }
    }

    private func dismissShields() {
        waitingForInput = false
        endActivity()
        NSApp.presentationOptions = []
        shields.forEach { $0.close() }
        shields.removeAll()
        trigger = nil
        resetChecks()
        previousApp?.activate()
    }

    func authenticate() {
        guard !shields.isEmpty else { previewWindow?.close(); return }
        if waitingForInput { firstContact(tr("Keyboard", "Klaviatura"), enter: true); return }
        guard !authenticating else { return }
        resetChecks()
        authenticating = true
        message = nil
        alarm?.invalidate()
        alarm = nil
        bark?.stop()
        bark?.currentTime = 0
        Task {
            defer { authenticating = false }
            do {
                let confirmed = try await LAContext().evaluatePolicy(.deviceOwnerAuthentication,
                    localizedReason: tr("Authenticate to dismiss the Alabaş overlay.", "Alabaş örtüyünü götürmək üçün hesabını təsdiqlə."))
                guard confirmed else { return }
                dismissShields()
            } catch {
                message = tr("Authentication failed. Try again.", "Təsdiq alınmadı. Yenidən cəhd et.")
                NSApp.activate(ignoringOtherApps: true)
                shields.first?.makeKeyAndOrderFront(nil)
                authenticating = false
                warn()
            }
        }
    }
}
