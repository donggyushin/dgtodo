// dgtodo 아이콘의 체크 표시 레이어(1024x1024, 투명 배경, 흰색)를 그린다.
// 배경 그라데이션·그림자·모서리는 AppIcon.icon/icon.json 이 정하고, macOS 가 렌더링한다.
// 외부 리소스 없이 CoreGraphics 만 쓴다.
// 사용법: swift make-icon.swift <out.png>
import AppKit
import CoreGraphics

let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "check.png"

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                          bytesPerRow: 0, space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { fatalError("ctx") }

// CG 좌표는 아래가 0. 체크의 외곽 상자 중심이 캔버스 중심(512, 518)에 오도록 잡았다.
let check = CGMutablePath()
check.move(to: CGPoint(x: 338, y: 520))
check.addLine(to: CGPoint(x: 458, y: 400))
check.addLine(to: CGPoint(x: 694, y: 636))

ctx.addPath(check)
ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
ctx.setLineWidth(84)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.strokePath()

guard let img = ctx.makeImage(),
      let data = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
else { fatalError("png") }
try! data.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
