import AppKit

// Compose the launcher icon locally. Never write to the official app bundle.
guard let client = NSWorkspace.shared.urlForApplication(withBundleIdentifier:"com.openai.codex") else {
    fputs("请先安装 Codex。\n",stderr)
    exit(1)
}
let icon = NSImage(size:NSSize(width:1024,height:1024))
icon.lockFocus()
NSWorkspace.shared.icon(forFile:client.path).draw(in:NSRect(origin:.zero,size:icon.size))
let circle = NSBezierPath(ovalIn:NSRect(x:560,y:172,width:236,height:236))
NSGradient(starting:.systemBlue,ending:.systemIndigo)!.draw(in:circle,angle:-90)
NSColor.white.setStroke()
circle.lineWidth = 6
circle.stroke()
let plus = NSBezierPath()
plus.lineWidth = 32
plus.lineCapStyle = .round
plus.move(to:NSPoint(x:618,y:290))
plus.line(to:NSPoint(x:738,y:290))
plus.move(to:NSPoint(x:678,y:230))
plus.line(to:NSPoint(x:678,y:350))
plus.stroke()
icon.unlockFocus()
let rep = NSBitmapImageRep(data:icon.tiffRepresentation!)!
try rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
