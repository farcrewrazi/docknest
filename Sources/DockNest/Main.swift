import SwiftUI
@main struct Nest:App{
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    init(){
        if CommandLine.arguments.contains("--check"){
            do{try check();exit(0)}catch{print(error);exit(1)}
        }
        if CommandLine.arguments.contains("--art"){
            let im=Group(name:"App",style:"Symbol",symbol:"square.stack.3d.up.fill").image
            try! NSBitmapImageRep(data:im.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"art.png"))
            exit(0)
        }
    }
    var body:some Scene{Window("DockNest",id:"main"){Home()}.defaultSize(width:980,height:680)}
}

class AppDelegate: NSObject, NSApplicationDelegate {
    static var library: Library?
    static var quitting = false
    func applicationShouldTerminate(_ sender:NSApplication)->NSApplication.TerminateReply {
        guard Self.library?.saving == true else { return .terminateNow }
        Self.quitting = true
        return .terminateLater
    }
    static func finishQuit() {
        if quitting {
            quitting = false
            NSApp.reply(toApplicationShouldTerminate:library?.problem == nil)
        }
    }
}
