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
  var pressed: ((CGPoint) -> Void)?
  var dragged: ((CGPoint) -> Void)?
  var released: ((CGPoint) -> Void)?
  var context: ((NSEvent, NSView) -> Void)?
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
    } else {
      picture?.draw(in: bounds)
    }
  }
}

final class Bubble: NSView {
  var controlsHeight: CGFloat = 0
  var line = "" { didSet { needsDisplay = true } }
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
      .font: NSFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: ink,
    ]
    let size = (line as NSString).size(withAttributes: attributes)
    (line as NSString).draw(
      at: NSPoint(
        x: (bounds.width - size.width) / 2, y: box.midY + controlsHeight / 2 - size.height / 2),
      withAttributes: attributes)
  }
}
