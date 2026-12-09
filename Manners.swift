import AppKit
import CoreMediaIO

// 1.8: the companion guards a treat while you focus, steps away during video calls and
// full-screen apps, and leaves a short-lived trail behind it.

/// The treat guarded during a focus session. Opening a distracting app costs one bite,
/// at most one per minute; three bites and it's gone.
final class FocusGuard: ObservableObject {
  static let maxBites = 3
  static let cooldown = 60.0
  @Published private(set) var bites = 0
  @Published private(set) var active = false
  private var lastBite = -Double.infinity
  var gone: Bool { bites >= Self.maxBites }
  func begin() {
    bites = 0
    lastBite = -.infinity
    active = true
  }
  /// Returns true when a bite was taken.
  func distracted(at time: Double) -> Bool {
    guard active, !gone, time - lastBite >= Self.cooldown else { return false }
    bites += 1
    lastBite = time
    return true
  }
  /// Ends the session and returns how many bites were taken.
  @discardableResult func end() -> Int {
    let taken = bites
    active = false
    bites = 0
    return taken
  }
}

/// What's happening on the Mac that a polite companion should notice. Each check needs no
/// permission prompt. The closures can be swapped in tests.
struct Presence {
  var cameraInUse: () -> Bool = Presence.anyCameraRunning
  /// Cocoa frames of the displays covered by the frontmost app's full-screen window.
  var fullScreenFrames: () -> [CGRect] = Presence.frontFullScreenFrames

  static func anyCameraRunning() -> Bool {
    var address = CMIOObjectPropertyAddress(
      mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
      mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
      mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
    var size: UInt32 = 0
    let system = CMIOObjectID(kCMIOObjectSystemObject)
    guard CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size) == 0, size > 0 else {
      return false
    }
    var devices = [CMIODeviceID](repeating: 0, count: Int(size) / MemoryLayout<CMIODeviceID>.size)
    var used: UInt32 = 0
    guard CMIOObjectGetPropertyData(system, &address, 0, nil, size, &used, &devices) == 0 else {
      return false
    }
    return devices.contains { device in
      var running = CMIOObjectPropertyAddress(
        mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
        mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeWildcard),
        mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementWildcard))
      var value: UInt32 = 0
      var read: UInt32 = 0
      let ok = CMIOObjectGetPropertyData(
        device, &running, 0, nil, UInt32(MemoryLayout<UInt32>.size), &read, &value)
      return ok == 0 && value != 0
    }
  }

  static func frontFullScreenFrames() -> [CGRect] {
    guard let front = NSWorkspace.shared.frontmostApplication,
      front.processIdentifier != ProcessInfo.processInfo.processIdentifier,
      let list = CGWindowListCopyWindowInfo(
        [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
    else { return [] }
    let windows: [CGRect] = list.compactMap { w in
      guard (w[kCGWindowOwnerPID as String] as? Int32) == front.processIdentifier,
        (w[kCGWindowLayer as String] as? Int) == 0,
        let bounds = w[kCGWindowBounds as String] as? [String: Any]
      else { return nil }
      return CGRect(dictionaryRepresentation: bounds as CFDictionary)
    }
    return NSScreen.screens.compactMap { screen in
      guard
        let id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?
          .uint32Value
      else { return nil }
      // Window bounds use the same top-left coordinates as CGDisplayBounds.
      let display = CGDisplayBounds(id).insetBy(dx: 2, dy: 2)
      return windows.contains { $0.contains(display) } ? screen.frame : nil
    }
  }
}

/// The guarded treat, drawn as an emoji with bites taken out of it.
final class TreatView: NSView {
  var emoji = "🍪" { didSet { needsDisplay = true } }
  var bites = 0 { didSet { needsDisplay = true } }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.set()
    bounds.fill(using: .copy)
    let text = emoji as NSString
    let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 28)]
    let size = text.size(withAttributes: attributes)
    text.draw(
      at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2),
      withAttributes: attributes)
    // Bites come out of the top right, then the right, then the top left.
    let spots = [NSPoint(x: 31, y: 31), NSPoint(x: 37, y: 17), NSPoint(x: 10, y: 34)]
    NSGraphicsContext.current?.compositingOperation = .clear
    for spot in spots.prefix(bites) {
      NSBezierPath(ovalIn: NSRect(x: spot.x - 7, y: spot.y - 7, width: 14, height: 14)).fill()
    }
    NSGraphicsContext.current?.compositingOperation = .sourceOver
  }
}

/// One mark of a companion's trail. Its panel fades out over a few seconds.
final class TrailView: NSView {
  var trail = Trail.paws { didSet { needsDisplay = true } }
  var mirrored = false
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.set()
    bounds.fill(using: .copy)
    let b = bounds.insetBy(dx: 3, dy: 3)
    switch trail {
    case .tracks:
      NSColor(white: 0.18, alpha: 0.55).setFill()
      NSBezierPath(roundedRect: NSRect(x: b.minX, y: b.minY + 2, width: b.width, height: 3), xRadius: 1.5, yRadius: 1.5).fill()
      NSBezierPath(roundedRect: NSRect(x: b.minX, y: b.minY + 9, width: b.width, height: 3), xRadius: 1.5, yRadius: 1.5).fill()
    case .puffs:
      let puff = NSBezierPath(ovalIn: b.insetBy(dx: 2, dy: 2))
      NSColor(white: 1, alpha: 0.8).setFill()
      puff.fill()
      NSColor(white: 0.55, alpha: 0.4).setStroke()
      puff.stroke()
    case .wake:
      let wave = NSBezierPath()
      wave.move(to: NSPoint(x: b.minX, y: b.midY))
      wave.curve(
        to: NSPoint(x: b.maxX, y: b.midY), controlPoint1: NSPoint(x: b.midX - 3, y: b.maxY),
        controlPoint2: NSPoint(x: b.midX + 3, y: b.minY))
      wave.lineWidth = 2
      NSColor(calibratedRed: 0.45, green: 0.72, blue: 0.95, alpha: 0.8).setStroke()
      wave.stroke()
    case .paws, .leaves, .webs, .sparkles:
      let glyph = ["paws": "🐾", "leaves": "🍃", "webs": "🕸️", "sparkles": "✨"][trail.rawValue]!
      let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 12)]
      let size = (glyph as NSString).size(withAttributes: attributes)
      let origin = NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2)
      if mirrored {
        NSGraphicsContext.saveGraphicsState()
        let t = NSAffineTransform()
        t.translateX(by: bounds.width, yBy: 0)
        t.scaleX(by: -1, yBy: 1)
        t.concat()
        (glyph as NSString).draw(at: origin, withAttributes: attributes)
        NSGraphicsContext.restoreGraphicsState()
      } else {
        (glyph as NSString).draw(at: origin, withAttributes: attributes)
      }
    }
  }
}

/// Names and icons for apps, for the "distracting apps" list on the Focus page.
struct AppChoice: Identifiable, Hashable {
  let id: String
  let name: String
  static func running() -> [AppChoice] {
    NSWorkspace.shared.runningApplications.compactMap { app in
      guard app.activationPolicy == .regular, let id = app.bundleIdentifier,
        id != Bundle.main.bundleIdentifier
      else { return nil }
      return AppChoice(id: id, name: app.localizedName ?? id)
    }
  }
  static func named(_ id: String) -> AppChoice {
    if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) {
      return AppChoice(id: id, name: FileManager.default.displayName(atPath: url.path)
        .replacingOccurrences(of: ".app", with: ""))
    }
    return AppChoice(id: id, name: id)
  }
  var icon: NSImage? {
    NSWorkspace.shared.urlForApplication(withBundleIdentifier: id).map {
      NSWorkspace.shared.icon(forFile: $0.path)
    }
  }
}
