import AppKit
import ServiceManagement

// Everything meme remembers between launches: preferences, your own reminders,
// focus sessions, today's journal, and the chat transcript shown in My Companion.

final class Prefs: ObservableObject {
  enum Chatter: Int, CaseIterable { case rarely, sometimes, often }
  enum Size: Int, CaseIterable { case small, medium, large }
  private let defaults: UserDefaults
  var changed: (() -> Void)?
  @Published var quiet: Bool { didSet { save(quiet, "quiet") } }
  @Published var spoken: Bool { didSet { save(spoken, "spoken") } }
  @Published var chatter: Chatter { didSet { save(chatter.rawValue, "chatter") } }
  @Published var size: Size { didSet { save(size.rawValue, "petSize") } }
  @Published var openHomeAtLaunch: Bool { didSet { save(openHomeAtLaunch, "openHomeAtLaunch") } }
  @Published var keepOnDesktop: Bool { didSet { save(keepOnDesktop, "keepOnDesktop") } }
  @Published var holdDuringFocus: Bool { didSet { save(holdDuringFocus, "holdDuringFocus") } }
  init(defaults: UserDefaults) {
    self.defaults = defaults
    defaults.register(defaults: [
      "chatter": Chatter.sometimes.rawValue, "petSize": Size.medium.rawValue,
      "openHomeAtLaunch": true, "holdDuringFocus": true, "keepOnDesktop": true,
    ])
    quiet = defaults.bool(forKey: "quiet")
    spoken = defaults.bool(forKey: "spoken")
    chatter = Chatter(rawValue: defaults.integer(forKey: "chatter")) ?? .sometimes
    size = Size(rawValue: defaults.integer(forKey: "petSize")) ?? .medium
    openHomeAtLaunch = defaults.bool(forKey: "openHomeAtLaunch")
    keepOnDesktop = defaults.bool(forKey: "keepOnDesktop")
    holdDuringFocus = defaults.bool(forKey: "holdDuringFocus")
  }
  private func save(_ value: Any, _ key: String) {
    defaults.set(value, forKey: key)
    changed?()
  }
  var scale: CGFloat { [0.78, 1, 1.3][size.rawValue] }
  var remarkGap: ClosedRange<Double> { [180.0...320, 65...125, 35...70][chatter.rawValue] }

  var launchAtLogin: Bool { SMAppService.mainApp.status == .enabled }
  var loginNeedsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }
  func setLaunchAtLogin(_ on: Bool) -> String? {
    do {
      if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
      objectWillChange.send()
      return nil
    } catch {
      objectWillChange.send()
      return error.localizedDescription
    }
  }
}

struct CareReminder: Codable, Identifiable, Equatable {
  var id = UUID()
  var title: String
  var symbol: String
  var minutes: Int
  var enabled = true
  /// Set for a one-time note ("remind me in 10 minutes to…"). Fires by the wall clock.
  var fireDate: Date?

  static let templates: [CareReminder] = [
    CareReminder(title: "Drink some water", symbol: "drop.fill", minutes: 45),
    CareReminder(title: "Stand up and stretch", symbol: "figure.walk", minutes: 60),
    CareReminder(title: "Check your posture", symbol: "chair.lounge.fill", minutes: 30),
    CareReminder(title: "Take a deep breath", symbol: "wind", minutes: 90),
  ]
}

/// Recurring reminders count active desk time, like eye breaks: they pause while you are
/// away, asleep, or in quiet mode. One-time notes follow the wall clock.
final class Reminders: ObservableObject {
  @Published private(set) var items: [CareReminder] = []
  @Published private(set) var remaining: [UUID: Double] = [:]
  private var due: [UUID] = []
  private let defaults: UserDefaults
  init(defaults: UserDefaults) {
    self.defaults = defaults
    if let data = defaults.data(forKey: "careReminders"),
      let saved = try? JSONDecoder().decode([CareReminder].self, from: data)
    {
      items = saved
    }
    for item in items { remaining[item.id] = Double(item.minutes * 60) }
  }
  private func save() {
    if let data = try? JSONEncoder().encode(items) { defaults.set(data, forKey: "careReminders") }
  }
  func item(_ id: UUID) -> CareReminder? { items.first { $0.id == id } }
  @discardableResult func add(_ template: CareReminder) -> CareReminder {
    var r = template
    r.id = UUID()
    r.title = String(r.title.prefix(60))
    r.minutes = min(600, max(1, r.minutes))
    items.append(r)
    remaining[r.id] = Double(r.minutes * 60)
    save()
    return r
  }
  func update(_ r: CareReminder) {
    guard let i = items.firstIndex(where: { $0.id == r.id }) else { return }
    var r = r
    r.title = String(r.title.prefix(60))
    r.minutes = min(600, max(1, r.minutes))
    let intervalChanged = items[i].minutes != r.minutes || items[i].enabled != r.enabled
    items[i] = r
    if intervalChanged { restart(r.id) }
    save()
  }
  func remove(_ id: UUID) {
    items.removeAll { $0.id == id }
    remaining[id] = nil
    due.removeAll { $0 == id }
    save()
  }
  func restart(_ id: UUID) {
    due.removeAll { $0 == id }
    if let r = item(id) { remaining[id] = Double(r.minutes * 60) }
  }
  /// Called after a reminder bubble is answered.
  func complete(_ id: UUID) {
    if item(id)?.fireDate != nil { remove(id) } else { restart(id) }
  }
  func later(_ id: UUID, seconds: Double = 600) {
    due.removeAll { $0 == id }
    guard var r = item(id) else { return }
    if r.fireDate != nil {
      r.fireDate = Date().addingTimeInterval(seconds)
      if let i = items.firstIndex(where: { $0.id == id }) { items[i] = r }
      save()
    } else {
      remaining[id] = seconds
    }
  }
  func trigger(_ id: UUID) { if !due.contains(id) { due.append(id) } }
  func nextDue() -> CareReminder? {
    due.removeAll { id in item(id)?.enabled != true }
    return due.first.flatMap(item)
  }
  func advance(_ elapsed: Double, active: Bool, held: Bool) {
    let now = Date()
    for r in items where r.enabled && !due.contains(r.id) {
      if let date = r.fireDate {
        if now >= date && !held { due.append(r.id) }
        continue
      }
      guard active && !held else { continue }
      let left = (remaining[r.id] ?? Double(r.minutes * 60)) - elapsed
      remaining[r.id] = max(0, left)
      if left <= 0 { due.append(r.id) }
    }
  }
  func caption(_ r: CareReminder) -> String {
    if !r.enabled { return "Off" }
    if due.contains(r.id) { return "Waiting to tell you" }
    if let date = r.fireDate {
      return "Once at " + date.formatted(date: .omitted, time: .shortened)
    }
    let mins = max(1, Int(ceil((remaining[r.id] ?? 0) / 60)))
    return "Every \(r.minutes) min · next in \(mins) min"
  }
}

final class FocusSession: ObservableObject {
  @Published private(set) var length = 25
  @Published private(set) var endDate: Date?
  @Published private(set) var pausedLeft: Double?
  @Published var tickDate = Date()
  var finished: ((Int) -> Void)?
  var active: Bool { endDate != nil || pausedLeft != nil }
  var running: Bool { endDate != nil }
  var left: Double {
    if let p = pausedLeft { return p }
    if let e = endDate { return max(0, e.timeIntervalSince(tickDate)) }
    return Double(length * 60)
  }
  var progress: Double { 1 - left / Double(length * 60) }
  var clock: String {
    let s = Int(ceil(left))
    return String(format: "%d:%02d", s / 60, s % 60)
  }
  func setLength(_ minutes: Int) { if !active { length = minutes } }
  func start() {
    endDate = Date().addingTimeInterval(pausedLeft ?? Double(length * 60))
    pausedLeft = nil
    tickDate = Date()
  }
  func pause() {
    guard running else { return }
    pausedLeft = left
    endDate = nil
  }
  func stop() {
    endDate = nil
    pausedLeft = nil
  }
  func tick(_ date: Date = Date()) {
    guard let e = endDate else { return }
    if Int(tickDate.timeIntervalSinceReferenceDate) != Int(date.timeIntervalSinceReferenceDate) {
      tickDate = date
    }
    if date >= e {
      endDate = nil
      finished?(length)
    }
  }
}

/// Today's moments with meme, and how she is feeling about you.
final class Journal: ObservableObject {
  enum Moment: String, CaseIterable { case breaks, catches, focusMinutes, chats, treats, cares }
  @Published private(set) var today: [String: Int] = [:]
  @Published private(set) var happiness: Double
  private var day: String
  private var happinessDate: Date
  private let defaults: UserDefaults
  init(defaults: UserDefaults) {
    self.defaults = defaults
    day = Self.key(Date())
    let savedDay = defaults.string(forKey: "journal.day")
    today =
      savedDay == day ? (defaults.dictionary(forKey: "journal.today") as? [String: Int] ?? [:]) : [:]
    happiness = defaults.object(forKey: "journal.happiness") as? Double ?? 70
    happinessDate = defaults.object(forKey: "journal.happinessDate") as? Date ?? Date()
    decay()
  }
  static func key(_ date: Date) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return "\(c.year!)-\(c.month!)-\(c.day!)"
  }
  func count(_ m: Moment) -> Int { today[m.rawValue] ?? 0 }
  func record(_ m: Moment, _ amount: Int = 1, joy: Double = 0) {
    rollover()
    today[m.rawValue, default: 0] += amount
    cheer(joy)
  }
  func cheer(_ joy: Double) {
    decay()
    happiness = min(100, max(0, happiness + joy))
    save()
  }
  /// meme slowly misses you while you are apart, but never gives up on you.
  func decay(_ date: Date = Date()) {
    let hours = date.timeIntervalSince(happinessDate) / 3600
    happinessDate = date
    if hours > 0 { happiness = max(12, happiness - hours * 2.5) }
  }
  func rollover() {
    let k = Self.key(Date())
    if k != day {
      day = k
      today = [:]
    }
  }
  private func save() {
    defaults.set(day, forKey: "journal.day")
    defaults.set(today, forKey: "journal.today")
    defaults.set(happiness, forKey: "journal.happiness")
    defaults.set(happinessDate, forKey: "journal.happinessDate")
  }
  var mood: String {
    switch happiness {
    case 85...: return "Over the moon"
    case 65..<85: return "Happy"
    case 45..<65: return "Content"
    case 25..<45: return "A bit lonely"
    default: return "Missing you"
    }
  }
}

final class ChatLog: ObservableObject {
  struct Line: Identifiable, Equatable {
    let id = UUID()
    var kind: CompanionKind = .meme
    let fromMeme: Bool
    let text: String
  }
  @Published private(set) var lines: [Line]
  init(kind: CompanionKind = .meme) {
    lines = [Line(kind:kind,fromMeme:true,text:kind == .meme ? "Hey, human. Toss me a ball?" : kind.hello)]
  }
  func add(fromMeme: Bool, _ text: String, kind: CompanionKind = .meme) {
    lines.append(Line(kind:kind,fromMeme: fromMeme, text: text))
    if lines.count > 200 { lines.removeFirst(lines.count - 200) }
  }
}

/// Reads "remind me to stretch every 30 minutes" or "remind me in 10 minutes to call mom".
func parseReminder(_ input: String) -> CareReminder? {
  let text = input.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
  let lower = text.lowercased()
  guard let start = lower.range(of: "remind me") else { return nil }
  let rest = String(text[start.upperBound...]).trimmingCharacters(in: .whitespaces)
  func minutes(_ amount: String, _ unit: String) -> Int? {
    let words = ["a": 1, "an": 1, "one": 1, "two": 2, "five": 5, "ten": 10, "fifteen": 15,
      "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50]
    guard let n = Int(amount) ?? words[amount.lowercased()] else { return nil }
    return unit.lowercased().hasPrefix("h") ? n * 60 : n
  }
  func match(_ pattern: String) -> [String]? {
    guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
      let m = re.firstMatch(in: rest, range: NSRange(rest.startIndex..., in: rest))
    else { return nil }
    return (1..<m.numberOfRanges).map { i in
      Range(m.range(at: i), in: rest).map { String(rest[$0]) } ?? ""
    }
  }
  let unit = "(min|mins|minute|minutes|hr|hrs|hour|hours)"
  if let g = match("^to (.+?) every (\\w+) \(unit)$"), let m = minutes(g[1], g[2]) {
    return CareReminder(title: tidy(g[0]), symbol: "bell.fill", minutes: m)
  }
  if let g = match("^every (\\w+) \(unit) to (.+)$"), let m = minutes(g[0], g[1]) {
    return CareReminder(title: tidy(g[2]), symbol: "bell.fill", minutes: m)
  }
  if let g = match("^in (\\w+) \(unit) to (.+)$"), let m = minutes(g[0], g[1]) {
    return CareReminder(
      title: tidy(g[2]), symbol: "note.text", minutes: m,
      fireDate: Date().addingTimeInterval(Double(m * 60)))
  }
  if let g = match("^to (.+?) in (\\w+) \(unit)$"), let m = minutes(g[1], g[2]) {
    return CareReminder(
      title: tidy(g[0]), symbol: "note.text", minutes: m,
      fireDate: Date().addingTimeInterval(Double(m * 60)))
  }
  return nil
}

private func tidy(_ s: String) -> String {
  let t = s.trimmingCharacters(in: .whitespaces)
  return t.prefix(1).uppercased() + t.dropFirst()
}
