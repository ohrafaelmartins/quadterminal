// Gera o ícone do Quad Terminal (1024x1024 PNG) e o AppIcon.icns.
// Uso: swift make-icon.swift <pasta-de-saida>

import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let side = 1024

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1)
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                           pixelsWide: side, pixelsHigh: side,
                           bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current?.imageInterpolation = .high

let canvas = NSRect(x: 0, y: 0, width: side, height: side)

// Fundo: quadrado arredondado estilo macOS
let bgRect = canvas.insetBy(dx: 64, dy: 64)
let bg = NSBezierPath(roundedRect: bgRect, xRadius: 200, yRadius: 200)
let gradient = NSGradient(starting: color(0x2A2E37), ending: color(0x14161B))!
gradient.draw(in: bg, angle: -90)

// Moldura sutil
NSColor(white: 1, alpha: 0.10).setStroke()
bg.lineWidth = 4
bg.stroke()

// Quatro quadrantes coloridos
let colors: [NSColor] = [color(0x4C8DFF), color(0x3FBF7F), color(0xA77BF3), color(0xE0A53C)]
let area = bgRect.insetBy(dx: 116, dy: 116)
let gap: CGFloat = 34
let tileW = (area.width - gap) / 2
let tileH = (area.height - gap) / 2

for (index, fill) in colors.enumerated() {
    let col = index % 2
    let row = index / 2
    let x = area.minX + CGFloat(col) * (tileW + gap)
    let y = area.maxY - CGFloat(row + 1) * tileH - CGFloat(row) * gap
    let tile = NSRect(x: x, y: y, width: tileW, height: tileH)
    let path = NSBezierPath(roundedRect: tile, xRadius: 56, yRadius: 56)
    fill.setFill()
    path.fill()
}

NSGraphicsContext.restoreGraphicsState()

let png = rep.representation(using: .png, properties: [:])!
let pngURL = URL(fileURLWithPath: outDir).appendingPathComponent("icon-1024.png")
try png.write(to: pngURL)
print("gerado: \(pngURL.path)")
