import SwiftUI

private struct LibraryFile: Decodable {
    struct Category: Decodable {
        let id: UUID
        let name: String
        let apps: [LaunchItem]
        let motion: LaunchMotion?
    }
    let groups: [Category]
}

private class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { NSApp.terminate(nil) }
}

@main
class Launcher: NSObject, NSApplicationDelegate {
    private var panel: Panel?
    static func main() {
        let app = NSApplication.shared
        let delegate = Launcher()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let root = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0]
        let file = root.appendingPathComponent("DockNest/Configuration.json")
        let id = Bundle.main.object(forInfoDictionaryKey:"CategoryID") as? String
        guard let data = try? Data(contentsOf:file),
              let library = try? JSONDecoder().decode(LibraryFile.self,from:data),
              let group = library.groups.first(where:{ $0.id.uuidString == id }) else {
            let alert = NSAlert()
            alert.messageText = "Category unavailable"
            alert.informativeText = "Open DockNest to check your categories."
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        let grid = LauncherGrid(name:group.name,items:group.apps,motion:group.motion ?? .spring,preview:false) {
            NSApp.terminate(nil)
        }
        let point = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where:{$0.frame.contains(point)}) ?? NSScreen.main
        let bounds = (screen?.visibleFrame ?? NSRect(x:0,y:0,width:800,height:600)).insetBy(dx:12,dy:12)
        let size = grid.size
        let x = min(max(point.x-size.width/2,bounds.minX),bounds.maxX-size.width)
        let y = min(max(point.y-size.height/2,bounds.minY),bounds.maxY-size.height)
        let panel = Panel(contentRect:NSRect(origin:NSPoint(x:x,y:y),size:size),styleMask:.borderless,backing:.buffered,defer:false)
        self.panel = panel
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.contentView = NSHostingView(rootView:grid)
        NSApp.activate(ignoringOtherApps:true)
        panel.makeKeyAndOrderFront(nil)
    }
    func applicationDidResignActive(_ notification: Notification) {
        if panel != nil { NSApp.terminate(nil) }
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        if flag && panel != nil { sender.terminate(nil) }
        return false
    }
}
