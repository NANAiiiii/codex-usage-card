import AppKit

typealias Tile = [String:Any]
let client = "com.openai.codex"
let launcher = "local.codex.companion.launcher"
let dock = "com.apple.dock" as CFString
let key = "persistent-apps" as CFString
guard CommandLine.arguments.count == 2 else { exit(2) }
let mode = CommandLine.arguments[1]
let launcherURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Applications/Codex 增强.app", isDirectory:true)
let enhanced: Tile = ["tile-type":"file-tile","tile-data":[
    "bundle-identifier":launcher,"file-label":"Codex 增强","file-type":41,
    "file-data":["_CFURLString":launcherURL.absoluteString,"_CFURLStringType":15] as Tile
] as Tile]
let original = URL(fileURLWithPath:CommandLine.arguments[0]).deletingLastPathComponent()
    .appendingPathComponent("original.plist")

@Sendable func id(_ tile: Tile) -> String {
    (tile["tile-data"] as? Tile)?["bundle-identifier"] as? String ?? ""
}
@Sendable func ours(_ tile: Tile) -> Bool { [client,launcher].contains(id(tile)) }

@Sendable func layout(_ items: [Tile], _ running: Bool, _ restore: Bool, _ official: Tile) -> [Tile]? {
    guard let index = items.firstIndex(where:ours) else { return nil }
    let goal = restore ? [client,launcher] : [running ? client : launcher]
    if items.filter(ours).map(id) == goal { return nil }
    var result = items.filter { !ours($0) }
    result.insert(contentsOf:[official,enhanced].filter { goal.contains(id($0)) },at:index)
    return result
}

if mode == "test" {
    let left: Tile = ["tile-data":["bundle-identifier":"left"]]
    let right: Tile = ["tile-data":["bundle-identifier":"right"]]
    let official: Tile = ["tile-data":["bundle-identifier":client]]
    let initial = [left,official,enhanced,right]
    let active = layout(initial,true,false,official)!
    precondition(active.map(id) == ["left",client,"right"])
    precondition(layout(active,true,false,official) == nil)
    let idle = layout(active,false,false,official)!
    precondition(idle.map(id) == ["left",launcher,"right"])
    precondition(layout(idle,false,false,official) == nil)
    precondition(layout(idle,true,false,official)!.map(id) == active.map(id))
    precondition(layout(idle,false,true,official)!.map(id) == initial.map(id))
    precondition(layout(active,true,true,official)!.map(id) == initial.map(id))
    precondition(layout([left,right],true,false,official) == nil)
    print("8 checks passed")
    exit(0)
}

if mode == "save" {
    guard let items = CFPreferencesCopyAppValue(key,dock) as? [Tile],
          let tile = items.first(where: { id($0) == client }) else {
        fputs("请先将官方 Codex 固定到 Dock。\n",stderr)
        exit(2)
    }
    let bytes = try PropertyListSerialization.data(fromPropertyList:tile,format:.binary,options:0)
    try bytes.write(to:original,options:.atomic)
    exit(0)
}
let data = try Data(contentsOf:original)
guard let official = try PropertyListSerialization.propertyList(from:data,format:nil) as? Tile,
      id(official) == client else { exit(2) }

func sync() {
    CFPreferencesAppSynchronize(dock)
    let running = NSRunningApplication.runningApplications(withBundleIdentifier:client).contains { !$0.isTerminated }
    guard let old = CFPreferencesCopyAppValue(key,dock) as? [Tile] else { exit(3) }
    let next = layout(old,running,mode != "watch",official) ?? old
    let items = mode == "remove" ? next.filter { id($0) != launcher } : next
    guard old.map(id) != items.map(id) else { return }
    CFPreferencesSetAppValue(key,items as CFArray,dock)
    guard CFPreferencesAppSynchronize(dock) else { exit(3) }
    // Reload only after the desired tile changes. Never terminate the client.
    let refresh = Process()
    refresh.executableURL = URL(fileURLWithPath:"/usr/bin/killall")
    refresh.arguments = ["-u",NSUserName(),"Dock"]
    do { try refresh.run(); refresh.waitUntilExit() }
    catch { NSLog("Dock refresh failed: %@",error.localizedDescription) }
    NSLog("Dock slot: %@",items.filter(ours).map(id).joined(separator:", "))
}
if mode == "dual" || mode == "remove" { sync(); exit(0) }
guard mode == "watch" else {exit(4)}
let observerApp = NSApplication.shared
observerApp.setActivationPolicy(.prohibited)
let center = NSWorkspace.shared.notificationCenter
var scheduled: DispatchWorkItem?
for name in [NSWorkspace.didLaunchApplicationNotification,NSWorkspace.didTerminateApplicationNotification] {
    center.addObserver(forName:name,object:nil,queue:.main) { event in
        guard let app = event.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.bundleIdentifier == client else { return }
        scheduled?.cancel()
        let task = DispatchWorkItem { sync() }
        scheduled = task
        DispatchQueue.main.asyncAfter(deadline:.now() + (name == NSWorkspace.didTerminateApplicationNotification ? 3 : 0.4),execute:task)
    }
}
sync()
observerApp.run()
