import AppKit
import ScreenCaptureKit
// snap <bundle id> <out.png>: photographs one app's windows on grey, cropped to them, and nothing else.
let a = CommandLine.arguments
func run() async throws {
  let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
  guard let app = content.applications.first(where: { $0.bundleIdentifier == a[1] }) else { print("not running"); exit(1) }
  let mine = content.windows.filter { $0.owningApplication?.processID == app.processID }
  let big = mine.max { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }
  let display = content.displays.first { $0.frame.contains(CGPoint(x: big!.frame.midX, y: big!.frame.midY)) }!
  let filter = SCContentFilter(display: display, including: [app], exceptingWindows: [])
  let config = SCStreamConfiguration()
  config.width = Int(display.frame.width); config.height = Int(display.frame.height)
  config.showsCursor = false
  let area = mine.filter { $0.frame.width > 40 && $0.frame.intersects(display.frame) }.map(\.frame).reduce(CGRect.null) { $0.union($1) }
  let room = area.insetBy(dx: -20, dy: -20).intersection(display.frame)
  config.sourceRect = room.offsetBy(dx: -display.frame.minX, dy: -display.frame.minY)
  config.width = Int(room.width); config.height = Int(room.height)
  let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
  let canvas = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let whole = CGRect(x: 0, y: 0, width: image.width, height: image.height)
  canvas.setFillColor(gray: 0.72, alpha: 1)
  canvas.fill(whole)
  canvas.draw(image, in: whole)
  try NSBitmapImageRep(cgImage: canvas.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
}
Task { do { try await run(); exit(0) } catch { print(error); exit(1) } }
RunLoop.main.run()
