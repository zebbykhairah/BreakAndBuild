import AppKit
import ImageIO
import UniformTypeIdentifiers

// Regenerates the 1024×1024 app icon as an OPAQUE PNG (no alpha channel — the App
// Store rejects an app icon that carries one, even if fully opaque).
// It draws into a normal bitmap, then re-renders through a no-alpha CG context to
// strip the channel. Run: swift AppStore/make_icon.swift

let size = 1024
let out = "/Users/zebbykhairah/BreakAndBuild/BreakAndBuild/Assets.xcassets/AppIcon.appiconset/AppIcon.png"

// 1. Draw the artwork into a standard (alpha-capable) bitmap.
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

let bgColors = [
    NSColor(calibratedRed: 0.043, green: 0.075, blue: 0.157, alpha: 1).cgColor,
    NSColor(calibratedRed: 0.106, green: 0.161, blue: 0.322, alpha: 1).cgColor,
] as CFArray
let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 1])!
ctx.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: CGFloat(size)), options: [])

let heights: [CGFloat] = [225, 320, 445, 605]
let barW: CGFloat = 130
let gap: CGFloat = 54
let totalW = barW * 4 + gap * 3
var x = (CGFloat(size) - totalW) / 2
let baseY: CGFloat = 205

let barColors: [NSColor] = [
    NSColor(calibratedRed: 0.078, green: 0.722, blue: 0.651, alpha: 0.32),
    NSColor(calibratedRed: 0.078, green: 0.722, blue: 0.651, alpha: 0.52),
    NSColor(calibratedRed: 0.078, green: 0.722, blue: 0.651, alpha: 0.78),
    NSColor(calibratedRed: 0.290, green: 0.937, blue: 0.769, alpha: 1.0),
]
for (i, h) in heights.enumerated() {
    let r = NSRect(x: x, y: baseY, width: barW, height: h)
    let p = NSBezierPath(roundedRect: r, xRadius: barW / 2, yRadius: barW / 2)
    barColors[i].setFill()
    p.fill()
    x += barW + gap
}

let dotR: CGFloat = 34
let lastCenterX = (CGFloat(size) - totalW) / 2 + barW * 3 + gap * 3 + barW / 2
let dotRect = NSRect(x: lastCenterX - dotR, y: baseY + heights[3] + 52, width: dotR * 2, height: dotR * 2)
NSColor(calibratedRed: 1.0, green: 0.83, blue: 0.44, alpha: 1.0).setFill()
NSBezierPath(ovalIn: dotRect).fill()

NSGraphicsContext.restoreGraphicsState()

// 2. Flatten: redraw into a no-alpha (noneSkipLast) context to drop the channel.
guard let drawn = rep.cgImage else { fatalError("no cgImage") }
let space = CGColorSpaceCreateDeviceRGB()
let flatCtx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8,
    bytesPerRow: size * 4, space: space,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
)!
flatCtx.draw(drawn, in: CGRect(x: 0, y: 0, width: size, height: size))
let flat = flatCtx.makeImage()!

// 3. Write PNG (RGB, no alpha).
let dest = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil
)!
CGImageDestinationAddImage(dest, flat, nil)
CGImageDestinationFinalize(dest)
print("wrote \(out)")
