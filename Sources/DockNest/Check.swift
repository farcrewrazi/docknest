import AppKit
func check() throws {
    let root=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer{try? fm.removeItem(at:root)}
    let s=Store(root:root)
    let apps=Item.scan()
    guard let a=apps.first(where:{$0.name=="Notes"}) else{throw Failure("Notes missing")}
    var g=Group(name:"Work ✨",apps:[a,a])
    precondition((try? Config(groups:[g,g]).validate())==nil)
    precondition((try? Config(groups:[Group(name:"../test")]).validate())==nil)
    var c=try s.save(Config(groups:[g]),old:Config())
    precondition(c.groups[0].apps.count==1)
    let alias=s.folder(g).appendingPathComponent(a.name)
    let resolved=try URL(resolvingAliasFileAt:alias)
    guard resolved.path==a.path,s.owns(alias,g) else{throw Failure("Alias mismatch")}
    let extra=s.folder(g).appendingPathComponent("mine.txt")
    try Data("keep".utf8).write(to:extra)
    g.name="New"
    for _ in 0..<7{c=try s.save(Config(groups:[g]),old:c)}
    let files=try fm.contentsOfDirectory(atPath:s.folder(g).path)
    guard files.filter({$0.hasPrefix(a.name)}).count==1,s.history.count==5 else{throw Failure("Repeat save: "+files.description)}
    _=try s.save(Config(),old:c)
    let left=try fm.contentsOfDirectory(atPath:s.folder(g).path)
    guard left.contains("mine.txt"),!left.contains(a.name) else{throw Failure("Cleanup: "+left.description)}
    print("Passed: catalog (\(apps.count)), validation, alias resolution, deduplication, rename, backups, ownership and cleanup")
}
