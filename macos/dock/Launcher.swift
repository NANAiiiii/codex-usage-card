import AppKit
import Security

let id = "com.openai.codex"
let app = NSApplication.shared
let ws = NSWorkspace.shared
let mode = CommandLine.arguments.dropFirst().first ?? ""
let args = ["--remote-debugging-address=127.0.0.1", "--remote-debugging-port=39222"]
func alert(_ message: String, confirm: Bool = false) -> Bool {
    let box = NSAlert()
    box.messageText = "Codex 增强"
    box.informativeText = message
    box.addButton(withTitle: confirm ? "保留当前窗口" : "好")
    if confirm { box.addButton(withTitle: "已保存，正常退出并重开") }
    app.activate(ignoringOtherApps: true)
    return box.runModal() == .alertSecondButtonReturn
}
func fail(_ message: String) -> Never {
    if mode.hasPrefix("--") { fputs(message + "\n", stderr) }
    else { _ = alert(message) }
    exit(1)
}
let running = NSRunningApplication.runningApplications(withBundleIdentifier:id)
guard running.count <= 1 else { fail("检测到多个客户端，保持原状。") }
let defaultURL = URL(fileURLWithPath:"/Applications/ChatGPT.app")
guard let url = running.first?.bundleURL ?? (Bundle(url:defaultURL)?.bundleIdentifier == id ? defaultURL : ws.urlForApplication(withBundleIdentifier:id)),
      let bundle = Bundle(url:url), bundle.bundleIdentifier == id else { fail("未找到 Codex，请检查更新后的应用位置。") }
var code: SecStaticCode?
var requirement: SecRequirement?
let rule = "anchor apple generic and identifier \"com.openai.codex\" and certificate leaf[subject.OU] = \"2DC432GLL2\""
guard SecStaticCodeCreateWithPath(url as CFURL, [], &code) == 0,
      SecRequirementCreateWithString(rule as CFString, [], &requirement) == 0,
      SecStaticCodeCheckValidity(code!, SecCSFlags(rawValue:kSecCSDoNotValidateResources), requirement) == 0
else { fail("无法确认客户端身份，已停止增强启动。") }
let version = bundle.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "unknown"
@Sendable func listener() -> String {
    let p = Process(), pipe = Pipe()
    p.executableURL = URL(fileURLWithPath:"/usr/sbin/lsof")
    p.arguments = ["-nP","-iTCP:39222","-sTCP:LISTEN","-Fpn"]
    p.standardOutput = pipe
    do { try p.run() } catch { fail(error.localizedDescription) }
    return String(decoding:pipe.fileHandleForReading.readDataToEndOfFile(), as:UTF8.self)
}
func owns(_ pid: pid_t) -> Bool {
    var match = false
    for field in listener().split(separator:"\n") {
        if field.first == "p" { match = field == "p\(pid)" }
        if match && field == "n127.0.0.1:39222" { return true }
    }
    return false
}
if mode == "--check" {
    print(url.path)
    print(version)
    print(running.first.map { owns($0.processIdentifier) ? "connected" : "no-port" } ?? "offline")
    exit(0)
}
func waitUntil(_ seconds: Double, _ test: () -> Bool) -> Bool {
    let end = Date().addingTimeInterval(seconds)
    repeat {
        if test() { return true }
        RunLoop.current.run(until:Date().addingTimeInterval(0.4))
    } while Date() < end
    return test()
}
if let client = running.first {
    if waitUntil(2, { owns(client.processIdentifier) }) {
        ws.openApplication(at:url,configuration:.init()) { _,error in
            if let e = error { fail(e.localizedDescription) }
            exit(0)
        }
        RunLoop.main.run()
        exit(0)
    }
    if !listener().isEmpty { fail("本机 39222 端口已占用，未重启客户端。") }
    guard alert("当前客户端尚未开启增强连接。重开会中断任务，请先保存工作。", confirm:true) else { exit(0) }
    guard client.terminate(), waitUntil(20, { client.isTerminated }) else { fail("客户端未退出，已取消重开。") }
}
guard NSRunningApplication.runningApplications(withBundleIdentifier:id).isEmpty, listener().isEmpty else {
    fail("客户端或端口已被占用，未重复启动。")
}
let config = NSWorkspace.OpenConfiguration()
config.arguments = args
ws.openApplication(at:url,configuration:config) { client,error in
    guard let client = client else { fail(error?.localizedDescription ?? "启动失败") }
    guard waitUntil(30, { owns(client.processIdentifier) }) else {
        fail("客户端已打开，但增强连接未就绪。已保留窗口，请检查客户端版本和日志。")
    }
    exit(0)
}
RunLoop.main.run()
