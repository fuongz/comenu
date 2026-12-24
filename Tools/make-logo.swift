// Draws the comenu mark (a rounded "c" cradling a toggle knob) and writes:
//   AppIcon.icns, MenuBarGlyph.png (template, 2x), logo-preview.png (1024)
// Usage: swift Tools/make-logo.swift <output-dir>
// Original artwork, CoreGraphics only. All numbers live here on purpose.
import AppKit

// MARK: Mark geometry, in a unit square

struct Mark {
    var radius: CGFloat      // of the c's centre line
    var stroke: CGFloat
    var gapHalfAngle: CGFloat // half the opening on the right, in radians
    var knobRadius: CGFloat
    var knobX: CGFloat       // knob sits toward the opening, like a switch slid "on"
}

let appMark = Mark(radius: 0.29, stroke: 0.105, gapHalfAngle: .pi * 0.26, knobRadius: 0.115, knobX: 0.575)
// Heavier at menu bar size so it survives 18pt.
let barMark = Mark(radius: 0.31, stroke: 0.15, gapHalfAngle: .pi * 0.27, knobRadius: 0.135, knobX: 0.585)

func drawMark(_ m: Mark, _ ctx: CGContext, rect: CGRect, color: CGColor) {
    let c = CGPoint(x: rect.midX, y: rect.midY)
    let s = rect.width
    ctx.setStrokeColor(color)
    ctx.setFillColor(color)
    ctx.setLineWidth(m.stroke * s)
    ctx.setLineCap(.round)
    ctx.addArc(center: c, radius: m.radius * s, startAngle: m.gapHalfAngle, endAngle: 2 * .pi - m.gapHalfAngle, clockwise: false)
    ctx.strokePath()
    let k = CGPoint(x: rect.minX + m.knobX * s, y: c.y)
    ctx.fillEllipse(in: CGRect(x: k.x - m.knobRadius * s, y: k.y - m.knobRadius * s, width: 2 * m.knobRadius * s, height: 2 * m.knobRadius * s))
}

// MARK: Rendering

let space = CGColorSpace(name: CGColorSpace.sRGB)!

func render(pixels: Int, _ draw: (CGContext, CGFloat) -> Void) -> CGImage {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    draw(ctx, CGFloat(pixels))
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    precondition(CGImageDestinationFinalize(dest), "could not write \(url.path)")
}

// macOS icon grid: artwork is 824/1024 of the canvas, corner radius ~22.4% of it.
let artInset: CGFloat = 100.0 / 1024
let cornerRatio: CGFloat = 0.2237
let tileTop = CGColor(red: 0.20, green: 0.20, blue: 0.22, alpha: 1)
let tileBottom = CGColor(red: 0.10, green: 0.10, blue: 0.11, alpha: 1)
let markColor = CGColor(red: 0.96, green: 0.96, blue: 0.97, alpha: 1)

func drawIcon(_ ctx: CGContext, _ size: CGFloat) {
    let inset = size * artInset
    let tile = CGRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
    let path = CGPath(roundedRect: tile, cornerWidth: tile.width * cornerRatio, cornerHeight: tile.width * cornerRatio, transform: nil)
    // Soft shadow under the tile, as system icons have.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.01), blur: size * 0.02, color: CGColor(gray: 0, alpha: 0.35))
    ctx.addPath(path); ctx.setFillColor(tileBottom); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(path); ctx.clip()
    let gradient = CGGradient(colorsSpace: space, colors: [tileTop, tileBottom] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])
    ctx.restoreGState()
    drawMark(appMark, ctx, rect: tile, color: markColor)
}

func drawGlyph(_ ctx: CGContext, _ size: CGFloat) {
    drawMark(barMark, ctx, rect: CGRect(x: 0, y: 0, width: size, height: size), color: CGColor(gray: 0, alpha: 1))
}

// MARK: Outputs

guard CommandLine.arguments.count == 2 else { print("usage: make-logo.swift <output-dir>"); exit(2) }
let out = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("comenu-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        writePNG(render(pixels: base * scale, drawIcon), to: iconset.appendingPathComponent(name))
    }
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", out.appendingPathComponent("AppIcon.icns").path]
try iconutil.run(); iconutil.waitUntilExit()
precondition(iconutil.terminationStatus == 0, "iconutil failed")
try? FileManager.default.removeItem(at: iconset)

writePNG(render(pixels: 36, drawGlyph), to: out.appendingPathComponent("MenuBarGlyph.png"))   // 18pt @2x
writePNG(render(pixels: 1024, drawIcon), to: out.appendingPathComponent("logo-preview.png"))
print("wrote AppIcon.icns, MenuBarGlyph.png, logo-preview.png to \(out.path)")
