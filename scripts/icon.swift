import AppKit

let output = CommandLine.arguments[1]

func draw(_ scale: CGFloat) {
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: scale, y: scale)
    let plate = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tile = CGPath(roundedRect: plate, cornerWidth: 184, cornerHeight: 184, transform: nil)

    func shade(_ path: CGPath, _ top: Int, _ bottom: Int) {
        let colors = [top, bottom].map { rgb -> CGColor in
            let red = CGFloat(rgb >> 16) / 255
            let green = CGFloat((rgb >> 8) & 255) / 255
            let blue = CGFloat(rgb & 255) / 255
            return NSColor(srgbRed: red, green: green, blue: blue, alpha: 1).cgColor
        }
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                  colors: colors as CFArray, locations: nil)!
        let bounds = path.boundingBoxOfPath
        context.saveGState()
        context.addPath(path)
        context.clip()
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: bounds.minY),
                                   end: CGPoint(x: 0, y: bounds.maxY), options: [])
        context.restoreGState()
    }

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12 * scale), blur: 22 * scale,
                      color: NSColor.black.withAlphaComponent(0.32).cgColor)
    context.addPath(tile)
    context.fillPath()
    context.restoreGState()

    context.translateBy(x: 0, y: 1024)
    context.scaleBy(x: 1, y: -1)
    shade(tile, 0xfffef7, 0xf5e8c9)
    context.addPath(tile)
    context.clip()
    context.addPath(tile)
    context.setLineWidth(12)
    context.setStrokeColor(NSColor.white.withAlphaComponent(0.72).cgColor)
    context.strokePath()

    // Cypress uses a 64-point grid with the origin at the top left.
    let unit: CGFloat = scale <= 32.0 / 1024 ? 11.4 : 10.5
    context.translateBy(x: 512 - 32 * unit, y: 512 - 31 * unit)
    context.scaleBy(x: unit, y: unit)
    shade(CGPath(ellipseIn: CGRect(x: 5, y: 11, width: 19, height: 19), transform: nil),
          0xffba47, 0xeb7c29)

    let hill = CGMutablePath()
    hill.move(to: CGPoint(x: 2, y: 46))
    hill.addQuadCurve(to: CGPoint(x: 25, y: 44), control: CGPoint(x: 9, y: 35))
    hill.addQuadCurve(to: CGPoint(x: 2, y: 46), control: CGPoint(x: 14, y: 47))
    shade(hill, 0xb4bc63, 0x879747)

    let grove = CGMutablePath()
    grove.move(to: CGPoint(x: 31, y: 46))
    grove.addCurve(to: CGPoint(x: 34, y: 2), control1: CGPoint(x: 21, y: 40), control2: CGPoint(x: 29, y: 2))
    grove.addCurve(to: CGPoint(x: 36, y: 46), control1: CGPoint(x: 39, y: 2), control2: CGPoint(x: 46, y: 40))
    grove.addLine(to: CGPoint(x: 36, y: 52))
    grove.addLine(to: CGPoint(x: 31, y: 52))
    grove.closeSubpath()
    grove.move(to: CGPoint(x: 48, y: 42))
    grove.addCurve(to: CGPoint(x: 51, y: 11), control1: CGPoint(x: 40, y: 37), control2: CGPoint(x: 47, y: 11))
    grove.addCurve(to: CGPoint(x: 53, y: 42), control1: CGPoint(x: 55, y: 11), control2: CGPoint(x: 62, y: 37))
    grove.addLine(to: CGPoint(x: 53, y: 48))
    grove.addLine(to: CGPoint(x: 48, y: 48))
    grove.closeSubpath()
    grove.move(to: CGPoint(x: 3, y: 50))
    grove.addQuadCurve(to: CGPoint(x: 62, y: 39), control: CGPoint(x: 39, y: 53))
    grove.addCurve(to: CGPoint(x: 3, y: 50), control1: CGPoint(x: 55, y: 62), control2: CGPoint(x: 24, y: 71))
    shade(grove, 0x718337, 0x344a2a)
}

let iconset = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("Still-\(ProcessInfo.processInfo.processIdentifier).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let pixels = points * scale
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw(CGFloat(pixels) / 1024)
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
    try rep.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
}
let iconutil = Process(); iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", output]
try iconutil.run(); iconutil.waitUntilExit()
if let preview = ProcessInfo.processInfo.environment["STILL_ICON_PREVIEW"] {
    try FileManager.default.copyItem(at: iconset.appendingPathComponent("icon_512x512@2x.png"), to: URL(fileURLWithPath: preview))
}
try FileManager.default.removeItem(at: iconset)
exit(iconutil.terminationStatus)
