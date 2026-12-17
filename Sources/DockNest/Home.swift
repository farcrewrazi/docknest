import SwiftUI

struct Home:View{
    @StateObject var m=Library()
    @AppStorage("appearance") var appearance="System"
    @State var search=""
    @State var picked=Set<String>()
    var body:some View{
        NavigationSplitView{
            List(selection:$m.selection){
                Label("Overview",systemImage:"square.grid.2x2").tag("home")
                Label("All Apps",systemImage:"app.dashed").tag("apps")
                Section("Categories"){
                    ForEach(m.config.groups){g in
                        HStack{Badge(group:g,size:24);Text(g.name);Spacer();Text("\(g.apps.count)").foregroundStyle(.secondary)}
                            .tag(g.id.uuidString).acceptsApps(g,m).contextMenu{actions(g)}
                    }
                }
            }.navigationSplitViewColumnWidth(min:175,ideal:210,max:310)
            Divider()
            Button{m.fresh()}label:{Label("New Category",systemImage:"plus.circle")}.keyboardShortcut("n").buttonStyle(.plain).padding()
        }detail:{
            VStack(alignment:.leading,spacing:18){
                if let g=m.current{category(g)}
                else if m.selection=="apps"{library}
                else{overview}
                Divider()
                HStack{Image(systemName:"internaldrive");Text(m.status);Spacer();LoginSetting(automatic:true);Button("Settings…"){m.settings=true}.keyboardShortcut(",")}.font(.callout).foregroundStyle(.secondary)
            }.padding(24)
        }
        .frame(minWidth:820,minHeight:550)
        .preferredColorScheme(appearance=="System" ? nil : appearance=="Dark" ? .dark:.light)
        .onChange(of:m.selection){_ in search="";picked=[]}
        .sheet(item:$m.editing){Editor(m:m,g:$0)}
        .sheet(item:$m.guide){Guide(m:m,g:$0)}
        .sheet(isPresented:$m.welcome){Welcome(m:m)}
        .sheet(isPresented:$m.settings){Preferences(m:m)}
        .alert("Remove category?",isPresented:Binding(get:{m.deleting != nil},set:{if !$0{m.deleting=nil}}),presenting:m.deleting){g in
            Button("Remove",role:.destructive){if m.commit(m.config.groups.filter{$0.id != g.id}){m.selection="home"}}
            Button("Cancel",role:.cancel){}
        }message:{g in Text("Remove \(g.name) and its generated aliases. Your apps stay in place. Drag its Dock shortcut out of the Dock to finish.")}
        .problems(m)
    }
    @ViewBuilder func actions(_ g:Group)->some View{
        Button("Edit Category…"){m.editing=g}
        Button("Duplicate…"){m.duplicate(g)}
        Button("Show in Finder"){ws.activateFileViewerSelecting([m.store.folder(g)])}
        Divider()
        Button("Delete…",role:.destructive){m.deleting=g}
    }
    var overview:some View{
        VStack(alignment:.leading,spacing:18){
            Text("Your Dock").font(.largeTitle.bold())
            Text("Drag apps into a category, then choose Add to Dock for an app shortcut or folder.").foregroundStyle(.secondary)
            ScrollView{
                LazyVGrid(columns:[GridItem(.adaptive(minimum:175),spacing:14)],spacing:14){
                    ForEach(m.config.groups){g in
                        VStack(spacing:8){
                            Button{m.selection=g.id.uuidString}label:{
                                VStack{Badge(group:g,size:84);Text(g.name).font(.headline);Text("\(g.apps.count) apps").foregroundStyle(.secondary)}
                            }.buttonStyle(.plain)
                            Button("Add to Dock…"){m.guide=g}.disabled(m.saving)
                        }.frame(maxWidth:.infinity,minHeight:190).background(.regularMaterial,in:RoundedRectangle(cornerRadius:18)).acceptsApps(g,m).contextMenu{actions(g)}
                    }
                    Button{m.fresh()}label:{Label("New Category",systemImage:"plus").frame(maxWidth:.infinity,minHeight:188).overlay(RoundedRectangle(cornerRadius:18).strokeBorder(.secondary,style:StrokeStyle(dash:[5])))}.buttonStyle(.plain)
                }
            }
        }
    }
    func category(_ g:Group)->some View{
        VStack(alignment:.leading,spacing:16){
            HStack{
                Button { m.guide=g } label: { Badge(group:g,size:80) }.buttonStyle(.plain).disabled(m.saving).help("Prepare animated Dock shortcut")
                VStack(alignment:.leading){Text(g.name).font(.largeTitle.bold());Text("\(g.apps.count) apps").foregroundStyle(.secondary)}
                Spacer()
                Button("Add to Dock…"){m.guide=g}.disabled(m.saving).primaryAction()
                Menu("Manage"){actions(g)}.fixedSize()
            }
            HStack{TextField("Search this category",text:$search);Button("Add Apps…"){m.choose(g)}}
            if g.apps.isEmpty{
                Button("Choose apps or drop them here"){m.choose(g)}.frame(maxWidth:.infinity,maxHeight:.infinity).background(.thinMaterial,in:RoundedRectangle(cornerRadius:18))
            }else{
                ScrollView{LazyVGrid(columns:[GridItem(.adaptive(minimum:110))],spacing:20){
                    ForEach(filtered(g.apps)){a in
                        VStack{
                            Button{if a.available{ws.open(a.url)}else{m.problem="App unavailable. Reconnect its drive or use Repair in Settings."}}label:{
                                VStack{Image(nsImage:appIcon(a.path)).resizable().frame(width:64,height:64);Text(a.name).lineLimit(2)}
                            }.buttonStyle(.plain)
                            AvailabilityLabel(item:a)
                            Button("Remove"){var copy=g;copy.apps.removeAll{$0.id==a.id};m.update(copy)}.buttonStyle(.link).font(.caption).accessibilityLabel("Remove "+a.name)
                        }.help(a.path)
                    }
                }}
            }
        }.acceptsApps(g,m)
    }
    func filtered(_ a:[Item])->[Item]{a.filter{search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)}}
    var library:some View{
        VStack(alignment:.leading,spacing:14){
            HStack{Text("All Apps").font(.largeTitle.bold());Spacer();Button("Rescan"){m.scan()}}
            TextField("Find an app",text:$search)
            List(filtered(m.catalog),selection:$picked){a in
                HStack{Image(nsImage:appIcon(a.path)).resizable().frame(width:32,height:32);Text(a.name);Spacer();Text(a.path).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary).font(.caption)}
                    .onDrag{NSItemProvider(object:a.url as NSURL)}
            }
            HStack{Text("Select multiple apps with ⌘ or ⇧.");Spacer()
                Menu("Add Selected (\(picked.count))"){
                    ForEach(m.config.groups){g in Button(g.name){m.add(m.catalog.filter{picked.contains($0.id)},to:g)}}
                    Button("New Category…"){m.editing=Group(name:"",apps:m.catalog.filter{picked.contains($0.id)})}
                }.disabled(picked.isEmpty).fixedSize()
            }
        }
    }
}
extension View{
    @ViewBuilder func primaryAction()->some View{
        if #available(macOS 26,*){self.buttonStyle(.glassProminent)}
        else{self.buttonStyle(.borderedProminent)}
    }
}

private struct AvailabilityLabel: View {
    let item: Item
    @State private var missing = false
    var body: some View {
        Text("Missing").foregroundStyle(.orange)
            .frame(height:missing ? nil : 0).clipped().accessibilityHidden(!missing)
            .task(id:item) {
                let app = item
                let available = await Task.detached(priority:.utility) { app.available }.value
                if !Task.isCancelled { missing = !available }
            }
    }
}
