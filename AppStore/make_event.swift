import AppKit

// In-app event artwork for "New Year, New Streak" (see AppStore/EVENT.md).
// No text in the images: the App Store overlays the event name and description on the
// lower part of the media, so the phones sit high and the bottom stays quiet.
//   event/event_card_1920x1080.png     — event card (16:9)
//   event/event_details_1080x1920.png  — event details page (9:16)
// Run: swift AppStore/make_event.swift

let base = "/Users/zebbykhairah/BreakAndBuild/AppStore"

let navy = NSColor(calibratedRed: 0.043, green: 0.075, blue: 0.157, alpha: 1)
let indigo = NSColor(calibratedRed: 0.106, green: 0.161, blue: 0.322, alpha: 1)
let mint = NSColor(calibratedRed: 0.29, green: 0.82, blue: 0.70, alpha: 1)
let gold = NSColor(calibratedRed: 1.0, green: 0.83, blue: 0.44, alpha: 1)
let pink = NSColor(calibratedRed: 1.0, green: 0.42, blue: 0.52, alpha: 1)
let lavender = NSColor(calibratedRed: 0.70, green: 0.64, blue: 1.0, alpha: 1)

func cgImage(_ path: String) -> CGImage {
    guard let image = NSImage(contentsOfFile: path),
          let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("missing \(path)") }
    return cg
}

func drawPhone(_ image: CGImage, in ctx: CGContext, center: CGPoint, height: CGFloat, degrees: CGFloat) {
    let width = height * CGFloat(image.width) / CGFloat(image.height)
    let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
    let path = CGPath(roundedRect: rect, cornerWidth: width * 0.11, cornerHeight: width * 0.11, transform: nil)
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y)
    ctx.rotate(by: degrees * .pi / 180)
    ctx.setShadow(offset: CGSize(width: 0, height: -height * 0.015), blur: height * 0.05,
                  color: NSColor.black.withAlphaComponent(0.45).cgColor)
    ctx.addPath(path); ctx.setFillColor(NSColor.black.cgColor); ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.addPath(path); ctx.clip()
    ctx.draw(image, in: rect)
    ctx.restoreGState()
}

/// Deterministic pseudo-random numbers so the confetti is identical on every run.
struct Seeded { var state: UInt64
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 33) % 10_000) / 10_000
    }
}

func confetti(in ctx: CGContext, size: CGSize, count: Int, avoid: CGRect, seed: UInt64) {
    var rng = Seeded(state: seed)
    let colors = [gold, mint, pink, lavender, gold, NSColor.white]
    let unit = min(size.width, size.height)
    for _ in 0..<count {
        let p = CGPoint(x: rng.next() * size.width, y: size.height * (0.22 + rng.next() * 0.78))
        if avoid.contains(p) { _ = rng.next(); _ = rng.next(); _ = rng.next(); continue }
        let color = colors[Int(rng.next() * CGFloat(colors.count)) % colors.count]
        let s = unit * (0.008 + rng.next() * 0.016)
        let angle = rng.next() * .pi
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y); ctx.rotate(by: angle)
        ctx.setFillColor(color.withAlphaComponent(0.55 + rng.next() * 0.45).cgColor)
        if rng.next() < 0.45 {
            ctx.fillEllipse(in: CGRect(x: -s / 2, y: -s / 2, width: s, height: s))
        } else {
            ctx.addPath(CGPath(roundedRect: CGRect(x: -s, y: -s * 0.35, width: s * 2, height: s * 0.7),
                               cornerWidth: s * 0.3, cornerHeight: s * 0.3, transform: nil))
            ctx.fillPath()
        }
        ctx.restoreGState()
    }
}

let trophies = cgImage("\(base)/sources/trophies.png")
let home = cgImage("\(base)/sources/home.png")
let build = cgImage("\(base)/sources/build.png")

struct Layout { let name: String; let width: Int; let height: Int }

for layout in [Layout(name: "event_card", width: 1920, height: 1080),
               Layout(name: "event_details", width: 1080, height: 1920)] {
    let w = CGFloat(layout.width), h = CGFloat(layout.height)
    let ctx = CGContext(data: nil, width: layout.width, height: layout.height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!   // opaque
    ctx.interpolationQuality = .high

    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [navy.cgColor, indigo.cgColor] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: 0), options: [])

    let landscape = w > h
    // Phones sit high, so the App Store's text overlay at the bottom only covers their lower part.
    let frontH = landscape ? h * 0.98 : h * 0.66
    let frontW = frontH * CGFloat(trophies.width) / CGFloat(trophies.height)
    let center = CGPoint(x: w / 2, y: h - (landscape ? h * 0.05 : h * 0.07) - frontH / 2)

    let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: [gold.withAlphaComponent(0.30).cgColor, gold.withAlphaComponent(0).cgColor] as CFArray,
                          locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: center, startRadius: 0, endCenter: center,
                           endRadius: max(w, h) * 0.5, options: [])

    let phonesBox = CGRect(x: center.x - frontW * 1.3, y: center.y - frontH / 2, width: frontW * 2.6, height: frontH)
    confetti(in: ctx, size: CGSize(width: w, height: h), count: landscape ? 140 : 120, avoid: phonesBox, seed: 2027)

    let sideH = frontH * 0.86
    let spread = frontW * (landscape ? 0.78 : 0.62)
    drawPhone(home, in: ctx, center: CGPoint(x: center.x - spread, y: center.y - frontH * 0.05), height: sideH, degrees: 8)
    drawPhone(build, in: ctx, center: CGPoint(x: center.x + spread, y: center.y - frontH * 0.05), height: sideH, degrees: -8)
    drawPhone(trophies, in: ctx, center: center, height: frontH, degrees: 0)

    let dir = "\(base)/event"
    try! FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    let path = "\(dir)/\(layout.name)_\(layout.width)x\(layout.height).png"
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    CGImageDestinationFinalize(dest)
    print("wrote event/\(layout.name)_\(layout.width)x\(layout.height).png")
}
