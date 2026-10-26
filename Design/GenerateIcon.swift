import AppKit
let size = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
let teal = NSColor(calibratedRed: 0.10, green: 0.30, blue: 0.72, alpha: 1)
let cream = NSColor(calibratedRed: 1, green: 1, blue: 1, alpha: 1)
let orange = NSColor(calibratedRed: 1.0, green: 0.70, blue: 0.40, alpha: 1)
NSGradient(starting: NSColor(calibratedRed: 0.28, green: 0.53, blue: 0.94, alpha: 1), ending: teal)!.draw(in: NSBezierPath(rect: NSRect(x: 0,y: 0,width: 1024,height: 1024)), angle: -90)
func ellipse(_ rect: NSRect, _ color: NSColor) { color.setFill(); NSBezierPath(ovalIn: rect).fill() }
func line(_ start: NSPoint, _ end: NSPoint, _ width: CGFloat, _ color: NSColor) {
    let path = NSBezierPath(); path.move(to: start); path.line(to: end); path.lineWidth = width; path.lineCapStyle = .round; color.setStroke(); path.stroke()
}
ellipse(NSRect(x: 372,y: 650,width: 280,height: 280), orange)
for angle in [30.0,60,90,120,150] {
    let a = angle * .pi / 180
    line(NSPoint(x:512+cos(a)*175,y:790+sin(a)*175), NSPoint(x:512+cos(a)*210,y:790+sin(a)*210), 18, orange)
}
ellipse(NSRect(x: 186,y: 142,width: 652,height: 652), teal.withAlphaComponent(0.35))
ellipse(NSRect(x: 186,y: 168,width: 652,height: 652), cream)
for i in 0..<12 {
    let a = Double(i) * .pi / 6
    line(NSPoint(x:512+sin(a)*267,y:494+cos(a)*267), NSPoint(x:512+sin(a)*243,y:494+cos(a)*243), 13, teal.withAlphaComponent(0.60))
}
line(NSPoint(x:512,y:494), NSPoint(x:512,y:675), 34, teal)
line(NSPoint(x:512,y:494), NSPoint(x:638,y:421), 34, teal)
ellipse(NSRect(x:488,y:470,width:48,height:48), orange)
image.unlockFocus()
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
