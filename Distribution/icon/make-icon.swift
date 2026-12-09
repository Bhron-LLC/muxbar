// Draws muxbar's app icon and writes Distribution/icon/AppIcon.icns.
// Run from the repo root: swift Distribution/icon/make-icon.swift
//
// A dark rounded square holding a terminal window split into three panes, with a
// green status bar along the bottom (tmux's signature look) and a ">_" prompt.

import AppKit

let outDir = URL(fileURLWithPath: "Distribution/icon")

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255,
            green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: a)
}

func drawIcon(_ s: CGFloat) -> NSImage {
    NSImage(size: NSSize(width: s, height: s), flipped: true) { _ in
        let u = s / 1024  // design on a 1024 grid
        func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect {
            NSRect(x: x * u, y: y * u, width: w * u, height: h * u)
        }

        // Body: Apple's 824pt rounded square on the 1024 canvas, with a soft drop shadow.
        let body = NSBezierPath(roundedRect: r(100, 100, 824, 824), xRadius: 185 * u, yRadius: 185 * u)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = rgb(0x000000, 0.45)
        shadow.shadowBlurRadius = 28 * u
        shadow.shadowOffset = NSSize(width: 0, height: -12 * u)
        shadow.set()
        rgb(0x111827).setFill()
        body.fill()
        NSGraphicsContext.restoreGraphicsState()

        NSGraphicsContext.saveGraphicsState()
        body.addClip()
        NSGradient(colors: [rgb(0x26324a), rgb(0x0d1320)])!.draw(in: body, angle: 90)
        // Faint top highlight.
        NSGradient(colors: [rgb(0xffffff, 0.10), rgb(0xffffff, 0)])!
            .draw(in: NSBezierPath(rect: r(100, 100, 824, 300)), angle: 90)
        NSGraphicsContext.restoreGraphicsState()

        // Terminal window.
        let win = r(196, 214, 632, 596)
        let winPath = NSBezierPath(roundedRect: win, xRadius: 54 * u, yRadius: 54 * u)
        rgb(0x0a0f1a).setFill()
        winPath.fill()
        rgb(0xffffff, 0.14).setStroke()
        winPath.lineWidth = 5 * u
        winPath.stroke()

        // Title bar dots.
        for (i, c) in [0xff5f57, 0xfebc2e, 0x28c840].enumerated() {
            rgb(UInt32(c)).setFill()
            NSBezierPath(ovalIn: r(240 + CGFloat(i) * 52, 250, 30, 30)).fill()
        }

        // Pane dividers: one vertical, one horizontal on the right.
        rgb(0x3b4a66).setFill()
        NSBezierPath(rect: r(536, 312, 6, 410)).fill()
        NSBezierPath(rect: r(542, 514, 286, 6)).fill()

        // Left pane: ">_" prompt.
        let mono = NSFont.monospacedSystemFont(ofSize: 150 * u, weight: .bold)
        let prompt = NSAttributedString(string: ">_", attributes: [
            .font: mono, .foregroundColor: rgb(0x34d399)])
        prompt.draw(at: NSPoint(x: 246 * u, y: 420 * u))

        // Right panes: a few "output" lines.
        func lines(_ y0: CGFloat, _ widths: [CGFloat]) {
            for (i, w) in widths.enumerated() {
                rgb(0x9fb0cc, 0.55).setFill()
                NSBezierPath(roundedRect: r(578, y0 + CGFloat(i) * 46, w, 18), xRadius: 9 * u, yRadius: 9 * u).fill()
            }
        }
        lines(354, [200, 150, 176])
        lines(560, [170, 210, 120])

        // tmux status bar: green, flush with the window's rounded bottom.
        NSGraphicsContext.saveGraphicsState()
        winPath.addClip()
        rgb(0x22c55e).setFill()
        NSBezierPath(rect: r(196, 722, 632, 88)).fill()
        NSGraphicsContext.restoreGraphicsState()
        // Window tabs on the status bar.
        rgb(0x052e16).setFill()
        NSBezierPath(roundedRect: r(236, 748, 96, 36), xRadius: 10 * u, yRadius: 10 * u).fill()
        rgb(0x052e16, 0.45).setFill()
        NSBezierPath(roundedRect: r(348, 748, 96, 36), xRadius: 10 * u, yRadius: 10 * u).fill()
        NSBezierPath(roundedRect: r(460, 748, 96, 36), xRadius: 10 * u, yRadius: 10 * u).fill()
        return true
    }
}

func png(_ image: NSImage, _ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: px, height: px)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try png(drawIcon(CGFloat(px)), px).write(to: iconset.appendingPathComponent(name))
    }
}
try png(drawIcon(1024), 1024).write(to: outDir.appendingPathComponent("AppIcon-1024.png"))

let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", outDir.appendingPathComponent("AppIcon.icns").path]
try p.run(); p.waitUntilExit()
print(p.terminationStatus == 0 ? "wrote Distribution/icon/AppIcon.icns" : "iconutil failed")
