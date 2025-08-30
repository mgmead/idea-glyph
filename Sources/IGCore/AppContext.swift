import AppKit
import Foundation
import ApplicationServices

public struct AppInfo {
    public let name: String
    public let bundleId: String
    public let windowTitle: String?
    public let url: String?
}

public final class AppContext {
    public init() {}

    public func frontmostAppInfo() -> AppInfo {
        let ws = NSWorkspace.shared
        let app = ws.frontmostApplication
        let name = app?.localizedName ?? "Unknown"
        let bundle = app?.bundleIdentifier ?? ""
        let title = frontWindowTitle(of: app)
        let url = activeBrowserURLIfAvailable(app: app)
        return AppInfo(name: name, bundleId: bundle, windowTitle: title, url: url)
    }

    private func frontWindowTitle(of app: NSRunningApplication?) -> String? {
        guard let pid = app?.processIdentifier else { return nil }
        let appRef = AXUIElementCreateApplication(pid)
        var value: AnyObject?
        if AXUIElementCopyAttributeValue(appRef, kAXFocusedWindowAttribute as CFString, &value) == .success, let window = value {
            var title: AnyObject?
            if AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &title) == .success {
                return title as? String
            }
        }
        return nil
    }

    private func activeBrowserURLIfAvailable(app: NSRunningApplication?) -> String? {
        // Best-effort: read the title; some browsers include URL. For robust capture, add a browser extension later.
        return nil
    }
}

