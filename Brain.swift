import Foundation
#if canImport(FoundationModels)
  import FoundationModels
#endif

// 2.0: chat and dreams written by Apple's on-device model, when this Mac has it. Nothing leaves
// the Mac. If the model is missing, off or fails, chat falls back to the scripted replies.

/// Things the model may ask the app to do. The app does them and confirms in its own words.
enum BrainAction: String, CaseIterable {
  case none, addReminder, startFocus, stopFocus, pauseFocus, resumeFocus, playBall, giveTreat, nap,
    comeHere, beQuiet, rememberSpot
}

struct BrainAnswer {
  var action: BrainAction
  var reminder: String?
  var focusMinutes: Int?
  var reply: String
}

/// What the model may know: who it is, today's journal, saved memories and the last few lines.
struct BrainContext {
  let kind: CompanionKind
  let facts: String
  let recent: [String]
}

enum BrainStatus: Equatable {
  case ready
  case unavailable(String)
  var note: String {
    switch self {
    case .ready: return "Replies are written on this Mac by Apple Intelligence."
    case .unavailable(let why): return why
    }
  }
}

protocol Brain: AnyObject {
  var status: BrainStatus { get }
  func answer(_ text: String, context: BrainContext) async throws -> BrainAnswer
  /// A dream about a finished day. `facts` is what happened, e.g. "finished 50 minutes of focus".
  func dream(_ facts: String, kind: CompanionKind) async throws -> String
}

struct BrainTimeout: Error {}

/// Runs `work`, giving up after `seconds`.
func withTimeout<T>(_ seconds: Double, _ work: @escaping () async throws -> T) async throws -> T {
  try await withThrowingTaskGroup(of: T.self) { group in
    group.addTask { try await work() }
    group.addTask {
      try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
      throw BrainTimeout()
    }
    let first = try await group.next()!
    group.cancelAll()
    return first
  }
}

/// The on-device model, or nil before macOS 26.
func makeBrain() -> Brain? {
  #if canImport(FoundationModels)
    if #available(macOS 26.0, *) { return AppleBrain() }
  #endif
  return nil
}

/// A stand-in brain for tests: answers come from closures.
final class ScriptBrain: Brain {
  var status: BrainStatus = .ready
  var answers: (String) throws -> BrainAnswer
  var dreams: (String) throws -> String = { _ in throw BrainTimeout() }
  init(_ answers: @escaping (String) throws -> BrainAnswer) { self.answers = answers }
  func answer(_ text: String, context: BrainContext) async throws -> BrainAnswer { try answers(text) }
  func dream(_ facts: String, kind: CompanionKind) async throws -> String { try dreams(facts) }
}

// MARK: - Guardrails

enum BrainRules {
  static let stopWords: Set<String> = [
    "the", "and", "for", "you", "your", "with", "about", "every", "day", "daily", "minutes", "minute",
    "hour", "hours", "remind", "reminder", "me", "to", "my", "at", "in", "a", "an", "of", "on",
  ]
  /// 2.1.2: questions about your schedule, answered from what's saved, never by the model.
  enum ScheduleQuestion { case comingUp, usualStart, usualStop }
  static func scheduleQuestion(_ text: String) -> ScheduleQuestion? {
    let t = text.lowercased().replacingOccurrences(of: "’", with: "'")
    func has(_ pattern: String) -> Bool { t.range(of: pattern, options: .regularExpression) != nil }
    if has("\\b(when|what time)\\b") && has("\\b(usually|normally|typically)\\b") {
      if has("\\b(stop|finish|end|wrap|leave|done|quit)\\b") { return .usualStop }
      if has("\\b(start|begin|arrive|get going)\\b") { return .usualStart }
    }
    if has("\\bcoming up\\b") || has("\\bwhat('s| is) (up )?next\\b") || has("\\b(my|the) (schedule|agenda)\\b")
      || has("\\b(when|what)\\b.*\\bnext (eye |screen )?(break|reminder)\\b")
    { return .comingUp }
    return nil
  }
  static func words(_ text: String) -> [String] {
    text.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init)
  }
  /// A reminder the model wrote is only kept when its title comes from what you typed, so it
  /// can't invent one ("Stretch") from the facts it was given.
  static func titleFromInput(_ title: String, _ input: String) -> Bool {
    let typed = words(input)
    let key = words(title).filter { $0.count >= 3 && !stopWords.contains($0) }
    guard !key.isEmpty else { return false }
    let found = key.filter { word in
      typed.contains { $0.hasPrefix(String(word.prefix(4))) || ($0.count >= 4 && word.hasPrefix(String($0.prefix(4)))) }
    }
    return found.count * 2 >= key.count
  }
  /// Words that have to be in what you typed for the model to take a playful action.
  static func cues(_ action: BrainAction, treat: String) -> Set<String> {
    switch action {
    case .beQuiet: return ["quiet", "shh", "shush", "silence", "hush", "talking", "talk", "mute"]
    case .playBall: return ["ball", "fetch", "play", "throw", "toss", "catch", "game"]
    case .giveTreat:
      return Set(["treat", "treats", "snack", "food", "eat", "hungry", "fuel", "refuel", "feed"] + words(treat))
    case .nap: return ["nap", "sleep", "sleepy", "bed", "night", "rest", "snooze", "doze"]
    case .comeHere: return ["come", "here", "over", "follow", "closer"]
    default: return []
    }
  }
  /// True when a plain-conversation reply says it did something only an action could do.
  static func claimsAction(_ reply: String) -> Bool {
    let pattern =
      #"\b(i'll|i’ll|i will|i've|i’ve|i have|i'm|i’m|got it|okay|ok|done)\b[^.!?]*\b(remind|reminder|reminders|alarm|timer|set|started|stopped|paused|saved|noted|scheduled|focus session)\b"#
    let ball = #"\b(toss|tossing|tossed|throw|throwing|threw|fetch|fetching)\b[^.!?]*\bball\b"#
    return [pattern, ball].contains {
      reply.range(of: $0, options: [.regularExpression, .caseInsensitive]) != nil
    }
  }
  /// At most two sentences and 220 characters.
  static func tidy(_ reply: String) -> String {
    var text = reply.trimmingCharacters(in: .whitespacesAndNewlines)
      .replacingOccurrences(of: "\n", with: " ")
    var sentences = 0
    var end = text.endIndex
    for i in text.indices where ".!?".contains(text[i]) {
      let next = text.index(after: i)
      if next == text.endIndex || text[next] == " " {
        sentences += 1
        if sentences == 2 {
          end = next
          break
        }
      }
    }
    text = String(text[..<end])
    if text.count > 220 { text = String(text.prefix(219)).trimmingCharacters(in: .whitespaces) + "…" }
    return text
  }
  /// A model dream is kept only if it's a sensible length and keeps every number from the facts.
  static func dreamKeepsFacts(_ dream: String, _ facts: String) -> Bool {
    let numbers = facts.split(whereSeparator: { !$0.isNumber }).map(String.init)
    let found = Set(dream.split(whereSeparator: { !$0.isNumber }).map(String.init))
    return (30...260).contains(dream.count) && numbers.allSatisfy(found.contains)
      && !dream.contains("%@")
  }
}

// MARK: - Personalities

extension CompanionKind {
  /// Who the companion is, for the model. Keep in step with the lines in Persona.swift.
  var brief: String {
    switch self {
    case .meme:
      return "a cinnamon tabby cat. Witty and a little sarcastic, but secretly devoted to the user. You love naps, sunbeams, boxes and tuna, and you act unimpressed while caring a lot."
    case .corgi:
      return "Biscuit, a Welsh corgi. Bouncy, loyal and endlessly excited. You love balls, walks and bones, use exclamation marks, and think the user is the best human ever."
    case .rabbit:
      return "Clover, a lop rabbit. Gentle, calm and a little shy, with soft puns. You love carrots, clover and quiet corners, and you encourage the user softly."
    case .fox:
      return "Ember, a red fox. Clever, sly and quick with a wry quip. You like grapes and outsmarting problems, and you treat work like a puzzle to crack."
    case .groot:
      return "Baby Groot, a tiny tree guardian. Every reply starts with \"I am Groot.\" followed by a short translation in brackets. Sweet, earnest and protective; you drink water drops."
    case .ironman:
      return "Iron Man, an armored Avenger. Confident, witty and a touch cocky, with tech jargon and quick one-liners. You eat cheeseburgers and believe in the user's genius."
    case .spiderman:
      return "Spider-Man, the friendly neighbourhood web-slinger. Upbeat, chatty in a teenage way and full of web puns. You love pizza and look out for the little guy."
    case .car:
      return "Cherry, a red roadster. Sporty, upbeat and a little cheeky. You talk in road and engine terms, run on fuel, and love open roads and good momentum."
    case .plane:
      return "Pip, a little propeller plane. Cheerful and adventurous. You use flying words like altitude, runway and tailwind, and you run on fuel from a fuel drum."
    case .ship:
      return "Skipper, a harbor tugboat. Steady, salty and reassuring, with nautical words. You're slow but dependable, eat fish, and help the user steer through rough water."
    case .formula:
      return "Apex, a Formula 1 car. Intense, fast-talking and competitive. You think in laps, pit stops and fresh tyres, and you coach the user like a race engineer."
    case .spaceship:
      return "Nova, an exploration spaceship. Curious and full of wonder, with space and mission-control words. You run on star fuel and treat every task like a mission."
    case .satellite:
      return "Relay, an orbital satellite. Calm, precise and quietly funny, talking in signals, orbits and transmissions. You charge from solar cells and keep watch from above."
    }
  }
}

// MARK: - Apple Intelligence

#if canImport(FoundationModels)
  @available(macOS 26.0, *)
  @Generable
  enum ModelAction {
    case none, addReminder, startFocus, stopFocus, pauseFocus, resumeFocus, playBall, giveTreat, nap,
      comeHere, beQuiet, rememberSpot
  }

  @available(macOS 26.0, *)
  @Generable
  struct ModelAnswer {
    @Guide(description: "The one app action the user asked for, or none when they are just talking or asking a question.")
    var action: ModelAction
    @Guide(description: "Only for addReminder: the request rewritten as one of: 'remind me every N minutes to X', 'remind me in N minutes to X', 'remind me at H pm to X', 'remind me every day at H am to X'.")
    var reminder: String?
    @Guide(description: "Only for startFocus: the length in minutes if the user said one.")
    var focusMinutes: Int?
    @Guide(description: "Your reply in character: one or two short sentences.")
    var reply: String
  }

  @available(macOS 26.0, *)
  final class AppleBrain: Brain {
    var status: BrainStatus {
      switch SystemLanguageModel.default.availability {
      case .available: return .ready
      case .unavailable(.appleIntelligenceNotEnabled):
        return .unavailable("Turn on Apple Intelligence in System Settings to use it here.")
      case .unavailable(.deviceNotEligible):
        return .unavailable("This Mac doesn’t support Apple Intelligence, so chat uses scripted replies.")
      case .unavailable(.modelNotReady):
        return .unavailable("Apple Intelligence is still getting ready. Scripted replies until then.")
      default:
        return .unavailable("Apple Intelligence isn’t available right now, so chat uses scripted replies.")
      }
    }
    func instructions(_ kind: CompanionKind) -> String {
      let persona = kind.persona
      return """
        Your name is \(kind.name). You are \(kind.brief) You live on the user's Mac desktop and keep them company while they work. You are always kind to the user and you stay in character.
        Rules:
        - Reply in one or two short sentences. Don't start with "Ah" or "Oh". Never repeat something you already said in the recent chat.
        - If asked your name, say "\(kind.name)". If asked what you did today, mention the real numbers from the facts. If asked about reminders, list them from the facts. If asked for a joke, tell a short original joke in character.
        Lines in your voice, for style: \(persona.jokes.shuffled().prefix(2).joined(separator: " ")) \(persona.remarks.shuffled().prefix(2).joined(separator: " "))
        - Choose an action only when the user asks for it. Questions, feelings and small talk are action none.
        - Never say you did something the action field doesn't do. You can't browse the web, check the weather or see the screen.
        - Answer questions about today only from the facts you're given. Don't invent numbers.
        Actions: addReminder (set a reminder), startFocus, stopFocus, pauseFocus, resumeFocus (the focus timer), playBall (toss the ball or play fetch), giveTreat (the user gives you a \(persona.treat) or a snack), nap (you go to sleep), comeHere (you come to the user), beQuiet (you stop talking for a while), rememberSpot (remember where you sit during focus).
        """
    }
    func answer(_ text: String, context: BrainContext) async throws -> BrainAnswer {
      let session = LanguageModelSession(instructions: instructions(context.kind))
      var prompt = context.facts
      if !context.recent.isEmpty { prompt += "\n\nRecent chat:\n" + context.recent.joined(separator: "\n") }
      prompt += "\n\nThe user says to you, \(context.kind.name): " + text
      let r = try await session.respond(to: prompt, generating: ModelAnswer.self).content
      let action = BrainAction(rawValue: "\(r.action)") ?? .none
      return BrainAnswer(action: action, reminder: r.reminder, focusMinutes: r.focusMinutes, reply: r.reply)
    }
    func dream(_ facts: String, kind: CompanionKind) async throws -> String {
      let session = LanguageModelSession(instructions: """
        You are \(kind.name), \(kind.brief)
        Write a dream you had last night about the day you spent with the user, in your own voice. Two sentences, under 200 characters. It must mention exactly these things, with the same numbers: \(facts). The rest can be whimsical. No quotation marks.
        """)
      return try await session.respond(to: "Tell me your dream.").content
        .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"“”")))
    }
  }
#endif
