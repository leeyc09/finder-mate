// Draws the app icon: a folder with three colored tabs.  swift icon/Icon.swift  writes icon/FinderMate.icns and docs/icon.png
import AppKit

func rgb(_ h: Int, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a) }
func round(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r) }
func fill(_ p: NSBezierPath, _ top: NSColor, _ bottom: NSColor, shadow: CGFloat = 0, drop: CGFloat = 0) {
    if shadow > 0 {
        NSGraphicsContext.saveGraphicsState()
        let s = NSShadow(); s.shadowColor = NSColor.black.withAlphaComponent(shadow); s.shadowBlurRadius = drop * 2; s.shadowOffset = NSSize(width: 0, height: -drop); s.set()
        bottom.setFill(); p.fill(); NSGraphicsContext.restoreGraphicsState()
    }
    NSGradient(starting: top, ending: bottom)!.draw(in: p, angle: -90)
}
/// A light line along the upper edge only.
func shine(_ p: NSBezierPath, _ a: CGFloat, _ w: CGFloat) {
    NSGraphicsContext.saveGraphicsState(); p.addClip()
    let q = p.copy() as! NSBezierPath, move = AffineTransform(translationByX: 0, byY: -w); q.transform(using: move)
    let ring = NSBezierPath(rect: p.bounds.insetBy(dx: -50, dy: -50)); ring.append(q); ring.windingRule = .evenOdd
    NSColor.white.withAlphaComponent(a).setFill(); ring.fill(); NSGraphicsContext.restoreGraphicsState()
}
func draw() {       // on 1024 by 1024, the body 824 wide as Apple's template has it
    let body = round(100, 100, 824, 824, 186)
    fill(body, rgb(0x4B515C), rgb(0x1D2025), shadow: 0.35, drop: 12); shine(body, 0.22, 5)
    let back = round(220, 292, 584, 420, 56); fill(back, rgb(0xC58F35), rgb(0xA87424), shadow: 0.4, drop: 14)
    for (i, c) in [(0xFF7A70, 0xE8463D), (0x6FB4FF, 0x2F7FE6), (0x74E397, 0x2FB45A)].enumerated() {
        let t = round(252 + CGFloat(i) * 178, 560, 164, 228, 40); fill(t, rgb(c.0), rgb(c.1), shadow: 0.28, drop: 8); shine(t, 0.4, 6)
    }
    let front = round(196, 236, 632, 408, 64); fill(front, rgb(0xFFD98C), rgb(0xE2A63F), shadow: 0.42, drop: 16); shine(front, 0.6, 7)
}
func image(_ px: Int) -> Data {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!.retagging(with: .sRGB)!
    NSGraphicsContext.saveGraphicsState(); let c = NSGraphicsContext(bitmapImageRep: r)!; NSGraphicsContext.current = c
    c.cgContext.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024); c.imageInterpolation = .high
    // shadows do not follow the scale, so small sizes are made from the large one
    if px == 1024 { draw() } else { big.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024)) }
    NSGraphicsContext.restoreGraphicsState(); return r.representation(using: .png, properties: [:])!
}
let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent(), set = FileManager.default.temporaryDirectory.appendingPathComponent("FinderMate-\(getpid()).iconset")
let large = image(1024), big = NSImage(data: large)!
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for s in [16, 32, 128, 256, 512] { try image(s).write(to: set.appendingPathComponent("icon_\(s)x\(s).png")); try (s == 512 ? large : image(s * 2)).write(to: set.appendingPathComponent("icon_\(s)x\(s)@2x.png")) }
let p = try Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"), arguments: ["-c", "icns", set.path, "-o", here.appendingPathComponent("FinderMate.icns").path]); p.waitUntilExit()
try image(256).write(to: here.appendingPathComponent("../docs/icon.png")); try FileManager.default.removeItem(at: set); exit(p.terminationStatus)
