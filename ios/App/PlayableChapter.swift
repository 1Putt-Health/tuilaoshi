import SwiftUI
import UniformTypeIdentifiers
import WebKit

/// The 3D game: web pages (three.js) carried whole inside the app, so it
/// plays with no connection: a map, and a page for each chapter. Its files
/// are not in the repo; scripts/ios-game.py puts them in ios/chapter before
/// a build, and without them the app opens at camp as it always did.
enum PlayableChapter {
    static let folder: URL? = {
        guard let dir = Bundle.main.resourceURL?.appending(path: "chapter", directoryHint: .isDirectory),
              FileManager.default.fileExists(atPath: dir.appending(path: "index.html").path) else { return nil }
        return dir
    }()

    /// The UI tests launch with -quiet and start at camp.
    static var opensFirst: Bool {
        folder != nil && !ProcessInfo.processInfo.arguments.contains("-quiet")
    }
}

/// The game, full screen. `leave` goes to camp.
struct PlayableChapterView: View {
    let folder: URL
    let leave: () -> Void

    var body: some View {
        ChapterPage(folder: folder, leave: leave)
            .ignoresSafeArea()
            .background(Color(red: 0.90, green: 0.94, blue: 0.93))
            .statusBarHidden()
            .persistentSystemOverlays(.hidden)
            .onAppear {
                Orientation.unlock()
                UIApplication.shared.isIdleTimerDisabled = true
            }
            .onDisappear {
                Orientation.lock()
                UIApplication.shared.isIdleTimerDisabled = false
            }
    }
}

struct ChapterPage: UIViewRepresentable {
    let folder: URL
    let leave: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(leave: leave) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(ChapterFiles(folder: folder), forURLScheme: ChapterFiles.scheme)
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "chapter")
        context.coordinator.addScripts(to: config.userContentController)

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        web.load(URLRequest(url: ChapterFiles.start))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) { context.coordinator.leave = leave }

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.stopLoading()
        web.configuration.userContentController.removeAllScriptMessageHandlers()
        web.loadHTMLString("", baseURL: nil) // stops the music
    }

    /// Hands the page the players' saves before it reads them, and sends
    /// every later change to `GameSaves`. The page keeps them in its local
    /// storage, which iOS may clear.
    static func saves(_ kept: [String: String]) -> String {
        let json = (try? JSONEncoder().encode(kept)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return """
        (() => {
          const kept = \(json), set = Storage.prototype.setItem;
          try { for (const k in kept) set.call(localStorage, k, kept[k]); } catch (e) {}
          Storage.prototype.setItem = function (k, v) {
            if (String(k).startsWith('\(GameSaves.prefix)')) webkit.messageHandlers.chapter.postMessage([String(k), String(v)]);
            return set.call(this, k, v);
          };
        })();
        """
    }

    /// The way to camp, on the page that asks who is playing and on the map.
    /// A chapter has its own way back to the map.
    static let button = """
    (() => {
      const css = document.createElement('style');
      css.textContent = `.camp{min-height:48px;padding:3px 18px;border-radius:26px;background:rgba(10,28,36,.62);color:#f6ecd4;font-weight:700;flex:none;white-space:nowrap}
        #pick .camp{position:absolute;top:max(12px,env(safe-area-inset-top));right:max(12px,env(safe-area-inset-right))}
        @media(max-width:600px){#pick .camp{position:static}#bar .camp i{display:none}#bar h1{white-space:nowrap}}
        .camp i{font-style:normal}`;
      document.head.append(css);
      for (const parent of [document.querySelector('#pick'), document.querySelector('#bar')]) {
        if (!parent) continue;
        const b = document.createElement('button');
        b.className = 'camp';
        b.innerHTML = '<span class="zh">营地</span><i> Study</i>';
        b.setAttribute('aria-label', 'Study');
        b.onclick = () => webkit.messageHandlers.chapter.postMessage('leave');
        parent.append(b);
      }
    })();
    """

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var leave: () -> Void
        let saves = GameSaves()
        init(leave: @escaping () -> Void) { self.leave = leave }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.body as? String == "leave" { leave() }
            if let change = message.body as? [String], change.count == 2 { saves.keep(change[0], change[1]) }
        }

        /// iOS ends the page's process when memory runs short; start it again.
        func webViewWebContentProcessDidTerminate(_ web: WKWebView) {
            // The page starts from the saves as they are now, not as they
            // were when the game was opened.
            addScripts(to: web.configuration.userContentController)
            web.reload()
        }

        func addScripts(to scripts: WKUserContentController) {
            scripts.removeAllUserScripts()
            scripts.addUserScript(WKUserScript(source: ChapterPage.saves(saves.all), injectionTime: .atDocumentStart, forMainFrameOnly: true))
            scripts.addUserScript(WKUserScript(source: ChapterPage.button, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
    }
}

/// The players' saves in the game, in a file of the app's own, so that they
/// last and go into the device's backup.
@MainActor
final class GameSaves {
    static let prefix = "jw-"
    private let file: URL
    private(set) var all: [String: String]

    init(file: URL = URL.applicationSupportDirectory.appending(path: "game-saves.json")) {
        self.file = file
        all = (try? JSONDecoder().decode([String: String].self, from: Data(contentsOf: file))) ?? [:]
    }

    func keep(_ key: String, _ value: String) {
        guard key.hasPrefix(Self.prefix), all[key] != value else { return }
        all[key] = value
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(all).write(to: file, options: .atomic)
        } catch {
            print("game saves: \(error)")
        }
    }
}

/// Serves the chapter's files to its page. Modules and textures need a real
/// origin, which file:// pages lack, and video needs byte ranges.
final class ChapterFiles: NSObject, WKURLSchemeHandler {
    static let scheme = "tuilaoshi-chapter"
    static let start = URL(string: "\(scheme)://chapter/index.html")!

    private let folder: URL
    init(folder: URL) { self.folder = folder.standardizedFileURL }

    func webView(_ web: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url, let answer = answer(url, range: task.request.value(forHTTPHeaderField: "Range")) else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        task.didReceive(answer.response)
        task.didReceive(answer.data)
        task.didFinish()
    }

    func webView(_ web: WKWebView, stop task: any WKURLSchemeTask) {}

    /// The file at `url`, or the part of it that `range` asks for. Nil when
    /// there is no such file in the chapter's folder.
    func answer(_ url: URL, range: String?) -> (response: HTTPURLResponse, data: Data)? {
        let file = folder.appending(path: url.path).standardizedFileURL
        guard file.path.hasPrefix(folder.path + "/"),
              let whole = try? Data(contentsOf: file, options: .mappedIfSafe) else { return nil }
        var headers = [
            "Content-Type": Self.type(file.pathExtension),
            "Accept-Ranges": "bytes",
            "Cache-Control": "no-cache",
        ]
        var status = 200
        var data = whole
        if let range, let part = Self.bytes(range, of: whole.count) {
            status = 206
            data = whole.subdata(in: part)
            headers["Content-Range"] = "bytes \(part.lowerBound)-\(part.upperBound - 1)/\(whole.count)"
        }
        headers["Content-Length"] = String(data.count)
        guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers) else { return nil }
        return (response, data)
    }

    /// A module or a style sheet with the wrong type is refused, so those the
    /// game can't do without are named here.
    static func type(_ ending: String) -> String {
        switch ending {
        case "html": "text/html; charset=utf-8"
        case "js": "text/javascript"
        case "css": "text/css"
        case "wasm": "application/wasm"
        default: UTType(filenameExtension: ending)?.preferredMIMEType ?? "application/octet-stream"
        }
    }

    /// "bytes=0-1", "bytes=100-" or "bytes=-50" as a range of a file.
    static func bytes(_ header: String, of count: Int) -> Range<Int>? {
        guard count > 0, header.hasPrefix("bytes=") else { return nil }
        let ends = header.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false)
        guard ends.count == 2 else { return nil }
        if ends[0].isEmpty {
            guard let last = Int(ends[1]), last > 0 else { return nil }
            return max(0, count - last)..<count
        }
        guard let from = Int(ends[0]), from < count else { return nil }
        guard !ends[1].isEmpty else { return from..<count }
        guard let to = Int(ends[1]), to >= from else { return nil }
        return from..<min(count, to + 1)
    }
}

/// The study screens are laid out for an upright iPhone; the chapter turns
/// any way, and an iPad always does.
@MainActor
final class Orientation: NSObject, UIApplicationDelegate {
    private static var turns = false

    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        if UIDevice.current.userInterfaceIdiom == .pad { return .all }
        return Self.turns ? .allButUpsideDown : .portrait
    }

    static func unlock() { set(true) }
    static func lock() { set(false) }

    private static func set(_ on: Bool) {
        turns = on
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations() }
        }
    }
}
