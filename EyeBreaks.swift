import AppKit
import IOKit
import SwiftUI

final class EyeBreaks: ObservableObject {
  enum Phase { case counting, asking, resting }
  @Published private(set) var enabled: Bool
  @Published private(set) var minutes: Int
  @Published private(set) var phase = Phase.counting
  @Published private(set) var seconds: Int
  private(set) var snoozed = false
  private var remaining: Double
  private var away = false
  private let defaults: UserDefaults
  var finished: (() -> Void)?

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    defaults.register(defaults: ["eyeBreaks.enabled": true, "eyeBreaks.minutes": 20])
    let interval = min(180, max(1, defaults.integer(forKey: "eyeBreaks.minutes")))
    minutes = interval
    enabled = defaults.bool(forKey: "eyeBreaks.enabled")
    seconds = interval * 60
    remaining = Double(interval * 60)
  }
  func setEnabled(_ value: Bool) {
    enabled = value
    defaults.set(value, forKey: "eyeBreaks.enabled")
    reset()
  }
  func setMinutes(_ value: Int) {
    minutes = min(180, max(1, value))
    defaults.set(minutes, forKey: "eyeBreaks.minutes")
    if phase == .counting && !snoozed { reset() }
  }
  private func schedule(_ duration: Int) {
    remaining = Double(duration)
    seconds = duration
  }
  func reset() {
    phase = .counting
    snoozed = false
    schedule(minutes * 60)
  }
  func ask() {
    guard enabled else { return }
    snoozed = false
    phase = .asking
  }
  func start() {
    guard phase == .asking else { return }
    phase = .resting
    schedule(20)
  }
  func snooze() {
    guard phase == .asking else { return }
    phase = .counting
    snoozed = true
    schedule(300)
  }
  func skip() { if phase == .asking { reset() } }
  func advance(_ elapsed: Double, idle: Double, quiet: Bool) {
    guard enabled else { return }
    if phase == .resting {
      remaining -= elapsed
      if remaining <= 0 {
        reset()
        finished?()
      } else {
        seconds = Int(ceil(remaining))
      }
      return
    }
    if idle >= 60 {
      if !away { reset() }
      away = true
      return
    }
    away = false
    guard !quiet, phase == .counting else { return }
    remaining -= elapsed
    seconds = max(0, Int(ceil(remaining)))
    if remaining <= 0 { ask() }
  }
  static func idleSeconds() -> Double {
    let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
    guard service != 0 else { return 0 }
    defer { IOObjectRelease(service) }
    let value =
      IORegistryEntryCreateCFProperty(service, "HIDIdleTime" as CFString, kCFAllocatorDefault, 0)?
      .takeRetainedValue() as? NSNumber
    return (value?.doubleValue ?? 0) / 1_000_000_000
  }
  /// The active companion's name, so the status reads "Nova is offering a break".
  var petName = "meme"
  var status: String {
    if !enabled { return "Reminders are off" }
    switch phase {
    case .asking: return "\(petName) is offering a break"
    case .resting: return "Eye break · \(seconds)s remaining"
    case .counting:
      return "\(snoozed ? "Snoozed" : "Next break") · \(max(1,Int(ceil(Double(seconds)/60)))) min"
    }
  }
}
