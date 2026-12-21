// dgtodo 앱 아이콘을 1024x1024 PNG 로 그린다. 외부 리소스 없이 CoreGraphics 만 쓴다.
// 사용법: swift make-icon.swift <out.png>
import AppKit
import CoreGraphics

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon-1024.png"

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                          bytesPerRow: 0, space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { fatalError("ctx") }

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

// macOS 아이콘 그리드: 1024 캔버스 안에 824 본체, 연속 곡률(superellipse) 모서리.
func squircle(_ r: CGRect, n: CGFloat = 5.0) -> CGPath {
    let p = CGMutablePath()
    let a = r.width / 2, b = r.height / 2, cx = r.midX, cy = r.midY
    let steps = 720
    for i in 0...steps {
        let t = CGFloat(i) / CGFloat(steps) * 2 * .pi
        let c = cos(t), s = sin(t)
        let x = cx + a * (c < 0 ? -1 : 1) * pow(abs(c), 2 / n)
        let y = cy + b * (s < 0 ? -1 : 1) * pow(abs(s), 2 / n)
        i == 0 ? p.move(to: CGPoint(x: x, y: y)) : p.addLine(to: CGPoint(x: x, y: y))
    }
    p.closeSubpath()
    return p
}

let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let shape = squircle(body)

// 1) 부드러운 그림자
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 36, color: rgb(0x000000, 0.28))
ctx.addPath(shape)
ctx.setFillColor(rgb(0x6C63FF))
ctx.fillPath()
ctx.restoreGState()

// 2) 그라데이션 하나 (위: 밝은 라벤더 블루 → 아래: 깊은 인디고)
ctx.saveGState()
ctx.addPath(shape)
ctx.clip()
let grad = CGGradient(colorsSpace: cs, colors: [rgb(0x8FA2FF), rgb(0x5B4FE6)] as CFArray,
                      locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: body.minX + 120, y: body.maxY),
                       end: CGPoint(x: body.maxX - 120, y: body.minY), options: [])
ctx.restoreGState()

// 3) 가운데 체크 표시 (CG 좌표는 아래가 0)
let check = CGMutablePath()
check.move(to: CGPoint(x: 338, y: 520))
check.addLine(to: CGPoint(x: 458, y: 400))
check.addLine(to: CGPoint(x: 694, y: 636))

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: rgb(0x2A1F9E, 0.35))
ctx.addPath(check)
ctx.setStrokeColor(rgb(0xFFFFFF))
ctx.setLineWidth(84)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.strokePath()
ctx.restoreGState()

guard let img = ctx.makeImage() else { fatalError("image") }
let rep = NSBitmapImageRep(cgImage: img)
guard let data = rep.representation(using: .png, properties: [:]) else { fatalError("png") }
try! data.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
