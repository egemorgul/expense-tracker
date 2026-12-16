import AppKit
// Run from ios/: swift Branding/render-ledger-icon.swift ExpenseTracker/Assets.xcassets/AppIcon.appiconset/AppIcon.png
// Draws Branding/ledger-app-icon.svg's shapes. SVG y runs down, Core Graphics y runs up.
let size: CGFloat = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
/// A rect in SVG coordinates.
func flip(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: x, y: size - y - h, width: w, height: h)
}
func gradient(_ stops: [(CGFloat, UInt32)]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: stops.map { color($0.1) } as CFArray, locations: stops.map(\.0))!
}
func pill(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: CGColor) {
    ctx.addPath(CGPath(roundedRect: flip(x, y, w, h), cornerWidth: h / 2, cornerHeight: h / 2, transform: nil))
    ctx.setFillColor(c)
    ctx.fillPath()
}

// The sunrise page, top left to bottom right.
let sunrise = gradient([(0, 0xFFCFB4), (0.34, 0xFCD9EC), (0.7, 0xD3E3FF), (1, 0xD9F6EA)])
ctx.drawLinearGradient(sunrise, start: CGPoint(x: 0, y: size), end: CGPoint(x: size, y: 0), options: [])

// The frosted card, its 6 pt edge centred on the outline as SVG strokes are.
let card = CGPath(roundedRect: flip(152, 168, 720, 688), cornerWidth: 120, cornerHeight: 120, transform: nil)
ctx.addPath(card); ctx.setFillColor(color(0xFFFFFF, 0.62)); ctx.fillPath()
ctx.addPath(card); ctx.setStrokeColor(color(0xFFFFFF)); ctx.setLineWidth(6); ctx.strokePath()

pill(252, 300, 403.2, 67.2, color(0x1B1F2A))
pill(252, 442, 280, 67.2, color(0x1B1F2A))
pill(252, 584, 520, 22.4, color(0x1B1F2A, 0.3))

// The total, orange to violet.
let total = flip(436, 681, 336, 67.2)
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: total, cornerWidth: 33.6, cornerHeight: 33.6, transform: nil))
ctx.clip()
ctx.drawLinearGradient(gradient([(0, 0xFF6B3D), (1, 0x9A5CFF)]), start: CGPoint(x: total.minX, y: total.midY), end: CGPoint(x: total.maxX, y: total.midY), options: [])
ctx.restoreGState()

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
