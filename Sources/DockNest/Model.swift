import SwiftUI
let fm = FileManager.default
let ws = NSWorkspace.shared
struct Failure: LocalizedError {
    var errorDescription:String?
    init(_ message:String){errorDescription=message}
}
struct Item: Codable, Identifiable, Hashable {
    var id:String
    var name:String
    var path:String
    var url:URL { URL(fileURLWithPath:path) }
    init?(_ u:URL){
        guard u.pathExtension.lowercased()=="app", let b=Bundle(url:u),let key=b.bundleIdentifier, b.executableURL != nil else{return nil}
        id=key; name=u.deletingPathExtension().lastPathComponent; path=u.path
    }
    var available:Bool { fm.fileExists(atPath:path) && Item(url)?.id==id }
    func resolved()->Item {
        if available{return self}
        if let u=ws.urlForApplication(withBundleIdentifier:id),let a=Item(u),a.id==id{return a}
        return self
    }
    static func unique(_ items:[Item])->[Item]{
        var seen=Set<String>()
        return items.filter{seen.insert($0.id).inserted}
    }
    static func scan()->[Item]{
        var apps=[Item]()
        for path in ["/Applications","/System/Applications",NSHomeDirectory()+"/Applications"]{
            guard let e=fm.enumerator(at:URL(fileURLWithPath:path),includingPropertiesForKeys:nil,options:[.skipsHiddenFiles,.skipsPackageDescendants]) else{continue}
            for case let url as URL in e {
                if e.level>3 {e.skipDescendants();continue}
                if let app=Item(url){apps.append(app);e.skipDescendants()}
            }
        }
        return unique(apps).sorted{$0.name.localizedStandardCompare($1.name) == .orderedAscending}
    }
}
struct Group: Codable,Identifiable, Equatable {
    var id=UUID(), created=Date()
    var name:String
    var style="Mosaic",symbol="folder.fill",color="#426AE9"
    var art:Data?
    var motion: LaunchMotion?
    var apps=[Item]()
    enum Order: String, Codable, CaseIterable {
        case manual = "Manual", ascending = "Name A–Z", descending = "Name Z–A"
    }
    var order: Order?
    private(set) var manualIDs: [String]?

    mutating func arrange(_ mode: Order) {
        if let ids = manualIDs {
            let ranks = Dictionary(ids.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
            apps.sort { ranks[$0.id, default: Int.max] < ranks[$1.id, default: Int.max] }
        }
        order = mode
        manualIDs = mode == .manual ? nil : apps.map(\.id)
        if mode != .manual {
            apps.sort {
                $0.name.localizedStandardCompare($1.name) == (mode == .ascending ? .orderedAscending : .orderedDescending)
            }
        }
    }

    mutating func moveApp(_ source: String, to index: Int) -> Bool {
        guard (order ?? .manual) == .manual, apps.indices.contains(index),
              let from = apps.firstIndex(where: { $0.id == source }), from != index else { return false }
        let item = apps.remove(at: from)
        apps.insert(item, at: index)
        return true
    }
}
struct Config:Codable {
    var version=1
    var groups=[Group]()
    func validate() throws {
        guard version==1, Set(groups.map{$0.id}).count==groups.count else{throw Failure("Unsupported configuration.")}
        var names=Set<String>()
        for g in groups{
            guard !g.name.isEmpty,!g.name.hasPrefix("."),g.name.utf8.count<180,
                  g.name.rangeOfCharacter(from:CharacterSet(charactersIn:"/:").union(.controlCharacters))==nil,
                  names.insert(g.name.lowercased()).inserted else{throw Failure("Choose a unique folder name without / or : and no leading dot.")}
        }
    }
}
struct Store{
    let root:URL
    var folders:URL {root.appendingPathComponent("Categories")}
    var file:URL {root.appendingPathComponent("Configuration.json")}
    var backups:URL {root.appendingPathComponent("Backups")}
    func folder(_ g:Group)->URL {folders.appendingPathComponent(g.name)}
    let key="com.docknest.owner"
    func owns(_ u:URL,_ g:Group)->Bool{
        let bytes=Array(g.id.uuidString.utf8)
        var b=bytes.map{_ in UInt8(0)}
        return getxattr(u.path,key,&b,bytes.count,0,XATTR_NOFOLLOW)==bytes.count && b==bytes
    }
    func mark(_ u:URL,_ g:Group)throws{
        let b=Array(g.id.uuidString.utf8)
        guard setxattr(u.path,key,b,b.count,0,XATTR_NOFOLLOW)==0 else{throw Failure("Cannot mark "+u.path)}
    }
    func read(_ u:URL)throws->Config{
        let c=try JSONDecoder().decode(Config.self,from:Data(contentsOf:u))
        try c.validate();return c
    }
    var history:[URL]{
        ((try? fm.contentsOfDirectory(at:backups,includingPropertiesForKeys:nil)) ?? []).filter{$0.pathExtension=="json"}.sorted{$0.path>$1.path}
    }
    func save(_ input:Config,old:Config,repair:Bool=false)throws->Config{
        var c=input
        try c.validate()
        for dir in [folders,backups]{
            try fm.createDirectory(at:dir,withIntermediateDirectories:true)
            guard try dir.resourceValues(forKeys:[.isSymbolicLinkKey]).isSymbolicLink != true else{throw Failure("Unexpected symbolic link.")}
        }
        let previous = Dictionary(uniqueKeysWithValues:old.groups.map{($0.id,$0)})
        for i in c.groups.indices{
            if !repair && previous[c.groups[i].id] == c.groups[i] { continue }
            c.groups[i].apps=Item.unique(repair ? c.groups[i].apps.map{$0.resolved()} : c.groups[i].apps)
            if let mode = c.groups[i].order { c.groups[i].arrange(mode) }
            let g=c.groups[i],d=folder(g)
            if fm.fileExists(atPath:d.path) && !owns(d,g){throw Failure("Folder already exists. Choose another name for "+g.name)}
        }
        if fm.fileExists(atPath:file.path){
            try fm.copyItem(at:file,to:backups.appendingPathComponent("\(Date().timeIntervalSince1970).json"))
            for u in history.dropFirst(5){try? fm.removeItem(at:u)}
        }
        for g in c.groups{
            let before = previous[g.id]
            if !repair && before == g { continue }
            let d=folder(g)
            if let p=old.groups.first(where:{$0.id==g.id}),p.name != g.name,owns(folder(p),p){
                try fm.moveItem(at:folder(p),to:d)
            }
            let created = !fm.fileExists(atPath:d.path)
            if created {
                try fm.createDirectory(at:d,withIntermediateDirectories:false);try mark(d,g)
            }
            if created || repair || before?.apps != g.apps { try reconcile(g,d) }
            if !created && !repair && before?.artwork == g.artwork { continue }
            guard ws.setIcon(g.image,forFile:d.path,options:[]) else{throw Failure("Could not set the icon for "+g.name)}
        }
        try JSONEncoder().encode(c).write(to:file,options:.atomic)
        for g in old.groups where !c.groups.contains(where:{$0.id==g.id}) && owns(folder(g),g){
            let d=folder(g)
            var empty=g;empty.apps=[]
            try? reconcile(empty,d)
            ws.setIcon(nil,forFile:d.path,options:[])
            if rmdir(d.path) != 0 {removexattr(d.path,key,XATTR_NOFOLLOW)}
        }
        return c
    }
    func reconcile(_ g:Group,_ d:URL)throws{
        var stale=Set(try fm.contentsOfDirectory(at:d,includingPropertiesForKeys:nil).filter{owns($0,g) && (try? $0.resourceValues(forKeys:[.isAliasFileKey]).isAliasFile)==true})
        for a in g.apps where a.available{
            var n=1
            while true{
                let name=a.name+(n==1 ? "" : " (\(n))")
                let u=d.appendingPathComponent(name)
                if stale.contains(u),let target=try? URL(resolvingAliasFileAt:u,options:[.withoutUI,.withoutMounting]),target.standardizedFileURL.path==a.url.standardizedFileURL.path{
                    stale.remove(u);break
                }
                if !fm.fileExists(atPath:u.path){
                    let data=try a.url.bookmarkData(options:.suitableForBookmarkFile,includingResourceValuesForKeys:nil,relativeTo:nil)
                    try URL.writeBookmarkData(data,to:u);try mark(u,g);break
                }
                n+=1
            }
        }
        for u in stale{try fm.removeItem(at:u)}
    }
}
