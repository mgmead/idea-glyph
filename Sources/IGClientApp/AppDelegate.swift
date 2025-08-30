import AppKit
import Foundation
import IGCore
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var clipboardWatcher: ClipboardWatcher?
    private var fileWatcher: FileWatcher?
    private let store = DataStore()
    private let detector = GlyphDetector()
    private let context = AppContext()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        setupServices()
        requestAccessibilityIfNeeded()
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "tag", accessibilityDescription: "IG")
        }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "New Idea (Copy Glyph)", action: #selector(newIdea), keyEquivalent: "n"))
        menu.addItem(NSMenuItem(title: "Open Watch Folder", action: #selector(openWatchFolder), keyEquivalent: "w"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Open Database Folder", action: #selector(openDBFolder), keyEquivalent: "o"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Show Debug Info", action: #selector(showDebugInfo), keyEquivalent: "i"))
        menu.addItem(NSMenuItem(title: "Run Self-Test", action: #selector(runSelfTest), keyEquivalent: "t"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    private func setupServices() {
        store.setupIfNeeded()
        clipboardWatcher = ClipboardWatcher { [weak self] text in
            guard let self = self else { return }
            let matches = self.detector.findGlyphs(in: text)
            guard !matches.isEmpty else { return }
            let appInfo = self.context.frontmostAppInfo()
            for code in matches {
                self.store.recordSighting(glyphCode: code,
                                           sourceType: "clipboard",
                                           appId: appInfo.bundleId,
                                           appName: appInfo.name,
                                           url: appInfo.url,
                                           filePath: nil,
                                           windowTitle: appInfo.windowTitle)
            }
        }
        clipboardWatcher?.start()

        // Default watch folder in user's home
        let path = FileWatcher.defaultWatchFolder()
        fileWatcher = FileWatcher(path: path) { [weak self] event in
            guard let self = self else { return }
            switch event {
            case .file(let filePath, let contentsSample):
                let hay = (filePath + "\n" + (contentsSample ?? ""))
                let matches = self.detector.findGlyphs(in: hay)
                guard !matches.isEmpty else { return }
                let appInfo = self.context.frontmostAppInfo()
                for code in matches {
                    self.store.recordSighting(glyphCode: code,
                                               sourceType: "file",
                                               appId: appInfo.bundleId,
                                               appName: appInfo.name,
                                               url: nil,
                                               filePath: filePath,
                                               windowTitle: nil)
                }
            }
        }
        fileWatcher?.start()
    }

    @objc private func newIdea() {
        let alert = NSAlert()
        alert.messageText = "New Idea"
        alert.informativeText = "Enter a short description (optional):"
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        alert.accessoryView = field
        alert.addButton(withTitle: "Create")
        alert.addButton(withTitle: "Cancel")
        let resp = alert.runModal()
        guard resp == .alertFirstButtonReturn else { return }
        let title = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let glyph = Glyph.new()
        store.ensureIdeaAndGlyph(title: title.isEmpty ? nil : title, glyph: glyph)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(glyph.formatted, forType: .string)
        let created = NSAlert()
        created.messageText = "Glyph copied to clipboard"
        created.informativeText = glyph.formatted
        created.alertStyle = .informational
        created.runModal()
    }

    private func requestAccessibilityIfNeeded() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    @objc private func openDBFolder() {
        if let url = store.databaseFolderURL() {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }

    @objc private func openWatchFolder() {
        let url = FileWatcher.defaultWatchFolder()
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc private func showDebugInfo() {
        let accTrusted = AXIsProcessTrusted() ? "yes" : "no"
        let db = store.databaseFolderURL()?.path ?? "<none>"
        let watch = FileWatcher.defaultWatchFolder().path
        let stats = store.debugStats()
        let msg = "Accessibility: \(accTrusted)\nDB: \(db)\nWatch: \(watch)\nIdeas: \(stats.ideas)  Glyphs: \(stats.glyphs)  Sightings: \(stats.sightings)"
        let alert = NSAlert()
        alert.messageText = "IGClient Debug Info"
        alert.informativeText = msg
        alert.alertStyle = .informational
        alert.runModal()
    }

    @objc private func runSelfTest() {
        let glyph = Glyph.new()
        store.ensureIdeaAndGlyph(title: "Self Test", glyph: glyph)
        store.recordSighting(glyphCode: glyph.code,
                             sourceType: "selftest",
                             appId: "self",
                             appName: "IGClient",
                             url: nil,
                             filePath: nil,
                             windowTitle: "Self Test")
        // Drop a sidecar tag in watch folder
        let tagPath = FileWatcher.defaultWatchFolder().appendingPathComponent("selftest.ig.txt")
        try? glyph.formatted.data(using: .utf8)?.write(to: tagPath)
        let stats = store.debugStats()
        let alert = NSAlert()
        alert.messageText = "Self-Test Complete"
        alert.informativeText = "Created glyph: \(glyph.formatted)\nCounts → Ideas: \(stats.ideas), Glyphs: \(stats.glyphs), Sightings: \(stats.sightings)\nA sidecar was written to: \(tagPath.path)"
        alert.alertStyle = .informational
        alert.runModal()
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
