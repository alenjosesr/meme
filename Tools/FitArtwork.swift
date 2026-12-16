import AppKit
// Fits each picture into a 192×208 frame, feet on the floor, and writes a mirrored copy.
let args = CommandLine.arguments
let prefix = args[1], files = Array(args.dropFirst(2))
func fail(_ s: String) -> Never { FileHandle.standardError.write((s + "\n").data(using: .utf8)!); exit(1) }
/// The picture without its empty margins.
func trimmed(_ path: String) -> CGImage {
  guard let data = FileManager.default.contents(atPath: path), let rep = NSBitmapImageRep(data: data), let cg = rep.cgImage
  else { fail("Can't read \(path)") }
  let w = cg.width, h = cg.height
  var px = [UInt8](repeating: 0, count: w * h * 4)
  let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
  var x0 = w, x1 = -1, y0 = h, y1 = -1
  for y in 0..<h { for x in 0..<w where px[(y * w + x) * 4 + 3] > 20 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
  guard x1 >= x0 else { fail("\(path) is empty") }
  if x0 == 0, y0 == 0, x1 == w - 1, y1 == h - 1, px[3] > 20, px[(w - 1) * 4 + 3] > 20 {
    fail("\(path) has no transparent background. Remove the background first.")
  }
  return cg.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1))!
}
func write(_ image: CGImage, _ path: String, mirrored: Bool) {
  let ctx = CGContext(data: nil, width: 192, height: 208, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.interpolationQuality = .high
  if mirrored { ctx.translateBy(x: 192, y: 0); ctx.scaleBy(x: -1, y: 1) }
  let s = min(176 / CGFloat(image.width), 192 / CGFloat(image.height))
  let size = CGSize(width: CGFloat(image.width) * s, height: CGFloat(image.height) * s)
  ctx.draw(image, in: CGRect(x: (192 - size.width) / 2, y: 6, width: size.width, height: size.height))
  let png = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
  do { try png.write(to: URL(fileURLWithPath: path)) } catch { fail("\(error.localizedDescription)") }
}
let images = files.map(trimmed)
for i in 0..<4 {
  let image = i < images.count ? images[i] : images[0]
  write(image, "\(prefix)-\(i).png", mirrored: false)
  write(image, "\(prefix)-\(i)-left.png", mirrored: true)
}
print("Saved. Reopen meme to see it.")
