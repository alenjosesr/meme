import AppKit
import IOKit.ps

// 2.2: what happens out on the desktop. Sitting on windows, chasing a laser dot, feeling the
// Mac's heat and battery, and the recap of your week. Nothing here needs a permission prompt.

// MARK: - Sitting on windows

/// A window on screen, in Cocoa coordinates. Only its size and place are read, never its
/// title or contents.
struct SpottedWindow: Equatable {
  let id: Int
  let pid: pid_t
  let frame: CGRect
}

/// The top edge of a window she can sit on.
struct Ledge: Equatable {
  let window: SpottedWindow
  let display: Int
  /// Where her paws go, and how far along the edge she can walk.
  let y: CGFloat
  let walk: ClosedRange<CGFloat>
  func point(near x: CGFloat) -> CGPoint { CGPoint(x: min(max(x, walk.lowerBound), walk.upperBound), y: y) }
}

/// Finds windows. The closures can be swapped in tests.
struct WindowSpotter {
  /// Ordinary windows, front to back.
  var windows: () -> [SpottedWindow] = WindowSpotter.onScreen
  var front: () -> pid_t? = { NSWorkspace.shared.frontmostApplication?.processIdentifier }

  static func onScreen() -> [SpottedWindow] {
    guard let top = NSScreen.screens.first?.frame.maxY,
      let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
        as? [[String: Any]]
    else { return [] }
    return list.compactMap { w in
      guard (w[kCGWindowLayer as String] as? Int) == 0, (w[kCGWindowAlpha as String] as? Double ?? 1) > 0.05,
        let id = w[kCGWindowNumber as String] as? Int, let pid = w[kCGWindowOwnerPID as String] as? pid_t,
        let bounds = w[kCGWindowBounds as String] as? [String: Any],
        let r = CGRect(dictionaryRepresentation: bounds as CFDictionary)
      else { return nil }
      return SpottedWindow(id: id, pid: pid, frame: CGRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height))
    }
  }

  /// The front window's top edge, when there's room to sit on it.
  func ledge(in world: World, pet: CGSize) -> Ledge? {
    let all = windows()
    guard let front = front(), let i = all.firstIndex(where: { $0.pid == front }),
      let ledge = Self.ledge(on: all[i], in: world, pet: pet)
    else { return nil }
    // Skip an edge that another window partly covers: she'd sit on nothing she can see.
    let edge = CGRect(x: ledge.walk.lowerBound, y: all[i].frame.maxY - 6, width: ledge.walk.upperBound - ledge.walk.lowerBound, height: 1)
    return all[..<i].contains { $0.frame.intersects(edge) } ? nil : ledge
  }
  static func ledge(on window: SpottedWindow, in world: World, pet: CGSize) -> Ledge? {
    let f = window.frame
    guard f.width >= 320, f.height >= 160,
      let i = world.containing(CGPoint(x: f.midX, y: f.maxY - 1))
    else { return nil }
    let area = world.displays[i].usable
    // Her whole body has to fit under the menu bar, and the edge has to be off the floor.
    guard f.maxY + pet.height <= area.maxY, f.maxY >= area.minY + 90 else { return nil }
    let low = max(f.minX + 20, area.minX + pet.width / 2), high = min(f.maxX - 20, area.maxX - pet.width / 2)
    guard high - low >= 60 else { return nil }
    return Ledge(window: window, display: i, y: f.maxY - 4, walk: low...high)
  }
  enum Footing: Equatable { case steady(Ledge), gone }
  /// How far a window can be nudged before she loses her footing.
  static let wobble: CGFloat = 40
  /// Whether the edge she's on is still there. It's gone when the window closes, moves, or
  /// slides behind another one.
  static func footing(_ ledge: Ledge, at x: CGFloat, windows: [SpottedWindow], world: World, pet: CGSize) -> Footing {
    guard let i = windows.firstIndex(where: { $0.id == ledge.window.id }),
      let current = Self.ledge(on: windows[i], in: world, pet: pet)
    else { return .gone }
    let was = ledge.window.frame, now = windows[i].frame
    // Pulling a side to resize keeps the edge under her. Moving the window doesn't.
    let moved = abs(now.minX - was.minX) > wobble && abs(now.maxX - was.maxX) > wobble
    guard !moved, abs(now.maxY - was.maxY) <= wobble, now.minX <= x, x <= now.maxX else { return .gone }
    let edge = CGPoint(x: x, y: now.maxY - 6)
    return windows[..<i].contains { $0.frame.contains(edge) } ? .gone : .steady(current)
  }
}

/// A jump or a fall, as a path over time.
struct Airborne {
  enum Landing { case floor, perch(Ledge), tumble, pounce }
  let from: CGPoint, to: CGPoint
  let start: Double, duration: Double
  /// How high the jump rises above a straight line. Zero for a fall.
  let apex: CGFloat
  let landing: Landing
  static func leap(from: CGPoint, to: CGPoint, at time: Double, apex: CGFloat = 46, landing: Landing = .floor) -> Airborne {
    Airborne(
      from: from, to: to, start: time,
      duration: min(1.1, 0.38 + Double(distance(from, to)) / 1500 + Double(apex) / 900), apex: apex, landing: landing)
  }
  static func fall(from: CGPoint, to: CGPoint, at time: Double) -> Airborne {
    Airborne(
      from: from, to: to, start: time, duration: max(0.22, sqrt(2 * Double(max(0, from.y - to.y)) / 2400)),
      apex: 0, landing: .tumble)
  }
  var falling: Bool { if case .tumble = landing { return true } else { return false } }
  func progress(_ time: Double) -> CGFloat { CGFloat(min(1, max(0, (time - start) / duration))) }
  func point(_ time: Double) -> CGPoint {
    let p = progress(time)
    let x = from.x + (to.x - from.x) * p
    if falling { return CGPoint(x: x, y: from.y + (to.y - from.y) * p * p) }
    // Ease the ends a little so a long leap doesn't look like a lift.
    let s = p * p * (3 - 2 * p)
    return CGPoint(x: x, y: from.y + (to.y - from.y) * s + apex * 4 * p * (1 - p))
  }
  /// One full spin on the way down, so she lands on her feet.
  func tilt(_ time: Double) -> CGFloat { falling ? -2 * .pi * progress(time) : 0 }
}

// MARK: - Laser pointer

/// The red dot under your pointer while ⌥⌘ is held.
final class LaserView: NSView {
  static let size: CGFloat = 64
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.set()
    bounds.fill(using: .copy)
    let red = NSColor(calibratedRed: 1, green: 0.06, blue: 0.12, alpha: 1)
    let center = NSPoint(x: bounds.midX, y: bounds.midY)
    func glow(_ radius: CGFloat, _ stops: [(NSColor, CGFloat)]) {
      var places = stops.map(\.1)
      NSGradient(colors: stops.map(\.0), atLocations: &places, colorSpace: .deviceRGB)?
        .draw(fromCenter: center, radius: 0, toCenter: center, radius: radius, options: [])
    }
    glow(bounds.width / 2, [(red.withAlphaComponent(0.7), 0), (red.withAlphaComponent(0.22), 0.5), (red.withAlphaComponent(0), 1)])
    glow(10, [(.white, 0), (NSColor(calibratedRed: 1, green: 0.55, blue: 0.55, alpha: 1), 0.25), (red, 0.55), (red, 0.85), (red.withAlphaComponent(0), 1)])
  }
}

/// ⌥⌘ on its own, read without watching the keyboard.
func laserKeysDown() -> Bool {
  CGEventSource.flagsState(.combinedSessionState)
    .intersection([.maskCommand, .maskAlternate, .maskControl, .maskShift]) == [.maskCommand, .maskAlternate]
}

// MARK: - The Mac's health

struct MacHealth {
  struct Battery: Equatable { var percent: Int; var charging: Bool }
  var heat: () -> ProcessInfo.ThermalState = { ProcessInfo.processInfo.thermalState }
  /// Nil on a Mac without a battery.
  var battery: () -> Battery? = MacHealth.readBattery
  static func readBattery() -> Battery? {
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
      let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
    else { return nil }
    for source in sources {
      guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
        d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
        let now = d[kIOPSCurrentCapacityKey] as? Int, let full = d[kIOPSMaxCapacityKey] as? Int, full > 0
      else { continue }
      return Battery(percent: now * 100 / full, charging: d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue)
    }
    return nil
  }
}

/// Decides when the Mac's state is worth a reaction, so she mentions it once and not all day.
struct MacFeelings {
  enum Feeling { case hot, tired }
  private var lastHot = -Double.infinity
  private var saidTired = false
  mutating func feel(heat: ProcessInfo.ThermalState, battery: MacHealth.Battery?, at time: Double) -> Feeling? {
    if let battery {
      if battery.charging || battery.percent > 30 { saidTired = false }
      if !battery.charging, battery.percent <= 20, !saidTired {
        saidTired = true
        return .tired
      }
    }
    if heat == .serious || heat == .critical, time - lastHot >= 3600 {
      lastHot = time
      return .hot
    }
    return nil
  }
}

// MARK: - Your week together

/// Last week, from the journal's finished days.
struct WeekRecap: Equatable {
  /// The first day, which also says which recap you've already seen.
  let key: String
  let start: Date
  /// Focus minutes for each of the seven days.
  let focus: [Int]
  let totals: [Journal.Moment: Int]
  let dream: String?
  /// Focus minutes compared with the week before, when there was one.
  let change: Int?
  func count(_ m: Journal.Moment) -> Int { totals[m] ?? 0 }
  static func last(
    history: [String: [String: Int]], dreams: [Dream], now: Date = Date(), calendar: Calendar = .current
  ) -> WeekRecap? {
    guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start,
      let start = calendar.date(byAdding: .day, value: -7, to: thisWeek),
      let before = calendar.date(byAdding: .day, value: -14, to: thisWeek)
    else { return nil }
    func keys(_ from: Date) -> [String] {
      (0..<7).map { Journal.key(calendar.date(byAdding: .day, value: $0, to: from)!) }
    }
    let days = keys(start), earlier = keys(before)
    // One day isn't a week worth summing up.
    guard days.filter({ history[$0]?.isEmpty == false }).count >= 2 else { return nil }
    func sum(_ m: Journal.Moment, _ keys: [String]) -> Int { keys.reduce(0) { $0 + (history[$1]?[m.rawValue] ?? 0) } }
    // Her best dream is the one about your fullest day.
    let best = dreams.filter { days.contains($0.day) }.max {
      (history[$0.day]?.values.reduce(0, +) ?? 0) < (history[$1.day]?.values.reduce(0, +) ?? 0)
    }
    let had = earlier.contains { history[$0]?.isEmpty == false }
    return WeekRecap(
      key: days[0], start: start, focus: days.map { history[$0]?[Journal.Moment.focusMinutes.rawValue] ?? 0 },
      totals: Dictionary(uniqueKeysWithValues: Journal.Moment.allCases.map { ($0, sum($0, days)) }),
      dream: best?.text, change: had ? sum(.focusMinutes, days) - sum(.focusMinutes, earlier) : nil)
  }
  /// "25 more focus minutes than the week before."
  var comparison: String? {
    guard let change, change != 0 else { return nil }
    return "\(abs(change)) \(change > 0 ? "more" : "fewer") focus minute\(abs(change) == 1 ? "" : "s") than the week before."
  }
  var range: String {
    let end = Calendar.current.date(byAdding: .day, value: 6, to: start)!
    return (start..<end).formatted(.interval.month(.abbreviated).day())
  }
}

// MARK: - Your own artwork

/// Frames in Application Support replace the built-in ones on this Mac only. They are never
/// part of the app or a download. `Tools/use-artwork.sh` puts them there.
enum Artwork {
  static var folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("meme/Art", isDirectory: true)
  static func load(_ name: String) -> (NSImage, NSBitmapImageRep)? {
    let own = folder.appendingPathComponent(name + ".png")
    return read(own) ?? Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Art").flatMap(read)
  }
  /// Only a 192×208 picture fits the companion, so anything else is skipped.
  private static func read(_ url: URL) -> (NSImage, NSBitmapImageRep)? {
    guard let data = try? Data(contentsOf: url), let image = NSImage(data: data), let mask = NSBitmapImageRep(data: data),
      mask.pixelsWide == 192, mask.pixelsHigh == 208
    else { return nil }
    return (image, mask)
  }
}

// MARK: - Lines

struct DeskVoice {
  let laserLost, perched, tumble, hot, tired: String
  var all: [String] { [laserLost, perched, tumble, hot, tired] }
}

extension CompanionKind {
  var deskVoice: DeskVoice {
    switch self {
    case .meme:
      return DeskVoice(
        laserLost: "Where did it go? I had it.", perched: "Best seat in the house.", tumble: "I meant to do that.",
        hot: "It’s toasty up here. Close something?", tired: "Battery’s low. So am I. *yawn*")
    case .corgi:
      return DeskVoice(
        laserLost: "Red dot? Red dot! Where?", perched: "Look how tall I am!", tumble: "Again! Again!",
        hot: "*pant pant* Warm in here!", tired: "Battery’s sleepy. Charger walk?")
    case .rabbit:
      return DeskVoice(
        laserLost: "Oh. It hopped away.", perched: "It’s quiet up here.", tumble: "Oof. Soft landing.",
        hot: "A little warm. Rest a moment?", tired: "The battery needs a nap too.")
    case .fox:
      return DeskVoice(
        laserLost: "Clever dot. I’ll find you.", perched: "I see everything from here.", tumble: "You saw nothing.",
        hot: "Something’s working too hard.", tired: "Low battery. Plug in, quietly.")
    case .groot:
      return DeskVoice(
        laserLost: "I am Groot? (Where is the light?)", perched: "I am Groot! (So tall!)", tumble: "I am Groot. (Ow.)",
        hot: "I am Groot. (Too sunny.)", tired: "I am… Groot. (Battery low.)")
    case .ironman:
      return DeskVoice(
        laserLost: "Target lost. Recalibrating.", perched: "Nice view. I approve.", tumble: "Landing needs work.",
        hot: "Running hot. Ease off the throttle.", tired: "Power’s low. Even I recharge.")
    case .spiderman:
      return DeskVoice(
        laserLost: "Hey, where’d the dot go?", perched: "Now this is a rooftop.", tumble: "I’m okay! Totally planned.",
        hot: "Whew, warm in this suit.", tired: "Low battery. Same, honestly.")
    case .car:
      return DeskVoice(
        laserLost: "Lost it on the last bend.", perched: "Rooftop parking!", tumble: "Suspension’s fine!",
        hot: "Engine’s warm. Pull over a bit?", tired: "Low charge. Find a station?")
    case .plane:
      return DeskVoice(
        laserLost: "Lost visual on the target.", perched: "Smooth landing on runway one.", tumble: "Bumpy landing!",
        hot: "Engine temperature’s climbing.", tired: "Fuel’s low. Time to plug in.")
    case .ship:
      return DeskVoice(
        laserLost: "The beacon’s gone dark.", perched: "High tide today!", tumble: "Man overboard!",
        hot: "Boiler’s running hot, captain.", tired: "Low on steam. Make for the charger.")
    case .formula:
      return DeskVoice(
        laserLost: "Lost the racing line.", perched: "Pole position.", tumble: "Off the track! Rejoining.",
        hot: "Temps are high. Lift and coast.", tired: "Battery’s low. Box, box.")
    case .spaceship:
      return DeskVoice(
        laserLost: "The red star vanished.", perched: "Docked at the window station.", tumble: "Gravity. Noted.",
        hot: "Hull’s heating up.", tired: "Power reserves low.")
    case .satellite:
      return DeskVoice(
        laserLost: "Signal lost.", perched: "Holding a lower orbit.", tumble: "Unplanned re-entry.",
        hot: "Thermal reading: high.", tired: "Battery low. Suggest solar, or a cable.")
    }
  }
}
