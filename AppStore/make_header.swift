import AppKit

// Composes App Store landscape artwork from the raw captures in AppStore/sources:
// tagline on the left, three phones fanned on the right, brand gradient. Two designs:
//   header/  — product-page header: 5244×2950, 3840×1646 (trophy shelf in front)
//   search/  — search results:      5244×2950, 3840×2560, 1920×1280 (home screen in front,
//              shorter text so it reads at the small size search results are shown at)
// Run: swift AppStore/make_header.swift

let base = "/Users/zebbykhairah/BreakAndBuild/AppStore"

let navy = NSColor(calibratedRed: 0.043, green: 0.075, blue: 0.157, alpha: 1)
let indigo = NSColor(calibratedRed: 0.106, green: 0.161, blue: 0.322, alpha: 1)
let mint = NSColor(calibratedRed: 0.29, green: 0.82, blue: 0.70, alpha: 1)
let muted = NSColor(calibratedWhite: 1, alpha: 0.68)

func cgImage(_ path: String) -> CGImage {
    guard let image = NSImage(contentsOfFile: path),
          let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        fatalError("missing \(path)")
    }
    return cg
}

let icon = cgImage("\(base)/../BreakAndBuild/Assets.xcassets/AppIcon.appiconset/AppIcon.png")

/// Draws a phone screenshot centred at `center`, rotated, with rounded corners and a shadow.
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

func text(_ string: String, size: CGFloat, weight: NSFont.Weight, color: NSColor) -> NSAttributedString {
    NSAttributedString(string: string, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color,
    ])
}

struct Design {
    let folder: String
    let sizes: [(Int, Int)]
    let front: String
    let back: (String, String)
    let centerX: CGFloat      // phone group centre, as a fraction of the width
    let subline: String?
}

let designs = [
    Design(folder: "header", sizes: [(5244, 2950), (3840, 1646)],
           front: "trophies", back: ("home", "break"), centerX: 0.69,
           subline: "Keep every win — even when you slip."),
    Design(folder: "search", sizes: [(5244, 2950), (3840, 2560), (1920, 1280)],
           front: "home", back: ("trophies", "build"), centerX: 0.70,
           subline: nil),
]

for design in designs {
let front = cgImage("\(base)/sources/\(design.front).png")
let back = [cgImage("\(base)/sources/\(design.back.0).png"), cgImage("\(base)/sources/\(design.back.1).png")]
for (W, H) in design.sizes {
    let w = CGFloat(W), h = CGFloat(H)
    let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!   // opaque: no alpha
    ctx.interpolationQuality = .high
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

    // Background: diagonal navy → indigo, with a soft mint glow behind the phones.
    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [navy.cgColor, indigo.cgColor] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: 0), options: [])
    let glowCenter = CGPoint(x: w * design.centerX, y: h * 0.5)
    let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: [mint.withAlphaComponent(0.28).cgColor, mint.withAlphaComponent(0).cgColor] as CFArray,
                          locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: glowCenter, startRadius: 0,
                           endCenter: glowCenter, endRadius: h * 0.62, options: [])

    // Phones: two behind (fanned out), trophies in front.
    let phoneH = min(h * 0.80, w * 0.50)
    let phoneW = phoneH * CGFloat(front.width) / CGFloat(front.height)
    let spread = phoneW * 0.66
    drawPhone(back[0], in: ctx, center: CGPoint(x: glowCenter.x - spread, y: h * 0.47), height: phoneH * 0.86, degrees: 7)
    drawPhone(back[1], in: ctx, center: CGPoint(x: glowCenter.x + spread, y: h * 0.47), height: phoneH * 0.86, degrees: -7)
    drawPhone(front, in: ctx, center: CGPoint(x: glowCenter.x, y: h * 0.5), height: phoneH, degrees: 0)

    // Text block, left side, vertically centred: icon + name, tagline, one supporting line.
    let left = w * 0.09
    let headline = min(h * 0.085, w * (design.subline == nil ? 0.042 : 0.04))
    let iconSize = headline * 1.15
    let sublineHeight = design.subline == nil ? 0 : headline * 0.5 + headline * 0.42
    let blockHeight = iconSize + headline * 0.55 + headline * 2.3 + sublineHeight
    var y = h / 2 + blockHeight / 2

    y -= iconSize
    let iconRect = CGRect(x: left, y: y, width: iconSize, height: iconSize)
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: iconRect, cornerWidth: iconSize * 0.225, cornerHeight: iconSize * 0.225, transform: nil))
    ctx.clip(); ctx.draw(icon, in: iconRect)
    ctx.restoreGState()
    text("Break & Build", size: headline * 0.5, weight: .semibold, color: .white)
        .draw(at: CGPoint(x: left + iconSize + headline * 0.35, y: y + iconSize / 2 - headline * 0.3))

    y -= headline * 0.55 + headline * 1.15
    text("Break the bad.", size: headline, weight: .bold, color: .white).draw(at: CGPoint(x: left, y: y))
    y -= headline * 1.15
    text("Build the good.", size: headline, weight: .bold, color: mint).draw(at: CGPoint(x: left, y: y))
    if let subline = design.subline {
        y -= headline * 0.5 + headline * 0.42
        text(subline, size: headline * 0.36, weight: .medium, color: muted).draw(at: CGPoint(x: left, y: y))
    }

    let dir = "\(base)/\(design.folder)"
    try! FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    let path = "\(dir)/\(design.folder)_\(W)x\(H).png"
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    CGImageDestinationFinalize(dest)
    print("wrote \(design.folder)/\(design.folder)_\(W)x\(H).png")
}
}
