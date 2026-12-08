// Renders the StillBit app icon (ring + still dot) in its three iOS appearances.
// Usage: swift scripts/make_icon.swift <output-dir>
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func render(_ name: String, background: [CGColor]?, ring: CGColor, dot: CGColor, glow: Bool) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)! // App Store icons must be opaque
    let s = CGFloat(size)
    if let background {
        let gradient = CGGradient(colorsSpace: space, colors: background as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
    }
    let center = CGPoint(x: s / 2, y: s / 2)
    if glow {
        let g = CGGradient(colorsSpace: space, colors: [color(0xC7D2DE, 0.20), color(0xC7D2DE, 0)] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(g, startCenter: center, startRadius: 0, endCenter: center, endRadius: s * 0.48, options: [])
    }
    let radius = s * 0.30
    ctx.setStrokeColor(ring)
    ctx.setLineWidth(s * 0.045)
    ctx.strokeEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    let d = s * 0.11
    ctx.setFillColor(dot)
    ctx.fillEllipse(in: CGRect(x: center.x - d / 2, y: center.y - d / 2, width: d, height: d))

    let url = URL(fileURLWithPath: out).appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    CGImageDestinationFinalize(dest)
}

// Default appearance ("Mist"): fog-blue slate to graphite, white mark.
render("AppIcon.png", background: [color(0x3A4A5C), color(0x0B0D10)], ring: color(0xF8FAFC), dot: color(0xFFFFFF), glow: true)
// Dark appearance: deeper graphite.
render("AppIcon-Dark.png", background: [color(0x1B2433), color(0x000000)], ring: color(0xF8FAFC), dot: color(0xFFFFFF), glow: true)
// Tinted appearance: grayscale mark on black, tinted by iOS.
render("AppIcon-Tinted.png", background: [color(0x000000), color(0x000000)], ring: color(0xFFFFFF), dot: color(0xFFFFFF), glow: false)
