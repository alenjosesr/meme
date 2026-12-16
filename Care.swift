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
  /// 1.8: step away during video calls and full-screen apps.
  @Published var mannerly: Bool { didSet { save(mannerly, "mannerly") } }
  @Published var trails: Bool { didSet { save(trails, "trails") } }
  @Published var dancesToMusic: Bool { didSet { save(dancesToMusic, "dancesToMusic") } }
  /// 1.8: guard a treat during focus; opening a distracting app costs a bite.
  @Published var guardTreat: Bool { didSet { save(guardTreat, "guardTreat") } }
  /// Bundle identifiers of apps that count as distractions during focus.
  @Published var distractions: [String] { didSet { save(distractions, "distractions") } }
  /// 1.9: learn the hours you usually work, and greet / wind down with you.
  @Published var learnRhythm: Bool { didSet { save(learnRhythm, "learnRhythm") } }
  /// 2.0: chat and dreams written by Apple Intelligence, when available.
  @Published var smartChat: Bool { didSet { save(smartChat, "smartChat") } }
  /// 2.2: sit on the front window, chase the ⌥⌘ laser, and react to the Mac's heat and battery.
  @Published var perches: Bool { didSet { save(perches, "perches") } }
  @Published var laser: Bool { didSet { save(laser, "laser") } }
  @Published var feelsMac: Bool { didSet { save(feelsMac, "feelsMac") } }
  /// 2.1.1: once a day, ask GitHub whether a newer meme is out.
  @Published var checkUpdates: Bool { didSet { save(checkUpdates, "checkUpdates") } }
  /// 1.9: where the companion settles during focus, once you've taught it.
  @Published var focusSpot: FocusSpot? {
    didSet {
      if let spot = focusSpot, let data = try? JSONEncoder().encode(spot) {
        save(data, "focusSpot")
      } else {
        defaults.removeObject(forKey: "focusSpot")
        changed?()
      }
    }
  }
  init(defaults: UserDefaults) {
    self.defaults = defaults
    defaults.register(defaults: [
      "chatter": Chatter.sometimes.rawValue, "petSize": Size.medium.rawValue,
      "openHomeAtLaunch": true, "holdDuringFocus": true, "keepOnDesktop": true,
      "mannerly": true, "trails": true, "dancesToMusic": true, "guardTreat": true,
      "learnRhythm": true, "smartChat": true, "checkUpdates": true,
      "perches": true, "laser": true, "feelsMac": true,
    ])
    perches = defaults.bool(forKey: "perches")
    laser = defaults.bool(forKey: "laser")
    feelsMac = defaults.bool(forKey: "feelsMac")
    checkUpdates = defaults.bool(forKey: "checkUpdates")
    learnRhythm = defaults.bool(forKey: "learnRhythm")
    smartChat = defaults.bool(forKey: "smartChat")
    focusSpot = defaults.data(forKey: "focusSpot").flatMap { try? JSONDecoder().decode(FocusSpot.self, from: $0) }
    mannerly = defaults.bool(forKey: "mannerly")
    trails = defaults.bool(forKey: "trails")
    dancesToMusic = defaults.bool(forKey: "dancesToMusic")
    guardTreat = defaults.bool(forKey: "guardTreat")
    distractions = defaults.stringArray(forKey: "distractions") ?? []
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
  /// 1.9: minutes after midnight for a daily reminder ("every day at 3 pm"). Uses `fireDate`
  /// for the next time it's due.
  var dailyAt: Int?
  /// The next time after `date` that a clock time (minutes after midnight) comes round.
  static func next(_ minuteOfDay: Int, after date: Date = Date()) -> Date {
    let cal = Calendar.current
    let start = cal.startOfDay(for: date)
    var when = cal.date(byAdding: .minute, value: minuteOfDay, to: start)!
    if when <= date { when = cal.date(byAdding: .day, value: 1, to: when)! }
    return when
  }

  /// Longest gap for a repeating reminder (10 hours) and for a one-time note (24 hours).
  static let maxRepeatMinutes = 600
  static let maxNoteMinutes = 1440
  var maxMinutes: Int { fireDate == nil ? Self.maxRepeatMinutes : Self.maxNoteMinutes }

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
    r.minutes = min(r.maxMinutes, max(1, r.minutes))
    items.append(r)
    remaining[r.id] = Double(r.minutes * 60)
    save()
    return r
  }
  func update(_ r: CareReminder) {
    guard let i = items.firstIndex(where: { $0.id == r.id }) else { return }
    var r = r
    r.title = String(r.title.prefix(60))
    r.minutes = min(r.maxMinutes, max(1, r.minutes))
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
    guard var r = item(id) else { return }
    if let daily = r.dailyAt, let i = items.firstIndex(where: { $0.id == id }) {
      // Daily reminders come back tomorrow at the same time.
      due.removeAll { $0 == id }
      r.fireDate = CareReminder.next(daily)
      items[i] = r
      save()
    } else if r.fireDate != nil {
      remove(id)
    } else {
      restart(id)
    }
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
  /// Seconds until a reminder is due: wall clock for one-time notes, desk time for repeating ones.
  func secondsLeft(_ r: CareReminder, now: Date = Date()) -> Double {
    if due.contains(r.id) { return -1 }
    if let date = r.fireDate { return date.timeIntervalSince(now) }
    return remaining[r.id] ?? Double(r.minutes * 60)
  }
  /// Enabled reminders, soonest first. Anything already waiting comes first.
  func upcoming(now: Date = Date()) -> [CareReminder] {
    items.filter(\.enabled)
      .map { ($0, secondsLeft($0, now: now)) }
      .sorted { $0.1 < $1.1 }
      .map(\.0)
  }
  /// "in 44 min", "at 5:00 PM" or "tomorrow at 9:00 AM", for a spoken answer.
  func when(_ r: CareReminder) -> String {
    if due.contains(r.id) { return "now" }
    if let date = r.fireDate {
      let time = date.formatted(date: .omitted, time: .shortened)
      return (Calendar.current.isDateInToday(date) ? "at " : "tomorrow at ") + time
    }
    return "in " + durationText(max(1, Int(ceil((remaining[r.id] ?? 0) / 60))))
  }
  func caption(_ r: CareReminder) -> String {
    if !r.enabled { return "Off" }
    if due.contains(r.id) { return "Waiting to tell you" }
    if let date = r.fireDate {
      let time = date.formatted(date: .omitted, time: .shortened)
      if r.dailyAt != nil { return "Every day at " + time }
      let today = Calendar.current.isDateInToday(date)
      return (today ? "Once at " : "Tomorrow at ") + time
    }
    let mins = max(1, Int(ceil((remaining[r.id] ?? 0) / 60)))
    return "Every \(durationText(r.minutes)) · next in \(durationText(mins))"
  }
}

final class FocusSession: ObservableObject {
  /// 2.1.1: any length from 5 minutes to 3 hours; the last one chosen is remembered.
  static let lengths = 5...180
  static let presets = [15, 25, 50, 90]
  @Published private(set) var length: Int
  private let defaults: UserDefaults?
  init(defaults: UserDefaults? = nil) {
    self.defaults = defaults
    let saved = defaults?.integer(forKey: "focusLength") ?? 0
    length = Self.lengths.contains(saved) ? saved : 25
  }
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
  func setLength(_ minutes: Int) {
    guard !active else { return }
    length = min(max(minutes, Self.lengths.lowerBound), Self.lengths.upperBound)
    defaults?.set(length, forKey: "focusLength")
  }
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
  /// 1.9: finished days, keyed like `Journal.key`, kept for 30 days.
  @Published private(set) var history: [String: [String: Int]] = [:]
  /// 2.2: the last week whose recap you've closed (`WeekRecap.key`).
  @Published private(set) var recapSeen: String?
  func closeRecap(_ key: String) {
    recapSeen = key
    defaults.set(key, forKey: "journal.recapSeen")
  }
  private(set) var day: String
  private var happinessDate: Date
  private let defaults: UserDefaults
  init(defaults: UserDefaults) {
    self.defaults = defaults
    day = Self.key(Date())
    recapSeen = defaults.string(forKey: "journal.recapSeen")
    let savedDay = defaults.string(forKey: "journal.day")
    history = defaults.dictionary(forKey: "journal.history") as? [String: [String: Int]] ?? [:]
    let saved = defaults.dictionary(forKey: "journal.today") as? [String: Int] ?? [:]
    today = savedDay == day ? saved : [:]
    happiness = defaults.object(forKey: "journal.happiness") as? Double ?? 70
    happinessDate = defaults.object(forKey: "journal.happinessDate") as? Date ?? Date()
    decay()
    // A day that ended while the app was closed still goes into the history.
    if let savedDay, savedDay != day, !saved.isEmpty { archive(savedDay, saved) }
  }
  static func key(_ date: Date) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return "\(c.year!)-\(c.month!)-\(c.day!)"
  }
  static func date(fromKey key: String) -> Date? {
    let parts = key.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return nil }
    return Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
  }
  static func key(daysAgo: Int, from date: Date = Date()) -> String {
    key(Calendar.current.date(byAdding: .day, value: -daysAgo, to: date)!)
  }
  /// Stores a finished day and forgets anything older than 30 days.
  func archive(_ key: String, _ counts: [String: Int]) {
    history[key] = counts
    let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
    history = history.filter { (Self.date(fromKey: $0.key) ?? .distantPast) >= cutoff }
    defaults.set(history, forKey: "journal.history")
  }
  func forgetHistory() {
    history = [:]
    defaults.removeObject(forKey: "journal.history")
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
      if !today.isEmpty { archive(day, today) }
      day = k
      today = [:]
      save()
    }
  }
  private func save() {
    defaults.set(day, forKey: "journal.day")
    defaults.set(today, forKey: "journal.today")
    defaults.set(happiness, forKey: "journal.happiness")
    defaults.set(happinessDate, forKey: "journal.happinessDate")
  }
  /// Treats a day, shared by every companion (`Companion.treat`).
  static let treatsPerDay = 6
  var treatsLeft: Int { max(0, Self.treatsPerDay - count(.treats)) }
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

/// 2.1.1: "focus for 40 minutes", "an hour of focus", "1.5 hours". Nil when no length is given.
func focusMinutes(in input: String) -> Int? {
  let lower = input.lowercased()
  if lower.range(of: "\\b(an|one) hour\\b", options: .regularExpression) != nil { return 60 }
  if lower.range(of: "\\bhalf(?: an)? hour\\b", options: .regularExpression) != nil { return 30 }
  guard let r = lower.range(of: "(\\d+(?:\\.\\d+)?)\\s*(minutes?|mins?|m|hours?|hrs?|h)\\b", options: .regularExpression)
  else { return nil }
  let match = String(lower[r])
  let number = Double(match.prefix { $0.isNumber || $0 == "." }) ?? 0
  let minutes = Int((match.contains("h") ? number * 60 : number).rounded())
  return minutes > 0 ? minutes : nil
}

/// Reads "remind me to stretch every 30 minutes" or "remind me in 10 minutes to call mom".
func parseReminder(_ input: String, now: Date = Date()) -> CareReminder? {
  let text = input.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
  let lower = text.lowercased()
  guard let start = lower.range(of: "remind me") else { return nil }
  var rest = String(text[start.upperBound...]).trimmingCharacters(in: .whitespaces)
  // 2.0: "every hour", "hourly" and "every half hour" need no number.
  for (pattern, plain) in [
    ("\\bevery half(?: an)? hour\\b", "every 30 minutes"), ("\\bevery (?:hour|hr)\\b", "every 1 hour"),
    ("\\bhourly\\b", "every 1 hour"), ("\\bevery minute\\b", "every 1 minute"),
  ] {
    rest = rest.replacingOccurrences(of: pattern, with: plain, options: [.regularExpression, .caseInsensitive])
  }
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
  // 1.9: clock times. "every day at 9am to stretch", "to call mom at 3:30 pm", "at noon to eat".
  let clock = "(noon|midnight|\\d{1,2}(?::\\d{2})?\\s*(?:am|pm|a\\.?m\\.?|p\\.?m\\.?)?)"
  let daily = "(?:every day|daily|each day)"
  func daySchedule(_ title: String, _ time: String) -> CareReminder? {
    guard let at = clockMinutes(time) else { return nil }
    return CareReminder(
      title: tidy(title), symbol: "sun.max.fill", minutes: 1440,
      fireDate: CareReminder.next(at, after: now), dailyAt: at)
  }
  func once(_ title: String, _ time: String) -> CareReminder? {
    guard let at = clockMinutes(time) else { return nil }
    let when = CareReminder.next(at, after: now)
    return CareReminder(
      title: tidy(title), symbol: "clock.fill",
      minutes: max(1, Int(ceil(when.timeIntervalSince(now) / 60))), fireDate: when)
  }
  if let g = match("^\(daily) at \(clock) to (.+)$") { return daySchedule(g[1], g[0]) }
  if let g = match("^to (.+?) \(daily) at \(clock)$") { return daySchedule(g[0], g[1]) }
  if let g = match("^at \(clock) \(daily) to (.+)$") { return daySchedule(g[1], g[0]) }
  if let g = match("^at \(clock) to (.+)$") { return once(g[1], g[0]) }
  if let g = match("^to (.+?) at \(clock)$") { return once(g[0], g[1]) }
  return nil
}

/// Minutes after midnight for "3pm", "3:30 pm", "15:00", "noon" or "midnight".
/// Without am/pm, an hour from 1 to 11 means whichever of the morning or afternoon comes next.
func clockMinutes(_ text: String, now: Date = Date()) -> Int? {
  let t = text.lowercased().replacingOccurrences(of: ".", with: "").replacingOccurrences(of: " ", with: "")
  if t == "noon" { return 12 * 60 }
  if t == "midnight" { return 0 }
  let pm = t.hasSuffix("pm"), am = t.hasSuffix("am")
  let digits = (pm || am) ? String(t.dropLast(2)) : t
  let parts = digits.split(separator: ":")
  guard let h = Int(parts.first ?? ""), (0...23).contains(h) else { return nil }
  let m = parts.count > 1 ? Int(parts[1]) ?? -1 : 0
  guard (0...59).contains(m) else { return nil }
  if pm || am {
    guard (1...12).contains(h) else { return nil }
    return ((h % 12) + (pm ? 12 : 0)) * 60 + m
  }
  if (1...11).contains(h) {
    let c = Calendar.current.dateComponents([.hour, .minute], from: now)
    let current = c.hour! * 60 + c.minute!
    let morning = h * 60 + m
    return morning > current ? morning : (morning + 12 * 60 > current ? morning + 12 * 60 : morning)
  }
  return h * 60 + m
}

/// "45 min", "2 hr", "1 hr 30 min".
func durationText(_ minutes: Int) -> String {
  let h = minutes / 60, m = minutes % 60
  if h == 0 { return "\(m) min" }
  return m == 0 ? "\(h) hr" : "\(h) hr \(m) min"
}

private func tidy(_ s: String) -> String {
  let t = s.trimmingCharacters(in: .whitespaces)
  return t.prefix(1).uppercased() + t.dropFirst()
}
