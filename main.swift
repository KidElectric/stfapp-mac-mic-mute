import Cocoa
import ApplicationServices

// MARK: - Config

let defaults = UserDefaults.standard
let marker: Int64 = 0x4D49434D  // "MICM": tags our own synthetic events so the tap ignores them

// Default trigger keys: 176 = mic/dictation key on recent Apple keyboards, 96 = plain F5.
func triggerKeys() -> Set<Int64> {
    if let saved = defaults.array(forKey: "triggerKeys") as? [Int] { return Set(saved.map(Int64.init)) }
    return [176, 96]
}

struct Combo { let key: CGKeyCode; let flags: CGEventFlags }

let zoomMute  = Combo(key: 0,  flags: [.maskCommand, .maskShift])   // Cmd+Shift+A
let teamsMute = Combo(key: 46, flags: [.maskCommand, .maskShift])   // Cmd+Shift+M
let meetMute  = Combo(key: 2,  flags: [.maskCommand])               // Cmd+D
let zoomWeb   = Combo(key: 0,  flags: [.maskAlternate])             // Option+A

let zoomIDs   = ["us.zoom.xos"]
let teamsIDs  = ["com.microsoft.teams2", "com.microsoft.teams"]
let browserIDs = ["com.google.Chrome", "com.apple.Safari", "org.mozilla.firefox",
                  "com.microsoft.edgemac", "com.brave.Browser", "company.thebrowser.Browser"]

// MARK: - Helpers

var learning = false
let logURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/MicMute.log")

func log(_ s: String) {
    let line = "\(Date()) \(s)\n"
    if let h = try? FileHandle(forWritingTo: logURL) { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); try? h.close() }
    else { try? line.write(to: logURL, atomically: true, encoding: .utf8) }
}

func focusedWindowTitle(of app: NSRunningApplication) -> String {
    let ax = AXUIElementCreateApplication(app.processIdentifier)
    var win: CFTypeRef?
    guard AXUIElementCopyAttributeValue(ax, kAXFocusedWindowAttribute as CFString, &win) == .success else { return "" }
    var title: CFTypeRef?
    AXUIElementCopyAttributeValue(win as! AXUIElement, kAXTitleAttribute as CFString, &title)
    return (title as? String) ?? ""
}

func send(_ c: Combo, to app: NSRunningApplication? = nil) {
    let src = CGEventSource(stateID: .hidSystemState)
    for down in [true, false] {
        guard let e = CGEvent(keyboardEventSource: src, virtualKey: c.key, keyDown: down) else { continue }
        e.flags = c.flags
        e.setIntegerValueField(.eventSourceUserData, value: marker)
        if let app = app { e.postToPid(app.processIdentifier) } else { e.post(tap: .cghidEventTap) }
    }
}

func toggleSystemMic() {
    let script = """
    set v to input volume of (get volume settings)
    if v is 0 then
        set volume input volume 75
        return "unmuted"
    else
        set volume input volume 0
        return "muted"
    end if
    """
    var err: NSDictionary?
    let r = NSAppleScript(source: script)?.executeAndReturnError(&err)
    log("system mic -> \(r?.stringValue ?? "error \(String(describing: err))")")
}

func zoomMeetingApp() -> NSRunningApplication? {
    NSWorkspace.shared.runningApplications.first { app in
        guard let id = app.bundleIdentifier, zoomIDs.contains(id) else { return false }
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        var wins: CFTypeRef?
        guard AXUIElementCopyAttributeValue(ax, kAXWindowsAttribute as CFString, &wins) == .success,
              let arr = wins as? [AXUIElement] else { return false }
        return arr.contains { w in
            var t: CFTypeRef?
            AXUIElementCopyAttributeValue(w, kAXTitleAttribute as CFString, &t)
            return ((t as? String) ?? "").hasPrefix("Zoom Meeting")
        }
    }
}

// Meet tab titles look like "Meet - abc-defg-hij" (or "Meet – …"). Don't match "Meeting notes" etc.,
// since Cmd+D bookmarks the page in most browsers.
func isMeetTitle(_ t: String) -> Bool {
    t == "Meet" || t.hasPrefix("Meet - ") || t.hasPrefix("Meet \u{2013} ") || t.hasPrefix("Meet \u{2014} ")
}

// MARK: - The decision

func handleMuteKey() {
    guard let front = NSWorkspace.shared.frontmostApplication, let id = front.bundleIdentifier else { return }

    if zoomIDs.contains(id)  { log("zoom app");  send(zoomMute);  return }
    if teamsIDs.contains(id) { log("teams app"); send(teamsMute); return }

    if browserIDs.contains(id) {
        let title = focusedWindowTitle(of: front)
        log("browser title: \(title)")
        if isMeetTitle(title)                        { send(meetMute); return }
        if title.contains("Microsoft Teams")         { send(teamsMute); return }
        if title.contains("Zoom")                    { send(zoomWeb); return }
    }

    // Not in a call app: if a Zoom meeting is running elsewhere, mute that.
    if let z = zoomMeetingApp() { log("background zoom meeting"); send(zoomMute, to: z); return }

    log("no call detected -> system mic toggle")
    toggleSystemMic()
}

// MARK: - Event tap

var tap: CFMachPort?

let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    if event.getIntegerValueField(.eventSourceUserData) == marker { return Unmanaged.passUnretained(event) }

    guard type == .keyDown || type == .keyUp else { return Unmanaged.passUnretained(event) }
    let code = event.getIntegerValueField(.keyboardEventKeycode)

    if learning {
        if type == .keyDown {
            defaults.set([Int(code)], forKey: "triggerKeys")
            learning = false
            log("learned key \(code)")
            DispatchQueue.main.async { AppDelegate.shared.refreshMenu("Learned key code \(code)") }
        }
        return nil
    }

    guard triggerKeys().contains(code) else { return Unmanaged.passUnretained(event) }
    if type == .keyDown && event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
        DispatchQueue.main.async { handleMuteKey() }
    }
    return nil  // swallow so dictation / Siri never fires
}

func installTap() -> Bool {
    let mask = CGEventMask(1 << CGEventType.keyDown.rawValue) | CGEventMask(1 << CGEventType.keyUp.rawValue)
    guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                    options: .defaultTap, eventsOfInterest: mask,
                                    callback: callback, userInfo: nil) else { return false }
    tap = t
    let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
    CGEvent.tapEnable(tap: t, enable: true)
    return true
}

// MARK: - Menu bar app

class AppDelegate: NSObject, NSApplicationDelegate {
    static var shared: AppDelegate!
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var status = "Starting…"

    func applicationDidFinishLaunching(_ n: Notification) {
        AppDelegate.shared = self
        item.button?.title = "🎙"
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        tryInstall()
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] t in
            if tap != nil { t.invalidate() } else { self?.tryInstall() }
        }
    }

    func tryInstall() {
        if tap != nil { return }
        if installTap() { refreshMenu("Active — mic key: \(triggerKeys().sorted())") }
        else { refreshMenu("Needs Accessibility + Input Monitoring permission") }
    }

    func refreshMenu(_ s: String) {
        status = s
        let m = NSMenu()
        m.addItem(withTitle: s, action: nil, keyEquivalent: "").isEnabled = false
        m.addItem(.separator())
        m.addItem(withTitle: "Learn mic key…", action: #selector(learn), keyEquivalent: "").target = self
        m.addItem(withTitle: "Reset to default keys", action: #selector(reset), keyEquivalent: "").target = self
        m.addItem(withTitle: "Open log", action: #selector(openLog), keyEquivalent: "").target = self
        m.addItem(.separator())
        m.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = m
    }

    @objc func learn() { learning = true; refreshMenu("Press the mic key now…") }
    @objc func reset() { defaults.removeObject(forKey: "triggerKeys"); refreshMenu("Reset — keys: \(triggerKeys().sorted())") }
    @objc func openLog() { NSWorkspace.shared.open(logURL) }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
