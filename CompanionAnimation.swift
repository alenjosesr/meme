import AppKit

/// Render once per companion selection. The Home portrait and desktop hit mask
/// use the same pixels, including rotated wings and lifted paws.
enum CompanionAnimation {
  typealias Frame = (NSImage, NSBitmapImageRep)
  static let danceFrames = 24
  static let restFrames = 16
  static let breathDuration = 3.6

  private struct Step {
    let x, lift, tilt, stretch: CGFloat
    init(_ x: CGFloat, _ lift: CGFloat, _ tilt: CGFloat, _ stretch: CGFloat = 1) {
      self.x = x
      self.lift = lift
      self.tilt = tilt
      self.stretch = stretch
    }
  }

  private static func step(_ kind: CompanionKind, phase: CGFloat) -> Step {
    let side = sin(phase), accent = sin(2 * phase)
    let hop = abs(accent)
    switch kind {
    case .meme:      return Step(9 * side, 4 * hop, -8 * side, 1 + 0.035 * accent)
    case .corgi:     return Step(5 * accent, 5 * hop, 9 * accent, 1 - 0.045 * hop)
    case .rabbit:    return Step(5 * side, (10 + 6 * side) * hop, -4 * side, 0.94 + 0.11 * hop)
    case .fox:       return Step(11 * side, 2 * hop, 6 * side, 1 - 0.04 * hop)
    case .groot:     return Step(3 * side, 2 * hop, 12 * side, 1 + 0.035 * accent)
    case .ironman:   return Step(5 * side, 7 + 6 * accent, -6 * side)
    case .spiderman: return Step(12 * side, 11 * side * side, -13 * side)
    case .car:       return Step(6 * side, 4 * hop, 5 * accent, 1 - 0.06 * hop)
    case .formula:   return Step(13 * side, 1 + hop, -4 * cos(phase), 0.98)
    case .plane:     return Step(7 * side, 5 + 4 * accent, -14 * side)
    case .ship:      return Step(4 * side, 4 - 3 * cos(phase), 9 * side)
    case .spaceship: return Step(12 * side, 7 + 6 * accent, -9 * cos(phase))
    case .satellite: return Step(7 * cos(phase), 7 + 5 * side, 15 * accent)
    }
  }

  static func dance(_ kind: CompanionKind, poses: [Frame]) -> [Frame] {
    (0..<danceFrames).map { i in
      let move = step(kind, phase: 2 * .pi * CGFloat(i) / CGFloat(danceFrames))
      return render(poses[i * poses.count / danceFrames], move: move, scale: 0.84)
    }
  }

  static func rest(_ kind: CompanionKind, pose: Frame) -> [Frame] {
    (0..<restFrames).map { i in
      let phase = 2 * CGFloat.pi * CGFloat(i) / CGFloat(restFrames)
      let breath = (1 - cos(phase)) / 2
      let move: Step
      switch kind {
      case .ship: move = Step(0, 1 + breath, 2 * sin(phase))
      case .satellite, .spaceship: move = Step(0, 2 * breath, 1.5 * sin(phase))
      case .car, .formula, .plane: move = Step(0, 0, 0, 0.99)
      default: move = Step(0, 0, 0, 0.97 + 0.035 * breath)
      }
      return render(pose, move: move, scale: 0.96, sleepPhase: breath)
    }
  }

  private static func render(_ source: Frame, move: Step, scale: CGFloat, sleepPhase: CGFloat? = nil) -> Frame {
    let width = 192, height = 208
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current?.imageInterpolation = .high
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform()
    t.translateX(by: 96 + move.x, yBy: 5 + move.lift + 64 * scale)
    t.rotate(byDegrees: move.tilt)
    t.scaleX(by: scale, yBy: scale * move.stretch)
    t.translateX(by: -96, yBy: -64)
    t.concat()
    source.0.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
    NSGraphicsContext.restoreGraphicsState()
    if let phase = sleepPhase {
      let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 21, weight: .bold),
        .foregroundColor: NSColor(calibratedRed: 0.48, green: 0.54, blue: 0.76, alpha: 0.55 + 0.4 * phase),
        .strokeColor: NSColor.white.withAlphaComponent(0.8), .strokeWidth: -3
      ]
      ("z" as NSString).draw(at: CGPoint(x: 149 + 3 * phase, y: 152 + 8 * phase), withAttributes: attributes)
    }
    NSGraphicsContext.restoreGraphicsState()
    let image = NSImage(size: bitmap.size)
    image.addRepresentation(bitmap)
    return (image, bitmap)
  }
}
