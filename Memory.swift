import AppKit

// 1.9: what the companion learns about your day. Everything here stays on this Mac, and every
// piece can be seen and forgotten from the Companion page.

/// 1.9 lines in each companion's voice. The lines themselves live in MemoryVoices.swift.
struct MemoryVoice {
  /// Each has one "%@", replaced by what you did yesterday ("finished 50 minutes of focus").
  let dreams: [String]
  let dreamTeaser: [String]
  let morning: [String]
  let yawn: [String]
  let lateNight: [String]
  let spotAsk: String
  let spotSettle: [String]
}

/// Where the companion settles during focus: a display and a position across its width.
struct FocusSpot: Codable, Equatable {
  var display: UInt32
  /// 0 is the display's left edge, 1 its right edge.
  var x: Double
}

/// The hours you're at your desk, over the last 14 days. After 5 finished days it knows when
/// you usually start and stop.
final class Rhythm: ObservableObject {
  static let minimumDays = 5
  /// Day key → bitmask of the hours you were active.
  @Published private(set) var days: [String: Int]
  private let defaults: UserDefaults
  init(defaults: UserDefaults) {
    self.defaults = defaults
    days = defaults.dictionary(forKey: "rhythm.days") as? [String: Int] ?? [:]
  }
  /// Records activity. Returns true when this is the first active moment of the day.
  @discardableResult func note(_ date: Date = Date()) -> Bool {
    let key = Journal.key(date)
    let hour = Calendar.current.component(.hour, from: date)
    let old = days[key] ?? 0
    let mask = old | (1 << hour)
    guard mask != old else { return false }
    days[key] = mask
    let cutoff = Calendar.current.date(byAdding: .day, value: -14, to: date)!
    days = days.filter { (Journal.date(fromKey: $0.key) ?? .distantPast) >= cutoff }
    defaults.set(days, forKey: "rhythm.days")
    return old == 0
  }
  func reset() {
    days = [:]
    defaults.removeObject(forKey: "rhythm.days")
  }
  /// Finished days with any activity: today doesn't count until it's over.
  func finishedDays(_ now: Date = Date()) -> [Int] {
    let today = Journal.key(now)
    return days.filter { $0.key != today && $0.value != 0 }.map(\.value)
  }
  func learnedDays(_ now: Date = Date()) -> Int { finishedDays(now).count }
  func ready(_ now: Date = Date()) -> Bool { learnedDays(now) >= Self.minimumDays }
  private func median(_ values: [Int]) -> Int? {
    guard !values.isEmpty else { return nil }
    return values.sorted()[values.count / 2]
  }
  /// The hour you usually begin, e.g. 9.
  func usualStart(_ now: Date = Date()) -> Int? {
    guard ready(now) else { return nil }
    return median(finishedDays(now).map { mask in (0..<24).first { mask & (1 << $0) != 0 }! })
  }
  /// The hour you usually finish, e.g. 18 means you're usually done by 6 PM.
  func usualStop(_ now: Date = Date()) -> Int? {
    guard ready(now) else { return nil }
    return median(finishedDays(now).map { mask in (0..<24).last { mask & (1 << $0) != 0 }! + 1 })
  }
  /// For each hour, the share of finished days you were active then.
  func profile(_ now: Date = Date()) -> [Double] {
    let finished = finishedDays(now)
    guard !finished.isEmpty else { return Array(repeating: 0, count: 24) }
    return (0..<24).map { h in
      Double(finished.filter { $0 & (1 << h) != 0 }.count) / Double(finished.count)
    }
  }
  static func hourText(_ hour: Int) -> String {
    let date = Calendar.current.date(bySettingHour: hour % 24, minute: 0, second: 0, of: Date())!
    return date.formatted(.dateTime.hour())
  }
  /// Once-a-day moments (morning greeting, yawn, late nudge) remember the day they happened.
  func done(_ moment: String, _ now: Date = Date()) -> Bool {
    defaults.string(forKey: "rhythm.done." + moment) == Journal.key(now)
  }
  func mark(_ moment: String, _ now: Date = Date()) {
    defaults.set(Journal.key(now), forKey: "rhythm.done." + moment)
  }
}

/// A dream written from a finished day.
struct Dream: Codable, Identifiable, Equatable {
  var id: String { day }
  let day: String
  let text: String
  let companion: String
  var read = false
}

final class DreamDiary: ObservableObject {
  @Published private(set) var dreams: [Dream]
  private let defaults: UserDefaults
  init(defaults: UserDefaults) {
    self.defaults = defaults
    dreams =
      defaults.data(forKey: "dreams").flatMap { try? JSONDecoder().decode([Dream].self, from: $0) }
      ?? []
  }
  /// The newest dream, while it hasn't been read.
  var unread: Dream? { dreams.first.flatMap { $0.read ? nil : $0 } }
  func has(_ day: String) -> Bool { dreams.contains { $0.day == day } }
  /// Writes a dream about a finished day, unless there's nothing to dream about.
  @discardableResult func dream(
    about day: String, counts: [String: Int], kind: CompanionKind
  ) -> Dream? {
    guard !has(day), let clause = Self.clause(counts) else { return nil }
    let template = kind.memoryVoice.dreams.randomElement() ?? "I dreamed we %@."
    let dream = Dream(
      day: day, text: template.replacingOccurrences(of: "%@", with: clause), companion: kind.rawValue)
    dreams.insert(dream, at: 0)
    if dreams.count > 14 { dreams.removeLast(dreams.count - 14) }
    save()
    return dream
  }
  /// 2.0: replaces a dream's text with the model's version, if it hasn't been read yet.
  func rewrite(_ day: String, _ text: String) {
    guard let i = dreams.firstIndex(where: { $0.day == day }), !dreams[i].read else { return }
    dreams[i] = Dream(day: day, text: text, companion: dreams[i].companion)
    save()
  }
  func markRead() {
    guard !dreams.isEmpty, !dreams[0].read else { return }
    dreams[0].read = true
    save()
  }
  func forget() {
    dreams = []
    save()
  }
  private func save() {
    if let data = try? JSONEncoder().encode(dreams) { defaults.set(data, forKey: "dreams") }
  }
  /// The two biggest things you did, e.g. "finished 50 minutes of focus and took 3 eye breaks".
  static func clause(_ counts: [String: Int]) -> String? {
    func plural(_ n: Int, _ one: String, _ many: String) -> String { "\(n) " + (n == 1 ? one : many) }
    let order: [(Journal.Moment, (Int) -> String)] = [
      (.focusMinutes, { "finished " + plural($0, "minute", "minutes") + " of focus" }),
      (.breaks, { "took " + plural($0, "eye break", "eye breaks") }),
      (.cares, { "finished " + plural($0, "reminder", "reminders") }),
      (.catches, { "made " + plural($0, "catch", "catches") }),
      (.treats, { "shared " + plural($0, "treat", "treats") }),
      (.chats, { "chatted " + plural($0, "time", "times") }),
    ]
    let parts = order.compactMap { moment, text in
      (counts[moment.rawValue] ?? 0) > 0 ? text(counts[moment.rawValue]!) : nil
    }
    guard !parts.isEmpty else { return nil }
    return parts.prefix(2).joined(separator: " and ")
  }
}
