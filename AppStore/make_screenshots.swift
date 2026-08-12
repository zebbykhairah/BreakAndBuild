import AppKit

// Composes App Store marketing screenshots (6.9" = 1320×2868) from raw simulator
// captures in AppStore/sources, framing each on the brand gradient with a caption.
// Run: swift AppStore/make_screenshots.swift

let base = "/Users/zebbykhairah/BreakAndBuild/AppStore"
let canvas = NSSize(width: 1320, height: 2868)

struct Shot {
    let source: String
    let line1: String
    let line2: String
    let accent: NSColor
    let output: String
}

let navyTop = NSColor(calibratedRed: 0.043, green: 0.075, blue: 0.157, alpha: 1)
let indigoBottom = NSColor(calibratedRed: 0.106, green: 0.161, blue: 0.322, alpha: 1)
let mint = NSColor(calibratedRed: 0.29, green: 0.82, blue: 0.70, alpha: 1)
let orange = NSColor(calibratedRed: 1.0, green: 0.62, blue: 0.24, alpha: 1)
let pink = NSColor(calibratedRed: 1.0, green: 0.42, blue: 0.52, alpha: 1)

let shots: [Shot] = [
    .init(source: "sources/home.png", line1: "Break the bad.", line2: "Build the good.",
          accent: mint, output: "screenshots/01_home.png"),
    .init(source: "sources/build.png", line1: "Show up daily.", line2: "Watch streaks grow.",
          accent: orange, output: "screenshots/02_build.png"),
    .init(source: "sources/break.png", line1: "Slipped?", line2: "You don't start from zero.",
          accent: pink, output: "screenshots/03_break.png"),
]

func caption(_ line1: String, _ line2: String, accent: NSColor) -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    paragraph.lineSpacing = 6

    let result = NSMutableAttributedString()
    result.append(NSAttributedString(string: line1 + "\n", attributes: [
        .font: NSFont.systemFont(ofSize: 100, weight: .bold),
        .foregroundColor: NSColor.white,
        .paragraphStyle: paragraph,
    ]))
    result.append(NSAttributedString(string: line2, attributes: [
        .font: NSFont.systemFont(ofSize: 100, weight: .bold),
        .foregroundColor: accent,
        .paragraphStyle: paragraph,
    ]))
    return result
}

for shot in shots {
    guard let screenshot = NSImage(contentsOfFile: "\(base)/\(shot.source)") else {
        print("!! missing \(shot.source)"); continue
    }

    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(canvas.width), pixelsHigh: Int(canvas.height),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext

    // Background gradient
    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [navyTop.cgColor, indigoBottom.cgColor] as CFArray,
                              locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: canvas.height),
                           end: .zero, options: [])

    // Screenshot: scaled to width 1040, rounded corners, soft shadow.
    let targetWidth: CGFloat = 1040
    let scale = targetWidth / screenshot.size.width
    let targetHeight = screenshot.size.height * scale
    let imageRect = NSRect(x: (canvas.width - targetWidth) / 2, y: 110,
                           width: targetWidth, height: targetHeight)
    let radius: CGFloat = 66

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.4)
    shadow.shadowBlurRadius = 46
    shadow.shadowOffset = NSSize(width: 0, height: -20)
    shadow.set()
    NSColor.black.setFill()
    NSBezierPath(roundedRect: imageRect, xRadius: radius, yRadius: radius).fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: imageRect, xRadius: radius, yRadius: radius).addClip()
    screenshot.draw(in: imageRect, from: .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()

    // Caption above the screenshot.
    let captionRect = NSRect(x: 90, y: imageRect.maxY + 40,
                             width: canvas.width - 180, height: canvas.height - imageRect.maxY - 120)
    caption(shot.line1, shot.line2, accent: shot.accent).draw(in: captionRect)

    NSGraphicsContext.restoreGraphicsState()

    let out = "\(base)/\(shot.output)"
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
    print("wrote \(shot.output)")
}
