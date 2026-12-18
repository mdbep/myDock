// Dibuja el icono de myDock por código y lo guarda como PNG de 1024 px.
// Uso: swift Scripts/make_icon.swift salida.png
import AppKit
import CoreText

let side: CGFloat = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha
    )
}

func squircle(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    // Esquinas continuas, como las de los iconos de macOS.
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).cgPath
}

let space = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(
    data: nil, width: Int(side), height: Int(side), bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!

func gradient(_ colors: [CGColor], _ stops: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors as CFArray, locations: stops)!
}

// --- Base: squircle con degradado "aurora" ---
let base = CGRect(x: 100, y: 100, width: 824, height: 824)
let basePath = squircle(base, 186)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.32))
ctx.addPath(basePath)
ctx.setFillColor(color(0x1B1464))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(basePath)
ctx.clip()
ctx.drawLinearGradient(
    gradient([color(0x2A1B8F), color(0x6B3DF5), color(0xF0528E), color(0xFFB45A)], [0, 0.38, 0.74, 1]),
    start: CGPoint(x: base.minX, y: base.maxY), end: CGPoint(x: base.maxX, y: base.minY), options: []
)
// Luces suaves
ctx.drawRadialGradient(
    gradient([color(0x66E0FF, 0.55), color(0x66E0FF, 0)], [0, 1]),
    startCenter: CGPoint(x: 760, y: 800), startRadius: 0,
    endCenter: CGPoint(x: 760, y: 800), endRadius: 420, options: []
)
ctx.drawRadialGradient(
    gradient([color(0xFFFFFF, 0.28), color(0xFFFFFF, 0)], [0, 1]),
    startCenter: CGPoint(x: 260, y: 860), startRadius: 0,
    endCenter: CGPoint(x: 260, y: 860), endRadius: 380, options: []
)
ctx.restoreGState()

// --- El Dock: barra de cristal ---
let bar = CGRect(x: 172, y: 318, width: 680, height: 236)
let barPath = squircle(bar, 78)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 44, color: color(0x1A0B4D, 0.45))
ctx.addPath(barPath)
ctx.setFillColor(color(0xFFFFFF, 0.24))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(barPath)
ctx.clip()
ctx.drawLinearGradient(
    gradient([color(0xFFFFFF, 0.42), color(0xFFFFFF, 0.08)], [0, 1]),
    start: CGPoint(x: 0, y: bar.maxY), end: CGPoint(x: 0, y: bar.minY), options: []
)
ctx.restoreGState()

ctx.addPath(squircle(bar.insetBy(dx: 2.5, dy: 2.5), 76))
ctx.setStrokeColor(color(0xFFFFFF, 0.7))
ctx.setLineWidth(5)
ctx.strokePath()

// --- Teselas ---
let tile: CGFloat = 180
let gap: CGFloat = 20
let wide = tile * 2 + gap
let total = tile + gap + wide
var x = bar.midX - total / 2
let y = bar.midY - tile / 2 + 8

func tileShadow(_ path: CGPath, fill: CGColor) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: color(0x000000, 0.3))
    ctx.addPath(path)
    ctx.setFillColor(fill)
    ctx.fillPath()
    ctx.restoreGState()
}

// 1) Una app: tesela blanca con un punto de color
let appRect = CGRect(x: x, y: y, width: tile, height: tile)
let appPath = squircle(appRect, 48)
tileShadow(appPath, fill: color(0xFFFFFF))
ctx.saveGState()
ctx.addPath(appPath)
ctx.clip()
ctx.drawLinearGradient(
    gradient([color(0xFFFFFF), color(0xE9E9F2)], [0, 1]),
    start: CGPoint(x: 0, y: appRect.maxY), end: CGPoint(x: 0, y: appRect.minY), options: []
)
let dot = CGRect(x: appRect.midX - 48, y: appRect.midY - 48, width: 96, height: 96)
ctx.addEllipse(in: dot)
ctx.clip()
ctx.drawLinearGradient(
    gradient([color(0x4FC3FF), color(0x2F6BFF)], [0, 1]),
    start: CGPoint(x: dot.minX, y: dot.maxY), end: CGPoint(x: dot.maxX, y: dot.minY), options: []
)
ctx.restoreGState()
x += tile + gap

// 2) Un widget ancho: reloj oscuro
let widgetRect = CGRect(x: x, y: y, width: wide, height: tile)
let widgetPath = squircle(widgetRect, 48)
tileShadow(widgetPath, fill: color(0x101014))
ctx.saveGState()
ctx.addPath(widgetPath)
ctx.clip()
ctx.drawLinearGradient(
    gradient([color(0x2C2C34), color(0x0B0B0F)], [0, 1]),
    start: CGPoint(x: 0, y: widgetRect.maxY), end: CGPoint(x: 0, y: widgetRect.minY), options: []
)
ctx.restoreGState()
ctx.addPath(squircle(widgetRect.insetBy(dx: 1.5, dy: 1.5), 47))
ctx.setStrokeColor(color(0xFFFFFF, 0.16))
ctx.setLineWidth(3)
ctx.strokePath()

func draw(_ text: String, size: CGFloat, weight: NSFont.Weight, color textColor: CGColor, center: CGPoint, tracking: CGFloat = 0) {
    let descriptor = NSFont.systemFont(ofSize: size, weight: weight).fontDescriptor.withDesign(.rounded)
    let font = descriptor.flatMap { NSFont(descriptor: $0, size: size) } ?? NSFont.systemFont(ofSize: size, weight: weight)
    let attributed = NSAttributedString(string: text, attributes: [
        .font: font, .foregroundColor: NSColor(cgColor: textColor)!, .kern: tracking,
    ])
    let line = CTLineCreateWithAttributedString(attributed)
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY)
    CTLineDraw(line, ctx)
}

draw("9:41", size: 112, weight: .semibold, color: color(0xFFFFFF), center: CGPoint(x: widgetRect.midX, y: widgetRect.midY + 18))
draw("MYDOCK", size: 27, weight: .heavy, color: color(0xFF9F0A), center: CGPoint(x: widgetRect.midX, y: widgetRect.midY - 54), tracking: 6)

// Indicadores de app abierta
for cx in [appRect.midX] {
    ctx.addEllipse(in: CGRect(x: cx - 6, y: bar.minY + 10, width: 12, height: 12))
    ctx.setFillColor(color(0xFFFFFF, 0.9))
    ctx.fillPath()
}

let image = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: image)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
print("Icono generado en \(output)")
