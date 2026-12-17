import SwiftUI
struct Welcome:View{
    @ObservedObject var m:Library
    let names=["Work","Creative","Development","Communication","Entertainment","Utilities"]
    let matches=["Notes|Mail|Calendar|Reminders|Pages|Numbers|Keynote|Microsoft Word|Microsoft Excel","Photos|Preview|Freeform|GarageBand|Figma|Canva","Terminal|Xcode|Visual Studio Code|Codex|Script Editor","Messages|FaceTime|Slack|WhatsApp|Zoom","TV|Music|Podcasts|Books|Spotify","Calculator|Disk Utility|Activity Monitor|System Settings"]
    @State var chosen=Set(0..<6)
    func starter(_ i:Int)->Group{
        let a=m.apps.filter{matches[i].components(separatedBy:"|").contains($0.name)}
        return Group(name:names[i],color:["#426AE9","#8C56DA","#344057","#20A279","#E14B70","#F08D29"][i],apps:a)
    }
    var body:some View{
        VStack(alignment:.leading,spacing:14){
            HStack{Badge(group:Group(name:"Nest",style:"Symbol",symbol:"square.stack.3d.up.fill"),size:70);Text("Welcome to DockNest").font(.largeTitle.bold())}
            Text("Choose starter folders for this Mac. Each holds shortcuts to your apps. You decide which folders go in the Dock.")
            if m.scanning{ProgressView()}else{
                ForEach(0..<6,id:\.self){i in
                    let g=starter(i)
                    Toggle(isOn:Binding(get:{chosen.contains(i)},set:{if $0{chosen.insert(i)}else{chosen.remove(i)}})){
                        HStack{Badge(group:g,size:44);VStack(alignment:.leading){Text(g.name).bold();Text(g.apps.map{$0.name}.joined(separator:", ")).lineLimit(1).foregroundStyle(.secondary)}}
                    }.disabled(g.apps.isEmpty)
                }
            }
            HStack{
                Button("Start Empty"){if m.commit([]){m.welcome=false}}
                Spacer()
                Button("Create Selected"){if m.commit(chosen.sorted().map(starter).filter{!$0.apps.isEmpty}){m.welcome=false}}.disabled(m.scanning).keyboardShortcut(.defaultAction)
            }
        }.frame(width:480).padding(28).interactiveDismissDisabled().problems(m)
    }
}
struct Guide:View{
    @State private var exporting = false
    @State private var shortcut:URL?
    @State private var native = false
    private func createShortcut(){
        guard !exporting && shortcut == nil else { return }
        let executable = Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/CategoryLauncher")
        let storage = m.store
        exporting = true
        DispatchQueue.global(qos:.userInitiated).async {
            let result = Result { try storage.export(g,executable:executable) }
            DispatchQueue.main.async {
                exporting = false
                do {
                    let url = try result.get()
                    shortcut = url

                } catch { m.problem = error.localizedDescription }
            }
        }
    }
    @ObservedObject var m:Library
    let g:Group
    var body:some View{
        VStack(spacing:18){
            Text("Add \(g.name) to the Dock").font(.title.bold())
            Text("Animated grid · " + (g.motion ?? .spring).rawValue).foregroundStyle(.secondary)
            if let shortcut {
                Badge(group:g,size:108)
                    .onDrag { NSItemProvider(object:shortcut as NSURL) }
                    .help("Drag " + shortcut.lastPathComponent + " between Dock apps")
                Text(shortcut.lastPathComponent).font(.headline)
                Text("Drag this icon between apps on the Finder side of the Dock divider. If you see a fan near Trash, that’s a separate folder pin.")
                    .multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
                HStack {
                    Button("Test Launcher") {
                        if !ws.open(shortcut) { m.problem = "Could not open the launcher." }
                    }
                    Button("Show App in Finder") { ws.activateFileViewerSelecting([shortcut]) }.primaryAction()
                }
            } else if exporting {
                ProgressView("Preparing animated shortcut…")
            } else {
                Button("Retry"){createShortcut()}
            }
            Divider()
            DisclosureGroup("Native folder stack (no custom animation)",isExpanded:$native) {
                Button("Show Folder in Finder"){ws.activateFileViewerSelecting([m.store.folder(g)])}.padding(.top,8)
            }
            Button("Done"){m.guide=nil}.keyboardShortcut(.defaultAction)
        }.padding(30).frame(width:455).onAppear{createShortcut()}.problems(m)
    }
}
struct Preferences:View{
    @ObservedObject var m:Library
    @AppStorage("appearance") var appearance="System"
    @AppStorage("style") var style="Mosaic"
    @State var restore:URL?
    @State var clean=false
    var body:some View{
        VStack(alignment:.leading,spacing:18){
            Text("Settings").font(.title.bold())
            LoginSetting()
            Picker("Appearance",selection:$appearance){ForEach(["System","Light","Dark"],id:\.self){Text($0)}}.pickerStyle(.segmented)
            Picker("Default icon",selection:$style){Text("Mosaic").tag("Mosaic");Text("Symbol").tag("Symbol")}.pickerStyle(.segmented)
            Divider()
            Text("Maintenance").font(.headline)
            HStack{
                Button("Rescan Apps"){m.scan()}.disabled(m.scanning)
                Button("Repair Aliases"){m.commit(m.config.groups,repair:true)}
                Menu("Restore Backup"){
                    ForEach(m.store.history,id:\.self){u in
                        Button(Date(timeIntervalSince1970:Double(u.deletingPathExtension().lastPathComponent) ?? 0).formatted(date:.abbreviated,time:.standard)){restore=u}
                    }
                }.disabled(m.store.history.isEmpty)
            }
            Text(m.status).foregroundStyle(.secondary)
            Text("Backups cover the last five saved changes. After restoring removed folders, drag them back into the Dock.").fixedSize(horizontal:false,vertical:true)
            HStack{Button("Remove All Categories…",role:.destructive){clean=true};Spacer();Button("Done"){m.settings=false}.keyboardShortcut(.defaultAction)}
        }.padding(26).frame(width:500)
        .alert("Remove all categories?",isPresented:$clean){
            Button("Remove",role:.destructive){if m.commit([]){m.selection="home"}}
            Button("Cancel",role:.cancel){}
        }message:{Text("Only generated aliases and folder icons will be removed. Remove the shortcuts from your Dock manually.")}
        .alert("Replace current categories?",isPresented:Binding(get:{restore != nil},set:{if !$0{restore=nil}}),presenting:restore){u in
            Button("Restore"){do{if m.commit(try m.store.read(u).groups,repair:true){m.selection="home"}}catch{m.problem=error.localizedDescription}}
            Button("Cancel",role:.cancel){}
        }.problems(m)
    }
}
