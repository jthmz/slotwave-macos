import Cocoa
import WebKit

// Slotwave macOS shell. GPL-3.0. See LICENSE, NOTICE and CREDITS.md.
final class Editor: NSObject, NSApplicationDelegate, NSWindowDelegate, WKUIDelegate, WKNavigationDelegate, WKDownloadDelegate {
    let engine = Process()
    let input = Pipe(), output = Pipe()
    let token = UUID().uuidString + UUID().uuidString
    let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Slotwave")
    var win: NSWindow!
    var view: WKWebView!
    var origin: URL?
    var pending = ""
    var stopping = false
    var downloads = [ObjectIdentifier:(URL,URL)]()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let bar = NSMenu()
        func menu(_ title: String) -> NSMenu {
            let item = NSMenuItem()
            bar.addItem(item)
            let submenu = NSMenu(title: title)
            item.submenu = submenu
            return submenu
        }
        let app = menu("Slotwave")
        app.addItem(withTitle:"About Slotwave", action:#selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent:"")
        app.addItem(.separator())
        app.addItem(withTitle:"Show Backups in Finder", action:#selector(backups), keyEquivalent:"b").target = self
        app.addItem(withTitle:"Open in Browser", action:#selector(browser), keyEquivalent:"o").target = self
        app.addItem(.separator())
        app.addItem(withTitle:"Hide Slotwave", action:#selector(NSApplication.hide(_:)), keyEquivalent:"h")
        app.addItem(withTitle:"Quit Slotwave", action:#selector(NSApplication.terminate(_:)), keyEquivalent:"q")
        let edit = menu("Edit")
        for (label, action, key) in [("Undo","undo:","z"),("Redo","redo:","Z"),("Cut","cut:","x"),("Copy","copy:","c"),("Paste","paste:","v"),("Select All","selectAll:","a")] {
            edit.addItem(withTitle:label, action:NSSelectorFromString(action), keyEquivalent:key)
        }
        let window = menu("Window")
        window.addItem(withTitle:"Minimize",action:#selector(NSWindow.performMiniaturize(_:)),keyEquivalent:"m")
        window.addItem(withTitle:"Close",action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        NSApp.windowsMenu = window
        NSApp.mainMenu = bar

        let screen = NSScreen.main?.visibleFrame.size ?? NSSize(width:1280,height:800)
        let frame = NSMakeRect(0,0,min(1340,screen.width*0.94),min(910,screen.height*0.90))
        win = NSWindow(contentRect:frame,styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        win.minSize = NSSize(width:760,height:555)
        win.isReleasedWhenClosed = false
        win.title = "Slotwave — Starting editor…"
        win.appearance = NSAppearance(named:.darkAqua)
        win.delegate = self
        win.center()
        win.setFrameAutosaveName("Slotwave Editor")
        view = WKWebView(frame:frame)
        view.underPageBackgroundColor = NSColor(red:0.063,green:0.059,blue:0.153,alpha:1)
        view.navigationDelegate = self
        view.uiDelegate = self
        win.contentView = view
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        do {
            try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
            engine.executableURL = Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("SlotwaveEngine")
            engine.currentDirectoryURL = root
            engine.environment = ["HOME":NSHomeDirectory(), "PATH":"/usr/bin:/bin:/usr/sbin:/sbin", "TMPDIR":NSTemporaryDirectory(),
                "SAVEGARAGE_HOST":"127.0.0.1","SAVEGARAGE_PORT":"0","SAVEGARAGE_NO_BROWSER":"1","SAVEGARAGE_TOKEN":token,
                "SAVEGARAGE_DATA":root.path,"SAVEGARAGE_SHELL":"macos/1.0.0","SAVEGARAGE_LIFELINE":"stdin"]
            engine.standardInput = input
            engine.standardOutput = output
            engine.standardError = FileHandle.nullDevice
            output.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let bytes = handle.availableData
                if bytes.isEmpty { handle.readabilityHandler = nil; return }
                DispatchQueue.main.async { self?.receive(String(decoding:bytes,as:UTF8.self)) }
            }
            engine.terminationHandler = { process in
                DispatchQueue.main.async {
                    if self.stopping { return }
                    if self.origin == nil || process.terminationStatus != 0 { self.fail("The local editor stopped unexpectedly. Reopen Slotwave to try again.") }
                    else { self.stopping = true; NSApp.terminate(nil) }
                }
            }
            try engine.run()
            DispatchQueue.main.asyncAfter(deadline:.now()+45) {
                if self.origin == nil && !self.stopping { self.fail("The editor did not start within 45 seconds.") }
            }
        } catch { fail(error.localizedDescription) }
    }

    func receive(_ text:String) {
        guard origin == nil && !stopping else { return }
        pending += text
        while let end = pending.firstIndex(of:"\n") {
            let line = String(pending[..<end])
            pending.removeSubrange(...end)
            let prefix = "Save Garage running: http://127.0.0.1:"
            if line.hasPrefix(prefix), let port = UInt16(line.dropFirst(prefix.count)), port > 0 {
                origin = URL(string:"http://127.0.0.1:\(port)/")
                win.title = "Slotwave  ·  JB-PS5"
                view.load(URLRequest(url:sessionURL))
                return
            }
        }
    }
    var sessionURL: URL { URL(string:"?sg_token=" + token,relativeTo:origin!)!.absoluteURL }
    @objc func browser() { if origin != nil { NSWorkspace.shared.open(sessionURL) } }
    @objc func backups() {
        let dir = root.appendingPathComponent("jb-ps5/backups")
        do {
            try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
            NSWorkspace.shared.open(dir)
        } catch { alert(error.localizedDescription) }
    }
    @discardableResult func alert(_ text:String, _ accept:String="OK", cancel:Bool=false, field:NSTextField?=nil) -> Bool {
        let dialog = NSAlert()
        dialog.messageText = text
        dialog.addButton(withTitle:accept)
        if cancel { dialog.addButton(withTitle:"Cancel") }
        if let field = field { dialog.accessoryView = field; dialog.window.initialFirstResponder = field }
        return dialog.runModal() == .alertFirstButtonReturn
    }
    func fail(_ text:String) { stopping = true; alert(text); NSApp.terminate(nil) }
    func windowShouldClose(_ sender:NSWindow) -> Bool { NSApp.terminate(nil); return false }
    func applicationShouldTerminate(_ sender:NSApplication) -> NSApplication.TerminateReply {
        if stopping || !engine.isRunning { return .terminateNow }
        if origin != nil && !alert("Quit Slotwave? Finish any transfers and save your edits first.", "Quit", cancel:true) { return .terminateCancel }
        stopping = true
        return .terminateNow
    }
    func applicationWillTerminate(_ notification:Notification) {
        try? input.fileHandleForWriting.close()
    }
    func webView(_ v:WKWebView, runJavaScriptAlertPanelWithMessage message:String, initiatedByFrame frame:WKFrameInfo, completionHandler:@escaping ()->Void) {
        alert(message); completionHandler()
    }
    func webView(_ v:WKWebView, runJavaScriptConfirmPanelWithMessage message:String, initiatedByFrame frame:WKFrameInfo, completionHandler:@escaping (Bool)->Void) {
        completionHandler(alert(message,cancel:true))
    }
    func webView(_ v:WKWebView, runJavaScriptTextInputPanelWithPrompt prompt:String, defaultText:String?, initiatedByFrame frame:WKFrameInfo, completionHandler:@escaping (String?)->Void) {
        let field = NSTextField(frame:NSMakeRect(0,0,350,24))
        field.stringValue = defaultText ?? ""
        completionHandler(alert(prompt,cancel:true,field:field) ? field.stringValue : nil)
    }
    func webView(_ v:WKWebView, runOpenPanelWith parameters:WKOpenPanelParameters, initiatedByFrame frame:WKFrameInfo, completionHandler:@escaping ([URL]?)->Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.beginSheetModal(for:win) { result in completionHandler(result == .OK ? panel.urls : nil) }
    }
    func webView(_ v:WKWebView, decidePolicyFor action:WKNavigationAction, decisionHandler:@escaping (WKNavigationActionPolicy)->Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        if (url.scheme == "http" && url.host == "127.0.0.1" && url.port == origin?.port) || url.scheme == "blob" {
            decisionHandler(action.shouldPerformDownload ? .download : .allow)
        } else {
            decisionHandler(.cancel)
            if ["http","https"].contains(url.scheme) && action.navigationType == .linkActivated { NSWorkspace.shared.open(url) }
        }
    }
    func webView(_ v:WKWebView, decidePolicyFor response:WKNavigationResponse, decisionHandler:@escaping (WKNavigationResponsePolicy)->Void) {
        let header = (response.response as? HTTPURLResponse)?.value(forHTTPHeaderField:"Content-Disposition") ?? ""
        decisionHandler(!response.canShowMIMEType || header.lowercased().hasPrefix("attachment") ? .download : .allow)
    }
    func webView(_ v:WKWebView, navigationAction:WKNavigationAction, didBecome download:WKDownload) { download.delegate = self }
    func webView(_ v:WKWebView, navigationResponse:WKNavigationResponse, didBecome download:WKDownload) { download.delegate = self }
    func download(_ download:WKDownload, decideDestinationUsing response:URLResponse, suggestedFilename:String, completionHandler:@escaping (URL?)->Void) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = (suggestedFilename as NSString).lastPathComponent
        panel.beginSheetModal(for:win) { result in
            guard result == .OK, let destination = panel.url else { completionHandler(nil); return }
            let temp = destination.deletingLastPathComponent().appendingPathComponent(".slotwave-"+UUID().uuidString)
            self.downloads[ObjectIdentifier(download)] = (temp,destination)
            completionHandler(temp)
        }
    }
    func downloadDidFinish(_ download:WKDownload) {
        guard let (temp,dest) = downloads.removeValue(forKey:ObjectIdentifier(download)) else { return }
        do {
            if FileManager.default.fileExists(atPath:dest.path) { _ = try FileManager.default.replaceItemAt(dest,withItemAt:temp) }
            else { try FileManager.default.moveItem(at:temp,to:dest) }
        } catch { alert(error.localizedDescription) }
    }
    func download(_ download:WKDownload, didFailWithError error:Error, resumeData:Data?) {
        if let (temp,_) = downloads.removeValue(forKey:ObjectIdentifier(download)) {
            try? FileManager.default.removeItem(at:temp)
            alert(error.localizedDescription)
        }
    }
}
let app = NSApplication.shared
let delegate = Editor()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
