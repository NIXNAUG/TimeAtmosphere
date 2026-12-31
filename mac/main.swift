import AppKit
import WebKit

final class App: NSObject, NSApplicationDelegate, NSWindowDelegate, WKNavigationDelegate, WKScriptMessageHandler {
    var window: NSWindow!
    var awake: NSObjectProtocol?
    var loaded = false, entered = false

    func applicationDidFinishLaunching(_ note: Notification) {
        // 网页里的 Esc 和 F 键转给外壳处理
        let bridge = """
        window.chrome = { webview: { postMessage: m => webkit.messageHandlers.shell.postMessage(m) } };
        Element.prototype.requestFullscreen = () => { webkit.messageHandlers.shell.postMessage('full'); return Promise.resolve(); };
        """
        let config = WKWebViewConfiguration()
        config.userContentController.addUserScript(WKUserScript(source: bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        config.userContentController.add(self, name: "shell")

        // 默认用最宽的那块屏
        let screen = NSScreen.screens.max { $0.frame.width / $0.frame.height < $1.frame.width / $1.frame.height } ?? NSScreen.main!
        let night = NSColor(srgbRed: 5 / 255, green: 10 / 255, blue: 28 / 255, alpha: 1)
        let size = NSSize(width: screen.visibleFrame.width * 0.8, height: screen.visibleFrame.height * 0.8)
        let origin = NSPoint(x: screen.visibleFrame.midX - size.width / 2, y: screen.visibleFrame.midY - size.height / 2)
        window = NSWindow(contentRect: NSRect(origin: origin, size: size),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = "TimeAtmosphere"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.backgroundColor = night
        window.collectionBehavior = .fullScreenPrimary
        window.delegate = self

        let view = WKWebView(frame: .zero, configuration: config)
        view.underPageBackgroundColor = night
        view.setValue(false, forKey: "drawsBackground")   // 首帧之前露出窗口底色，不闪白
        view.navigationDelegate = self
        window.contentView = view
        let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "web")!
        view.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())

        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(view)
        NSApp.activate(ignoringOtherApps: true)
        awake = ProcessInfo.processInfo.beginActivity(options: [.idleDisplaySleepDisabled, .userInitiated], reason: "TimeAtmosphere clock")
    }

    // 画面加载好、程序也在最前面时才进全屏，太早切换会被系统忽略
    func enterFullScreen() {
        guard loaded, NSApp.isActive, !entered else { return }
        entered = true
        window.toggleFullScreen(nil)
    }
    func webView(_ v: WKWebView, didFinish n: WKNavigation!) { loaded = true; enterFullScreen() }
    func applicationDidBecomeActive(_ note: Notification) { enterFullScreen() }

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        switch m.body as? String {
        case "exit": NSApp.terminate(nil)
        case "full": window.toggleFullScreen(nil)
        default: break
        }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
}

let app = NSApplication.shared, delegate = App()
app.setActivationPolicy(.regular)
app.delegate = delegate
let bar = NSMenu(), item = NSMenuItem(), menu = NSMenu()
menu.addItem(withTitle: "退出 TimeAtmosphere", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
item.submenu = menu; bar.addItem(item); app.mainMenu = bar
app.run()
