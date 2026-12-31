// 把方形的图标原图裁成 macOS 圆角图标。用法：icon <原图.png> <输出.png> <边长>
import AppKit
let a = CommandLine.arguments, n = Int(a[3])!, s = CGFloat(n), src = NSImage(contentsOfFile: a[1])!
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = ctx
ctx.imageInterpolation = .high
let box = NSRect(x: 0, y: 0, width: s, height: s).insetBy(dx: s * 0.098, dy: s * 0.098)
let shape = NSBezierPath(roundedRect: box, xRadius: box.width * 0.225, yRadius: box.width * 0.225)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.3); shadow.shadowBlurRadius = s * 0.02; shadow.shadowOffset = NSSize(width: 0, height: -s * 0.01)
shadow.set(); NSColor.black.setFill(); shape.fill()
NSGraphicsContext.restoreGraphicsState()
shape.addClip()
src.draw(in: box, from: .zero, operation: .sourceOver, fraction: 1)
if n >= 64 { NSColor.white.withAlphaComponent(0.16).setStroke(); shape.lineWidth = s * 0.006; shape.stroke() }   // 边缘一圈很淡的高光
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
