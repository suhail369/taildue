// Draws the app icon from the design system's colours: a stamped dose sticker.
// Run from the project folder: swift design-system/make_app_icon.swift
import AppKit

let side = 1024.0
let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, alpha: 1)
}
func box(_ rect: CGRect, radius: Double) -> CGPath { CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil) }

context.setFillColor(color(0x2C2478))
context.fill(CGRect(x: 0, y: 0, width: side, height: side))

// The sticker: a coloured band above paper, turned a little, as if stuck on by hand.
context.translateBy(x: side / 2, y: side / 2)
context.rotate(by: 0.1)
let sticker = CGRect(x: -330, y: -330, width: 660, height: 660)
context.addPath(box(sticker, radius: 90))
context.clip()
context.setFillColor(color(0xFFFFFF))
context.fill(sticker)
context.setFillColor(color(0xCBE8FB))
context.fill(CGRect(x: -330, y: 150, width: 660, height: 180))

// The stamp: a tick in a frame.
context.setStrokeColor(color(0x4A3BCB))
context.setLineWidth(30)
context.addPath(box(CGRect(x: -215, y: -262, width: 430, height: 344), radius: 70))
context.strokePath()
context.setLineWidth(64)
context.setLineCap(.round)
context.setLineJoin(.round)
context.move(to: CGPoint(x: -112, y: -92))
context.addLine(to: CGPoint(x: -28, y: -176))
context.addLine(to: CGPoint(x: 122, y: -8))
context.strokePath()

let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(filePath: "App/Assets.xcassets/AppIcon.appiconset/icon.png"))
