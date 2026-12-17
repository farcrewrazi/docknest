import SwiftUI
import UniformTypeIdentifiers

class Library:ObservableObject{
    @Published var config=Config()
    @Published var apps=[Item]()
    @Published var selection:String?="home"
    @Published var editing:Group?
    @Published var guide:Group?
    @Published var deleting:Group?
    @Published var welcome=false; @Published var settings=false; @Published var scanning=false
    @Published var problem:String?
    @Published var status="Ready"
    let store=Store(root:fm.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("DockNest"))
    var current:Group?{config.groups.first{$0.id.uuidString==selection}}
    var catalog:[Item]{Item.unique(apps+config.groups.flatMap{$0.apps})}
    init(){
        if fm.fileExists(atPath:store.file.path){
            do{config=try store.read(store.file)}catch{problem=error.localizedDescription}
        }else{welcome=true}
        AppDelegate.library = self
        scan()
    }
    func scan(){
        scanning=true
        DispatchQueue.global(qos:.userInitiated).async{
            let result=Item.scan()
            DispatchQueue.main.async{self.apps=result;self.scanning=false}
        }
    }
    @Published var saving = false
    private var pending = [(Config,Bool)]()
    private var saved: Config?
    @discardableResult func commit(_ groups:[Group], repair:Bool=false)->Bool{
        let next = Config(groups:groups)
        do { try next.validate() } catch { problem=error.localizedDescription;return false }
        if saved == nil { saved = config }
        config = next
        pending.append((next,repair))
        if !saving { saving=true;status="Saving…";writeNext() }
        return true
    }
    private func writeNext(){
        guard let old = saved, let (next,repair) = pending.first else {
            saving=false
            AppDelegate.finishQuit()
            return
        }
        let storage = store
        DispatchQueue.global(qos:.userInitiated).async {
            let result = Result { try storage.save(next,old:old,repair:repair) }
            DispatchQueue.main.async {
                self.pending.removeFirst()
                switch result {
                case .success(let written):
                    self.saved = written
                    if self.pending.isEmpty {
                        if repair { self.config = written }
                        self.status = repair ? "Repair complete" : "Saved locally"
                    }
                case .failure(let error):
                    self.pending.removeAll()
                    self.config = old
                    self.problem = "Unsaved changes reverted. " + error.localizedDescription
                    self.status = "Save failed"
                    if self.current == nil { self.selection="home" }
                }
                self.writeNext()
            }
        }
    }
    func update(_ group:Group){
        var g = group
        if let mode = g.order { g.arrange(mode) }
        var all=config.groups
        if let i=all.firstIndex(where:{$0.id==g.id}){all[i]=g}else{all.append(g)}
        if commit(all){selection=g.id.uuidString;editing=nil}
    }
    func add(_ items:[Item],to group:Group){
        guard var g=config.groups.first(where:{$0.id==group.id}) else{return}
        guard !items.isEmpty else{problem="Select application bundles (.app).";return}
        let incoming = Item.unique(items)
        let replacements = Dictionary(uniqueKeysWithValues: incoming.map { ($0.id, $0) })
        g.apps = Item.unique(g.apps.map { replacements[$0.id] ?? $0 } + incoming)
        update(g)
    }
    func choose(_ g:Group){
        let p=NSOpenPanel();p.allowedContentTypes=[.applicationBundle];p.allowsMultipleSelection=true
        p.directoryURL=URL(fileURLWithPath:"/Applications")
        if p.runModal() == .OK{add(p.urls.compactMap(Item.init),to:g)}
    }
    func duplicate(_ g:Group){
        var copy=g;copy.id=UUID();copy.created=Date();copy.name+=" Copy";editing=copy
    }
    func fresh(){
        editing=Group(name:"",style:UserDefaults.standard.string(forKey:"style") ?? "Mosaic")
    }
}
extension View{
    func problems(_ m:Library)->some View{
        alert("DockNest",isPresented:Binding(get:{m.problem != nil},set:{if !$0{m.problem=nil}})){
            Button("OK"){m.problem=nil}
        }message:{Text(m.problem ?? "")}
    }
    func acceptsApps(_ g:Group,_ m:Library)->some View{
        onDrop(of:[UTType.fileURL],isTargeted:nil){ providers in
            let batch = DispatchGroup()
            var items = [Int:Item]()
            for (index,p) in providers.enumerated() {
                batch.enter()
                p.loadObject(ofClass:NSURL.self){obj,_ in
                    let item = (obj as? URL).flatMap(Item.init)
                    DispatchQueue.main.async {
                        items[index] = item
                        batch.leave()
                    }
                }
            }
            batch.notify(queue:.main){ m.add(items.keys.sorted().compactMap{items[$0]},to:g) }
            return true
        }
    }
}
struct Badge:View{
    let group:Group
    var size:CGFloat=54
    var body:some View{Image(nsImage:group.preview).resizable().scaledToFit().frame(width:size,height:size).accessibilityHidden(true)}
}
struct Editor:View{
    @ObservedObject var m:Library
    @State var g:Group
    @State var query=""
    @State private var previewing = false
    let symbols="folder.fill briefcase.fill hammer.fill paintpalette.fill terminal.fill gamecontroller.fill film.fill music.note headphones photo.fill camera.fill pencil ruler.fill globe network bubble.left.fill heart.fill star.fill bolt.fill graduationcap.fill book.fill doc.fill chart.bar.fill cart.fill wrench.fill gearshape.fill tray.fill paperplane.fill lock.fill cloud.fill envelope.fill calendar clock.fill house.fill display cpu laptopcomputer swift leaf.fill flame.fill sun.max.fill moon.fill sparkles person.2.fill banknote.fill".components(separatedBy:" ")
    var body:some View{
        VStack(spacing:18){
            Badge(group:g,size:110).shadow(color:.black.opacity(0.12),radius:6,y:4)
            TextField("Category name",text:$g.name).font(.title2).multilineTextAlignment(.center)
            HStack {
                Picker("Animation",selection:Binding(get:{g.motion ?? .spring},set:{g.motion=$0})) {
                    ForEach(LaunchMotion.allCases,id:\.self){Text($0.rawValue).tag($0)}
                }
                Button("Preview"){previewing=true}
                    .popover(isPresented:$previewing) {
                        LauncherGrid(name:g.name.isEmpty ? "Preview" : g.name,
                            items:(g.apps.isEmpty ? Array(m.apps.prefix(6)) : g.apps).map{LaunchItem(id:$0.id,name:$0.name,path:$0.path)},
                            motion:g.motion ?? .spring,preview:true){previewing=false}
                    }
            }
            Text("Animation applies to this category’s app shortcut.").font(.caption).foregroundStyle(.secondary)
            Picker("Icon",selection:$g.style){ForEach(["Mosaic","Symbol","Custom"],id:\.self){Text($0)}}.pickerStyle(.segmented)
            if g.style=="Custom"{
                Button("Choose PNG or ICNS…"){
                    let p=NSOpenPanel();p.allowedContentTypes=[.png,.icns]
                    if p.runModal() == .OK,let u=p.url,let data=try? Data(contentsOf:u),NSImage(data:data) != nil{g.art=data}
                }
            }else{
                HStack{
                    ForEach(["#426AE9","#8C56DA","#E14B70","#F08D29","#20A279","#138BAD","#344057"],id:\.self){hex in
                        Button{g.color=hex}label:{Circle().fill(Color(nsColor:NSColor(hex:hex))).frame(width:25,height:25).overlay{if g.color==hex{Image(systemName:"checkmark").foregroundColor(.white)}}}.buttonStyle(.plain).accessibilityLabel(hex)
                    }
                    ColorPicker("Tint",selection:Binding(get:{Color(nsColor:NSColor(hex:g.color))},set:{g.color=NSColor($0).hex}),supportsOpacity:false)
                }
                if g.style=="Symbol"{
                    TextField("Search symbols",text:$query)
                    ScrollView{LazyVGrid(columns:[GridItem(.adaptive(minimum:38))]){
                        ForEach(symbols.filter{query.isEmpty || $0.localizedCaseInsensitiveContains(query)},id:\.self){s in
                            Button{g.symbol=s}label:{Image(systemName:s).frame(width:32,height:26).background(g.symbol==s ? Color.accentColor.opacity(0.3):.clear,in:RoundedRectangle(cornerRadius:6))}.buttonStyle(.plain).help(s)
                        }
                    }}.frame(height:150)
                }else{Text("The first four apps appear on your folder.").foregroundStyle(.secondary)}
            }
            HStack{Button("Cancel"){m.editing=nil}.keyboardShortcut(.cancelAction);Spacer()
                Button("Save Category"){g.name=g.name.trimmingCharacters(in:.whitespacesAndNewlines);m.update(g)}.keyboardShortcut(.defaultAction).disabled(g.name.isEmpty || (g.style=="Custom" && g.art==nil))
            }
        }.padding(30).frame(width:430).problems(m)
    }
}
