import AppKit
func check() throws {
    let root=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer{try? fm.removeItem(at:root)}
    let s=Store(root:root)
    let apps=Item.scan()
    guard let a=apps.first(where:{$0.name=="Notes"}) else{throw Failure("Notes missing")}
    precondition(LauncherGrid.columnCount(8) == 3)
    let grid = AppGridLayout(width: 600, count: 8)
    precondition(grid.destination(grid.center(9)) == 7)
    precondition(grid.destination(CGPoint(x: -1, y: 40)) == nil)
    for source in 0..<8 {
        for target in 0..<8 {
            precondition(grid.destination(grid.center(target)) == target)
            let delta = CGSize(width: grid.center(target).x - grid.center(source).x,
                               height: grid.center(target).y - grid.center(source).y)
            precondition(grid.position(source, translation: delta) == grid.position(target, translation: nil))
            var expected = Array(0..<8)
            expected.insert(expected.remove(at: source), at: target)
            for index in 0..<8 where index != source {
                precondition(expected[grid.slot(index, from: source, to: target)] == index)
            }
        }
    }
    var fixtures = ["Zulu", "Alpha", "Beta"].map { name -> Item in
        var item = a
        item.id = name
        item.name = name
        return item
    }
    var layout = Group(name: "Layout", apps: Array(fixtures.prefix(2)))
    precondition(layout.moveApp("Alpha", to: 0))
    layout.arrange(.descending)
    precondition(layout.apps.map(\.name) == ["Zulu", "Alpha"])
    layout.apps.append(fixtures.removeLast())
    layout.arrange(.descending)
    precondition(layout.apps.map(\.name) == ["Zulu", "Beta", "Alpha"])
    layout.arrange(.ascending)
    let data = try JSONEncoder().encode(layout)
    layout = try JSONDecoder().decode(Group.self, from: data)
    precondition(layout.apps.map(\.name) == ["Alpha", "Beta", "Zulu"])
    layout.arrange(.manual)
    precondition(layout.apps.map(\.name) == ["Alpha", "Zulu", "Beta"])
    precondition(layout.moveApp("Alpha", to: 2))
    precondition(layout.apps.map(\.name) == ["Zulu", "Beta", "Alpha"])
    precondition(layout.moveApp("Alpha", to: 0))
    precondition(layout.apps.map(\.name) == ["Alpha", "Zulu", "Beta"])
    layout.arrange(.ascending)
    precondition(!layout.moveApp("Alpha", to: 2))
    var g=Group(name:"Work ✨",apps:[a,a])
    precondition((try? Config(groups:[g,g]).validate())==nil)
    precondition((try? Config(groups:[Group(name:"../test")]).validate())==nil)
    let input = Config(groups:[g])
    var result: Result<Config,Error>?
    DispatchQueue.global(qos:.userInitiated).async {
        let write = Result { try s.save(input,old:Config()) }
        DispatchQueue.main.async { result = write }
    }
    let deadline = Date().addingTimeInterval(15)
    while result == nil && Date() < deadline { RunLoop.main.run(until:Date().addingTimeInterval(0.02)) }
    guard let result else { throw Failure("Background save timed out") }
    var c = try result.get()
    precondition(c.groups[0].apps.count==1)
    let alias=s.folder(g).appendingPathComponent(a.name)
    let resolved=try URL(resolvingAliasFileAt:alias)
    guard resolved.path==a.path,s.owns(alias,g) else{throw Failure("Alias mismatch")}
    precondition(g.preview === g.preview)
    if CommandLine.arguments.count == 3 {
        // Reproduce Finder metadata observed on the installed 1.0.0 DMG helper.
        let source = root.appendingPathComponent("InstalledLauncher")
        try fm.copyItem(at: URL(fileURLWithPath: CommandLine.arguments[2]), to: source)
        var finderInfo = [UInt8](repeating: 0, count: 32)
        for i in 10...13 { finderInfo[i] = 0xff }
        guard setxattr(source.path, "com.apple.FinderInfo", finderInfo, finderInfo.count, 0, 0) == 0
        else { throw Failure("Cannot prepare FinderInfo fixture") }
        let shortcut = try s.export(g, executable: source)
        guard fm.isExecutableFile(atPath: shortcut.appendingPathComponent("Contents/MacOS/CategoryLauncher").path),
              getxattr(source.path, "com.apple.FinderInfo", nil, 0, 0, 0) == 32
        else { throw Failure("Launcher permissions or original metadata changed") }
        var animated = g
        animated.motion = .ripple
        let reused = try s.export(animated, executable:URL(fileURLWithPath:CommandLine.arguments[2]))
        guard shortcut.resolvingSymlinksInPath().path == reused.resolvingSymlinksInPath().path else { throw Failure(shortcut.path + " vs " + reused.path) }
        let icon = shortcut.appendingPathComponent("Contents/Resources/Category.icns")
        guard NSImage(contentsOf:icon) != nil,Bundle(url:shortcut)?.executableURL != nil else { throw Failure("Invalid shortcut") }
        let verify = Process()
        verify.executableURL = URL(fileURLWithPath:"/usr/bin/codesign")
        verify.arguments = ["--verify","--strict",shortcut.path]
        try verify.run()
        verify.waitUntilExit()
        precondition(verify.terminationStatus == 0)
    }
    try fm.removeItem(at:alias)
    var other = Group(name:"Other")
    other.motion = .ripple
    c = try s.save(Config(groups:[c.groups[0],other]),old:c)
    precondition(!fm.fileExists(atPath:alias.path))
    let legacy = try s.read(s.file)
    precondition(legacy.groups[0].motion == nil && legacy.groups[1].motion == .ripple)
    for effect in LaunchMotion.allCases {
        var changed = legacy
        changed.groups[0].motion = effect
        c = try s.save(changed,old:c)
        let loaded = try s.read(s.file)
        precondition(loaded.groups[0].motion == effect && loaded.groups[1].motion == .ripple)
    }
    c = try s.save(Config(groups:[g]),old:c,repair:true)
    precondition(fm.fileExists(atPath:alias.path))
    let extra=s.folder(g).appendingPathComponent("mine.txt")
    try Data("keep".utf8).write(to:extra)
    g.name="New"
    for _ in 0..<7{c=try s.save(Config(groups:[g]),old:c)}
    let files=try fm.contentsOfDirectory(atPath:s.folder(g).path)
    guard files.filter({$0.hasPrefix(a.name)}).count==1,s.history.count==5 else{throw Failure("Repeat save: "+files.description)}
    _=try s.save(Config(),old:c)
    let left=try fm.contentsOfDirectory(atPath:s.folder(g).path)
    guard left.contains("mine.txt"),!left.contains(a.name) else{throw Failure("Cleanup: "+left.description)}
    print("Passed: catalog (\(apps.count)), validation, app ordering, alias resolution, deduplication, rename, backups, ownership and cleanup")
}
