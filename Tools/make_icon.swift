// Erzeugt das App-Icon (1024×1024 PNG): swift Tools/make_icon.swift <ziel.png>
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let space = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

let colors = [CGColor(red: 0.85, green: 0.47, blue: 0.34, alpha: 1),
              CGColor(red: 0.66, green: 0.31, blue: 0.20, alpha: 1)] as CFArray
let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size, y: size), options: [])

let center = CGPoint(x: size / 2, y: size / 2)
for (radius, alpha, width) in [(400.0, 0.12, 10.0), (310.0, 0.22, 12.0), (220.0, 0.40, 14.0)] {
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: alpha))
    ctx.setLineWidth(width)
    ctx.strokeEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
}
ctx.setFillColor(CGColor(red: 1, green: 0.97, blue: 0.90, alpha: 1))
ctx.fillEllipse(in: CGRect(x: center.x - 120, y: center.y - 120, width: 240, height: 240))

let url = URL(fileURLWithPath: CommandLine.arguments[1])
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
