import SwiftUI
import AppKit

final class StateModel: ObservableObject {
    @Published var quota: Limits?
    @Published var fast = false
    @Published var conversation = Conversation()
    var working: Bool { conversation.working }
    @Published var busy = false
    @Published var updated: Date?
    @Published var error: String?
}

final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let state = StateModel()
    let badge = Badge()
    let menu = NSMenu()
    private let info = NSMenuItem()
    lazy var summary = NSHostingView(rootView: UsageMenu(state: state))
    let reloadItem = NSMenuItem(title: Language.text("refresh"), action: #selector(refresh), keyEquivalent: "")
    var item: NSStatusItem!
    var timer: Timer?
    let monitor = Activity()
    private let activityQueue = DispatchQueue(label:"local.codexcloud.activity",qos:.utility)
    private var checking = false
    private var poll: Timer?
    private func checkActivity() {
        guard !checking else { return }
        checking = true
        activityQueue.async {
            let session = autoreleasepool { self.monitor.current() }
            DispatchQueue.main.async {
                self.checking = false
                self.badge.activity(session.working,reduce:NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
                if session != self.state.conversation {
                    self.state.conversation = session
                    self.paint()
                }
            }
        }
    }
    var last = Date.distantPast
    let smoke = CommandLine.arguments.contains("--smoke-test")
    func applicationDidFinishLaunching(_ notification: Notification) {
        if !smoke, let id = Bundle.main.bundleIdentifier,
           NSRunningApplication.runningApplications(withBundleIdentifier:id).contains(where:{$0.processIdentifier != ProcessInfo.processInfo.processIdentifier}) {
            NSApp.terminate(nil)
            return
        }
        item = NSStatusBar.system.statusItem(withLength:badge.length)
        guard let button = item.button else { exit(2) }
        button.addSubview(badge)
        badge.appear()
        menu.autoenablesItems = false
        menu.delegate = self
        menu.addItem(info)
        menu.addItem(.separator())
        reloadItem.target = self
        menu.addItem(reloadItem)
        let quit = NSMenuItem(title: Language.text("quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        quit.target = NSApp
        menu.addItem(quit)
        item.menu = menu
        NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(refresh),name:NSWorkspace.didWakeNotification,object:nil)
        timer = Timer.scheduledTimer(withTimeInterval:5,repeats:true) { [weak self] _ in
            guard let self else { return }
            let speed = Reader.fast()
            if self.state.fast != speed { self.state.fast = speed; self.paint() }
            let reset = self.state.quota?.windows.compactMap(\.resetsAt).min() ?? .infinity
            if -self.last.timeIntervalSinceNow >= 300 || (Date().timeIntervalSince1970 >= reset && self.last.timeIntervalSince1970 < reset) { self.refresh() }
        }
        checkActivity()
        poll = Timer.scheduledTimer(withTimeInterval:2,repeats:true) { [weak self] _ in self?.checkActivity() }
        refresh()
    }
    private var quitting = false
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !quitting else { return .terminateLater }
        guard item != nil, badge.window != nil,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return .terminateNow }
        quitting = true
        badge.disappear { sender.reply(toApplicationShouldTerminate: true) }
        return .terminateLater
    }

    func paint(refill: Refill? = nil) {
        let text = state.quota?.display ?? "—"
        badge.update(text, fast: state.fast, low: state.quota?.isDisplayLow == true, refill: refill)
        item.length = badge.length
        if let b = item.button {
            badge.frame = b.bounds
            badge.autoresizingMask = [.width,.height]
            let hint = "Codex · " + (state.quota?.windows.first?.name ?? "") + " " + text + (state.fast ? " · Fast" : "")
            let status = hint + " · " + Language.text(state.working ? "working" : "idle")
            b.toolTip = state.error ?? status
            b.setAccessibilityLabel(status)
        }
    }
    func menuWillOpen(_ menu: NSMenu) {
        if -last.timeIntervalSinceNow > 60 { refresh() }
        if info.view == nil { info.view = summary }
        resizeMenu()
        checkActivity()
    }

    private func resizeMenu() {
        reloadItem.isEnabled = !state.busy
        guard info.view != nil else { return }
        summary.layoutSubtreeIfNeeded()
        let size = summary.fittingSize
        if summary.frame.size != size { summary.setFrameSize(size) }
    }

    private func testMenu() {
        let check = Timer(timeInterval: 0.55, repeats: false) { [weak self] _ in
            guard let self else { exit(3) }
            let shown = self.summary.window?.isVisible == true
            let ok = shown && self.summary.bounds.height > 90 && self.state.quota != nil && self.reloadItem.isEnabled
            print(self.state.conversation.title, self.state.conversation.reasoning, self.state.working, Language.code, self.reloadItem.title, self.state.quota?.windows.first?.name ?? "", "menu:",shown,self.menu.size,"summary:",self.summary.bounds.size,"badge:",self.badge.bounds.size,"quota:",self.badge.value)
            self.menu.cancelTracking()
            exit(ok ? 0 : 1)
        }
        RunLoop.main.add(check, forMode: .common)
        item.button?.performClick(nil)
    }
    @objc func refresh() {
        if state.busy { return }
        last = Date()
        state.busy = true
        reloadItem.isEnabled = false
        state.fast = Reader.fast()
        paint()
        DispatchQueue.global(qos:.utility).async {
            let result = Result { try autoreleasepool { try Reader.fetch() } }
            DispatchQueue.main.async {
                self.state.busy = false
                var refill: Refill?
                switch result {
                case .success(let q):
                    refill = Refill(from: self.state.quota, to: q)
                    self.state.quota = q
                    self.state.updated = Date()
                    self.state.error = nil
                case .failure(let e):
                    self.state.error = (e as? Reader.Failure) == .missing ? Language.text("missing") : Language.text("offline")
                }
                self.paint(refill: refill)
                self.resizeMenu()
                if self.smoke { self.testMenu() }

            }
        }
    }
}
signal(SIGPIPE,SIG_IGN)
let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
