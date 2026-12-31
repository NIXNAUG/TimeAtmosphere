// 画应用图标：海平线上的太阳。用法：icon <输出.png> <边长> [square]
import AppKit
let a = CommandLine.arguments, n = Int(a[2])!, s = CGFloat(n), square = a.count > 3
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func c(_ h: Int, _ o: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat(h >> 16) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: o) }
let box = square ? NSRect(x: 0, y: 0, width: s, height: s) : NSRect(x: s * 0.098, y: s * 0.098, width: s * 0.804, height: s * 0.804), w = box.width
NSBezierPath(roundedRect: box, xRadius: square ? 0 : w * 0.225, yRadius: square ? 0 : w * 0.225).addClip()
let hz = box.minY + w * 0.40
NSGradient(colors: [c(0xFFAE5E), c(0xEA6E58), c(0x84559A), c(0x26346F)])!.draw(in: NSRect(x: box.minX, y: hz, width: w, height: box.maxY - hz), angle: 90)
let r = w * 0.15
c(0xFFE9C8).setFill(); NSBezierPath(ovalIn: NSRect(x: box.midX - r, y: hz - r * 0.35, width: r * 2, height: r * 2)).fill()
NSGradient(colors: [c(0x102444), c(0x4A3F78)])!.draw(in: NSRect(x: box.minX, y: box.minY, width: w, height: hz - box.minY), angle: 90)
for i in 0..<5 { let k = CGFloat(i), l = w * (0.30 - 0.045 * k); c(0xFFD9A8, 0.9 - 0.14 * k).setFill()
    NSBezierPath(roundedRect: NSRect(x: box.midX - l / 2, y: hz - w * (0.055 + 0.065 * k), width: l, height: w * 0.018), xRadius: w * 0.009, yRadius: w * 0.009).fill() }
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
