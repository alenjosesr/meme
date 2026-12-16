import AppKit

final class Overlay: NSPanel {
  init(size: NSSize, view: NSView) {
    super.init(
      contentRect: NSRect(origin: .zero, size: size),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    level = .floating
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    isMovable = false
    animationBehavior = .none
    contentView = view
  }
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }
}

final class ToyView: NSView {
  var picture: NSImage? { didSet { if oldValue !== picture { needsDisplay = true } } }
  var ball = false
  /// 2.2: radians, while she's tumbling off a window.
  var tilt: CGFloat = 0 { didSet { if oldValue != tilt { needsDisplay = true } } }
  var pressed: ((CGPoint) -> Void)?
  var dragged: ((CGPoint) -> Void)?
  var released: ((CGPoint) -> Void)?
  var context: ((NSEvent, NSView) -> Void)?
  /// 1.9: text dragged onto the companion.
  var droppedText: ((String) -> Void)?
  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    droppedText != nil && sender.draggingPasteboard.string(forType: .string) != nil ? .copy : []
  }
  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    guard let text = sender.draggingPasteboard.string(forType: .string) else { return false }
    droppedText?(text)
    return true
  }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with e: NSEvent) { pressed?(NSEvent.mouseLocation) }
  override func mouseDragged(with e: NSEvent) { dragged?(NSEvent.mouseLocation) }
  override func mouseUp(with e: NSEvent) { released?(NSEvent.mouseLocation) }
  override func rightMouseDown(with e: NSEvent) { context?(e, self) }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.set()
    bounds.fill(using: .copy)
    if ball {
      let b = bounds.insetBy(dx: 1, dy: 1)
      let path = NSBezierPath(ovalIn: b)
      NSGradient(
        starting: NSColor(calibratedRed: 1, green: 0.58, blue: 0.39, alpha: 1),
        ending: NSColor(calibratedRed: 0.75, green: 0.13, blue: 0.13, alpha: 1))?.draw(
          in: path, angle: -65)
      NSColor.white.withAlphaComponent(0.85).setFill()
      NSBezierPath(ovalIn: NSRect(x: 6, y: 16, width: 6, height: 4)).fill()
    } else if tilt != 0 {
      // Shrink a little mid-spin so ears and tail stay inside the panel.
      let scale = 1 - 0.2 * abs(sin(tilt)), t = NSAffineTransform()
      t.translateX(by: bounds.midX, yBy: bounds.midY)
      t.rotate(byRadians: tilt)
      t.scaleX(by: scale, yBy: scale)
      t.translateX(by: -bounds.midX, yBy: -bounds.midY)
      t.concat()
      picture?.draw(in: bounds)
    } else {
      picture?.draw(in: bounds)
    }
  }
}

final class Bubble: NSView {
  var controlsHeight: CGFloat = 0
  var line = "" { didSet { needsDisplay = true } }
  static let font = NSFont.systemFont(ofSize: 14, weight: .semibold)
  /// 2.1.1: the widest a spoken line gets before it wraps. Wrapped lines are balanced, not ragged.
  static let maxTextWidth: CGFloat = 236
  static let padding: CGFloat = 12
  static var paragraph: NSParagraphStyle {
    let p = NSMutableParagraphStyle()
    p.alignment = .center
    p.lineBreakMode = .byWordWrapping
    p.lineSpacing = 1
    return p
  }
  static func textSize(_ line: String, width: CGFloat) -> CGSize {
    let r = (line as NSString).boundingRect(
      with: NSSize(width: width, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading],
      attributes: [.font: font, .paragraphStyle: paragraph])
    return CGSize(width: ceil(r.width), height: ceil(r.height))
  }
  /// The panel size for a line: one line as wide as it needs, longer lines wrapped to even lengths.
  static func size(for line: String) -> NSSize {
    let single = (line as NSString).size(withAttributes: [.font: font])
    if ceil(single.width) <= maxTextWidth {
      return NSSize(width: ceil(single.width) + padding * 2, height: 38)
    }
    let full = textSize(line, width: maxTextWidth)
    // Narrow the box until one more line would be needed, so the last line isn't a lonely word.
    var lo: CGFloat = 120, hi = maxTextWidth
    while hi - lo > 2 {
      let mid = (lo + hi) / 2
      if textSize(line, width: mid).height > full.height { lo = mid } else { hi = mid }
    }
    let text = textSize(line, width: hi)
    return NSSize(width: text.width + padding * 2, height: text.height + 21)
  }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.set()
    bounds.fill(using: .copy)
    let box = NSRect(x: 2, y: 8, width: bounds.width - 4, height: bounds.height - 10)
    let path = NSBezierPath(roundedRect: box, xRadius: 13, yRadius: 13)
    let ink = NSColor(calibratedRed: 0.25, green: 0.16, blue: 0.12, alpha: 1)
    let cream = NSColor(calibratedRed: 1, green: 0.97, blue: 0.89, alpha: 1)
    cream.setFill()
    path.fill()
    ink.setStroke()
    path.lineWidth = 1.5
    path.stroke()
    let x = bounds.midX
    let tip = NSBezierPath()
    tip.move(to: NSPoint(x: x - 6, y: 10))
    tip.line(to: NSPoint(x: x + 5, y: 2))
    tip.line(to: NSPoint(x: x + 7, y: 10))
    cream.setFill()
    tip.fill()
    ink.setStroke()
    tip.lineWidth = 1.5
    tip.stroke()
    let attributes: [NSAttributedString.Key: Any] = [
      .font: Bubble.font, .foregroundColor: ink, .paragraphStyle: Bubble.paragraph,
    ]
    let width = bounds.width - Bubble.padding * 2
    let size = Bubble.textSize(line, width: width)
    let text = NSRect(
      x: Bubble.padding, y: box.midY + controlsHeight / 2 - size.height / 2, width: width, height: size.height)
    (line as NSString).draw(with: text, options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: attributes)
  }
}
