import AppKit
import CoreGraphics

// Time to Pray app icon, Apple-style: light / dark / tinted (iOS 18)
// usage: swift tools/make-icon.swift JustPray/Assets.xcassets/AppIcon.appiconset

let S: CGFloat = 1024
let C = CGPoint(x: S / 2, y: S / 2)

enum Variant { case light, dark, tinted }

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: a)
}
func gradient(_ colors: [CGColor], _ locs: [CGFloat]? = nil) -> CGGradient {
    CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: colors as CFArray, locations: locs)!
}

/// 4-point star (sparkle) centred at p
func sparkle(_ p: CGPoint, _ r: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let w = r * 0.26
    path.move(to: CGPoint(x: p.x, y: p.y - r))
    path.addQuadCurve(to: CGPoint(x: p.x + r, y: p.y), control: CGPoint(x: p.x + w, y: p.y - w))
    path.addQuadCurve(to: CGPoint(x: p.x, y: p.y + r), control: CGPoint(x: p.x + w, y: p.y + w))
    path.addQuadCurve(to: CGPoint(x: p.x - r, y: p.y), control: CGPoint(x: p.x - w, y: p.y + w))
    path.addQuadCurve(to: CGPoint(x: p.x, y: p.y - r), control: CGPoint(x: p.x - w, y: p.y - w))
    path.closeSubpath()
    return path
}

func render(_ v: Variant, to url: URL) {
    let opaque = v == .light
    let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: opaque ? CGImageAlphaInfo.noneSkipLast.rawValue
                                           : CGImageAlphaInfo.premultipliedLast.rawValue)!
    // top-left origin
    ctx.translateBy(x: 0, y: S); ctx.scaleBy(x: 1, y: -1)
    let full = CGRect(x: 0, y: 0, width: S, height: S)

    // 1. background
    switch v {
    case .light:
        ctx.drawLinearGradient(gradient([rgb(0x22A877), rgb(0x007A50), rgb(0x004238)], [0, 0.45, 1]),
                               start: CGPoint(x: S * 0.3, y: 0), end: CGPoint(x: S * 0.7, y: S),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        // soft glow behind the moon for depth
        ctx.drawRadialGradient(gradient([rgb(0xFFFFFF, 0.10), rgb(0xFFFFFF, 0)]),
                               startCenter: CGPoint(x: C.x, y: C.y - 20), startRadius: 0,
                               endCenter: CGPoint(x: C.x, y: C.y - 20), endRadius: 430, options: [])
    case .dark:
        ctx.clear(full)
        ctx.drawRadialGradient(gradient([rgb(0x34D293, 0.12), rgb(0x34D293, 0)]),
                               startCenter: C, startRadius: 0, endCenter: C, endRadius: 440, options: [])
    case .tinted:
        ctx.clear(full)
    }

    // 2. tick ring (clock + compass): prayer time and Qibla direction
    let tickColor: (Bool) -> CGColor = { major in
        switch v {
        case .light: rgb(0xFFFFFF, major ? 0.45 : 0.22)
        case .dark: rgb(0x34D293, major ? 0.55 : 0.28)
        case .tinted: rgb(0xFFFFFF, major ? 0.55 : 0.28)
        }
    }
    let outer: CGFloat = 392
    ctx.setLineCap(.round)
    for i in 0..<60 where i != 0 {
        let major = i % 5 == 0
        let a = CGFloat(i) / 60 * 2 * .pi - .pi / 2
        let len: CGFloat = major ? 34 : 16
        ctx.setStrokeColor(tickColor(major))
        ctx.setLineWidth(major ? 9 : 5)
        ctx.move(to: CGPoint(x: C.x + cos(a) * outer, y: C.y + sin(a) * outer))
        ctx.addLine(to: CGPoint(x: C.x + cos(a) * (outer - len), y: C.y + sin(a) * (outer - len)))
        ctx.strokePath()
    }
    // pointer at the top (Qibla needle)
    let tri = CGMutablePath()
    tri.move(to: CGPoint(x: C.x, y: C.y - outer - 6))
    tri.addLine(to: CGPoint(x: C.x + 24, y: C.y - outer + 36))
    tri.addLine(to: CGPoint(x: C.x - 24, y: C.y - outer + 36))
    tri.closeSubpath()
    ctx.addPath(tri)
    ctx.setFillColor(v == .dark ? rgb(0x34D293) : rgb(0xFFFFFF))
    ctx.fillPath()

    // 3. crescent: outer circle minus offset inner circle (clip so the cut-out never draws)
    let glyphShift = CGPoint(x: 26, y: 0)   // crescent's mass sits left; nudge right to centre it optically
    let oc = CGPoint(x: C.x + glyphShift.x, y: C.y)
    let oR: CGFloat = 236
    let ic = CGPoint(x: oc.x + 112, y: oc.y - 64)
    let iR: CGFloat = 204
    let moon = CGPath(ellipseIn: CGRect(x: oc.x - oR, y: oc.y - oR, width: oR * 2, height: oR * 2), transform: nil)
    let cut = CGPath(ellipseIn: CGRect(x: ic.x - iR, y: ic.y - iR, width: iR * 2, height: iR * 2), transform: nil)

    let (moonTop, moonBottom): (CGColor, CGColor) = switch v {
    case .light: (rgb(0xFFFFFF), rgb(0xE3F6EE))
    case .dark: (rgb(0x34D293), rgb(0x28B57D))
    case .tinted: (rgb(0xFFFFFF), rgb(0xC8C8C8))
    }

    func drawGlyph(_ shape: CGPath, shadow: Bool) {
        // shadow pass
        if shadow && v != .tinted {
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: 22), blur: 46,
                          color: v == .light ? rgb(0x001E14, 0.38) : rgb(0x000000, 0.55))
            ctx.addPath(shape); ctx.setFillColor(moonBottom); ctx.fillPath()
            ctx.restoreGState()
        }
        // gradient fill
        ctx.saveGState()
        ctx.addPath(shape); ctx.clip()
        let box = shape.boundingBox
        ctx.drawLinearGradient(gradient([moonTop, moonBottom]),
                               start: CGPoint(x: box.minX, y: box.minY), end: CGPoint(x: box.maxX * 0.9, y: box.maxY),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    // a real crescent shape, so its shadow follows the crescent and not the full disc
    drawGlyph(moon.subtracting(cut), shadow: true)

    // 4. star inside the crescent's opening
    let star = sparkle(CGPoint(x: ic.x + 8, y: ic.y + 30), 74)
    drawGlyph(star, shadow: true)

    let img = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: img)
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
}

let out = URL(fileURLWithPath: CommandLine.arguments[1])
render(.light, to: out.appendingPathComponent("icon.png"))
render(.dark, to: out.appendingPathComponent("icon-dark.png"))
render(.tinted, to: out.appendingPathComponent("icon-tinted.png"))
print("done")
