// ADBroom uygulama ikonunu üretir: koyu yuvarlak kare üzerinde bir kumanda yön tuşu.
// Dört krem yay yön tuşlarıdır, ortadaki nane yeşili nokta OK tuşu. Hâl ve BMate ile aynı
// aile: sade, tek işaret, dış kütüphane yok. CoreGraphics ile çizer, ImageIO ile PNG yazar.
// Kullanım: swift scripts/make-icon.swift <çıktı.png> [piksel=1024]
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let keys = CGColor(srgbRed: 247 / 255, green: 240 / 255, blue: 214 / 255, alpha: 1)
let ok = CGColor(srgbRed: 141 / 255, green: 236 / 255, blue: 178 / 255, alpha: 1)
let background = CGColor(srgbRed: 14 / 255, green: 15 / 255, blue: 17 / 255, alpha: 1)

/// İşareti 800×800 tasarım alanında çizer; bağlam y-aşağı koordinatta olmalı.
func drawMark(in context: CGContext) {
    let center = CGPoint(x: 400, y: 400)
    context.setStrokeColor(keys)
    context.setLineWidth(124)
    context.setLineCap(.round)
    for index in 0..<4 {
        let middle = Double(index) * .pi / 2 - .pi / 2
        context.addArc(center: center, radius: 308, startAngle: CGFloat(middle - 0.52),
                       endAngle: CGFloat(middle + 0.52), clockwise: false)
        context.strokePath()
    }
    context.setFillColor(ok)
    context.fillEllipse(in: CGRect(x: center.x - 114, y: center.y - 114, width: 228, height: 228))
}

func icon(size: Int) -> CGImage? {
    let side = CGFloat(size)
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    context.setShouldAntialias(true)
    context.interpolationQuality = .high
    context.translateBy(x: 0, y: side)
    context.scaleBy(x: 1, y: -1)

    // macOS ikon ızgarası: 1024 tuval, 824 kare (Hâl ile aynı oranlar).
    let pad = side * 0.08
    let tile = CGRect(x: pad, y: pad, width: side - pad * 2, height: side - pad * 2)
    context.setFillColor(background)
    context.addPath(CGPath(roundedRect: tile, cornerWidth: side * 0.22, cornerHeight: side * 0.22, transform: nil))
    context.fillPath()

    let markSide = side * 0.58
    let offset = (side - markSide) / 2
    context.translateBy(x: offset, y: offset)
    context.scaleBy(x: markSide / 800, y: markSide / 800)
    drawMark(in: context)
    return context.makeImage()
}

let arguments = CommandLine.arguments
guard (2...3).contains(arguments.count) else {
    FileHandle.standardError.write("Kullanım: make-icon.swift <çıktı.png> [piksel]\n".data(using: .utf8)!)
    exit(2)
}
let pixels = arguments.count == 3 ? Int(arguments[2]) ?? 1024 : 1024
guard let image = icon(size: pixels),
      let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: arguments[1]) as CFURL,
                                                        UTType.png.identifier as CFString, 1, nil) else { exit(1) }
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else { exit(1) }
