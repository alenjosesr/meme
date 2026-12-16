import AppKit
import SwiftUI

// My Companion: the one window for everything — meme's home, chat, focus,
// reminders and settings live side by side in a sidebar.

final class PetPortrait: ObservableObject {
  @Published var frame: NSImage?
  @Published var activity = "At home"
  @Published var sleeping = false
  /// 2.1.2: the last thing said on the desktop. Goes away when it's no longer news.
  @Published private(set) var words: String?
  private var wordsDate = Date.distantPast
  static let wordsLast: TimeInterval = 600
  func heard(_ line: String, at date: Date = Date()) {
    guard line != "…" else { return }
    words = line
    wordsDate = date
  }
  func forgetOldWords(_ date: Date = Date()) {
    if words != nil && date.timeIntervalSince(wordsDate) >= Self.wordsLast { words = nil }
  }
  func update(frame: NSImage?, activity: String, sleeping: Bool) {
    if self.frame !== frame { self.frame = frame }
    if self.activity != activity { self.activity = activity }
    if self.sleeping != sleeping { self.sleeping = sleeping }
  }
}

enum CompanionKind: String, CaseIterable, Identifiable {
  case meme, corgi, rabbit, fox, car, plane, ship, groot, ironman, spiderman, formula, spaceship, satellite
  var id: Self { self }
  var name: String {
    switch self {
    case .groot: return "Baby Groot"
    case .ironman: return "Iron Man"
    case .spiderman: return "Spider-Man"
    case .formula: return "Apex"
    case .spaceship: return "Nova"
    case .satellite: return "Relay"
    case .meme: return "meme"
    case .corgi: return "Biscuit"
    case .rabbit: return "Clover"
    case .fox: return "Ember"
    case .car: return "Cherry"
    case .plane: return "Pip"
    case .ship: return "Skipper"
    }
  }
  var species: String {
    switch self {
    case .groot: return "Tree guardian"
    case .ironman: return "Armored Avenger"
    case .spiderman: return "Web-slinger"
    case .formula: return "Formula 1 car"
    case .spaceship: return "Exploration spaceship"
    case .satellite: return "Orbital satellite"
    case .meme: return "Cinnamon tabby"
    case .corgi: return "Welsh corgi"
    case .rabbit: return "Lop rabbit"
    case .fox: return "Red fox"
    case .car: return "Roadster"
    case .plane: return "Propeller plane"
    case .ship: return "Harbor tugboat"
    }
  }
  /// 2.1.1: one line about who they are, for the chat profile.
  var bio: String {
    switch self {
    case .meme: return "Witty, a little sarcastic, and very fond of the windowsill."
    case .corgi: return "Bouncy, loyal, and sure you're the best human ever."
    case .rabbit: return "Gentle and a little shy. Loves a quiet corner."
    case .fox: return "Clever and sly. Treats your work like a puzzle."
    case .groot: return "Small, earnest, and fiercely protective of you."
    case .ironman: return "Confident, quick with a one-liner, believes in you."
    case .spiderman: return "Upbeat, chatty, and full of web puns."
    case .car: return "Sporty and a little cheeky. Loves good momentum."
    case .plane: return "Cheerful and adventurous. Always looking for a tailwind."
    case .ship: return "Steady and salty. Helps you through rough water."
    case .formula: return "Intense and fast-talking. Coaches you lap by lap."
    case .spaceship: return "Curious and full of wonder. Every task is a mission."
    case .satellite: return "Calm, precise, and quietly funny. Keeps watch from above."
    }
  }
  enum Family: String, CaseIterable { case animals = "Animals", heroes = "Heroes", vehicles = "Vehicles", space = "Space" }
  var family: Family {
    switch self {
    case .meme, .corgi, .rabbit, .fox: return .animals
    case .groot, .ironman, .spiderman: return .heroes
    case .car, .plane, .ship, .formula: return .vehicles
    case .spaceship, .satellite: return .space
    }
  }
  var vehicle: Bool { family == .vehicles || family == .space }
  var travelActivity: String {
    switch self {
    case .plane, .ironman: return "Flying across your desktop"
    case .ship, .spaceship: return "Cruising your desktop"
    case .formula: return "Taking a lap"
    case .satellite: return "On an orbital pass"
    default: return "Roaming your desktop"
    }
  }
  var signature: String {
    switch self {
    case .meme: return "Pounce"
    case .corgi: return "Happy spin"
    case .rabbit: return "Double hop"
    case .fox: return "Sneak past"
    case .groot: return "Do the root dance"
    case .ironman: return "Fire repulsors"
    case .spiderman: return "Swing on a web"
    case .car: return "Run the slalom"
    case .formula: return "Take the hairpin"
    case .plane: return "Do a barrel roll"
    case .ship: return "Ride the swell"
    case .spaceship: return "Engage warp drive"
    case .satellite: return "Scan from orbit"
    }
  }
  var hello: String {
    switch self {
    case .groot: return "I am Groot!"
    case .ironman: return "Systems online. Nice desk."
    case .spiderman: return "Your friendly desktop Spider-Man!"
    case .formula: return "Lights out. Let’s go!"
    case .spaceship: return "Next stop: the far monitor."
    case .satellite: return "Signal acquired. Hello from orbit!"
    case .meme: return "Hi, human!"
    case .corgi: return "Reporting for fetch duty!"
    case .rabbit: return "Room for one more hop?"
    case .fox: return "You saw nothing."
    case .car: return "Going my way?"
    case .plane: return "Cleared for takeoff!"
    case .ship: return "Ahoy, desk captain!"
    }
  }
  static func saved(in store: UserDefaults) -> Self {
    Self(rawValue: store.string(forKey:"activeCompanion") ?? "") ?? .meme
  }
  func illustration(_ pose: String, _ index: Int) -> String {
    if self == .meme { return "\(pose)-\(index)" }
    return "crew-\(rawValue)-\(index)" + (pose == "running-left" ? "-left" : "")
  }
  var thumbnail: NSImage? { Self.thumbnails[self] }
  private static let thumbnails: [Self:NSImage] = Dictionary(uniqueKeysWithValues:allCases.compactMap { kind in
    Artwork.load(kind.illustration("idle", 0)).map { (kind, $0.0) }
  })
}

private struct CollectionPage: View {
  @ObservedObject var model: HomeModel
  let choose: (CompanionKind)->Void
  var body: some View {
    PageScroll { _, _ in
      VStack(alignment:.leading,spacing:18) {
        ForEach(CompanionKind.Family.allCases,id:\.self) { family in
          Text(family.rawValue).font(.system(.title3, design: .rounded).weight(.bold))
            .padding(.horizontal, 12).padding(.vertical, 5).glass(in: Capsule())
          LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
            ForEach(CompanionKind.allCases.filter{$0.family == family}) { kind in
              let selected = model.active == kind
              Button { choose(kind) } label: {
                VStack(alignment:.leading,spacing:3) {
                  if let image=kind.thumbnail { Image(nsImage:image).resizable().scaledToFit().frame(maxWidth:.infinity).frame(height:92) }
                  Text(kind.name).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                  Text(kind.species).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }.padding(12).frame(maxWidth:.infinity,alignment:.leading)
                  .glass(cornerRadius: 18, tint: selected ? Color.sage.opacity(0.35) : nil, interactive: true)
                  .overlay { if selected { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.sage, lineWidth: 2) } }
                  .overlay(alignment:.topTrailing){if selected {Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.sage).padding(8)}}
              }.buttonStyle(.plain).accessibilityLabel("\(kind.name), \(kind.species)").accessibilityValue(selected ? "Active":"")
            }
          }
        }
      }
    }
  }
}

enum Place: String, CaseIterable, Identifiable {
  case companion, collection, chat, focus, reminders, settings
  var id: Self { self }
  var title: String {
    switch self {
    case .collection: return "Collection"
    case .companion: return "Companion"
    case .chat: return "Chat"
    case .focus: return "Focus"
    case .reminders: return "Reminders"
    case .settings: return "Settings"
    }
  }
  var symbol: String {
    switch self {
    case .collection: return "square.grid.2x2.fill"
    case .companion: return "pawprint.fill"
    case .chat: return "bubble.left.and.bubble.right.fill"
    case .focus: return "timer"
    case .reminders: return "bell.fill"
    case .settings: return "gearshape.fill"
    }
  }
}

final class HomeModel: ObservableObject {
  @Published var place: Place? = .companion
  @Published var pinned = false
  @Published var active: CompanionKind = .meme
  /// 1.9: text to put in the chat field, e.g. a note dropped on the companion.
  @Published var chatDraft: String?
  /// 2.0: whether Apple Intelligence can write replies, in words for Settings and Chat.
  @Published var thinking = false
  @Published var brain: BrainStatus = .unavailable("This Mac doesn’t have Apple Intelligence, so chat uses scripted replies.")
}

struct HomeActions {
  var choose: (CompanionKind)->Void
  var trick: () -> Void
  var play: () -> Void
  var treat: () -> Void
  var come: () -> Void
  var toggleNap: () -> Void
  var togglePin: () -> Void
  var send: (String) -> Void
  var tryEyeBreak: () -> Void
  var tryReminder: (UUID) -> Void
  var startFocus: () -> Void
  var endFocus: () -> Void
  var describeSpot: (FocusSpot) -> String = { _ in "" }
  var openUpdate: () -> Void = {}
  var checkUpdates: () -> Void = {}
}

extension Color {
  /// meme's tabby orange, for the one action that matters most on a page.
  static let tabby = Color(nsColor: NSColor(calibratedRed: 0.64, green: 0.34, blue: 0.12, alpha: 1))
  /// A deep green that keeps white text readable in Light and Dark Mode.
  static let fern = Color(nsColor: NSColor(calibratedRed: 0.24, green: 0.37, blue: 0.23, alpha: 1))
  /// meme's sage green, brighter in Dark Mode.
  static let sage = Color(
    nsColor: NSColor(name: nil) { a in
      a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        ? NSColor(calibratedRed: 0.58, green: 0.74, blue: 0.46, alpha: 1)
        : NSColor(calibratedRed: 0.29, green: 0.43, blue: 0.22, alpha: 1)
    })
}

/// 2.1.2: every page shares one centered column, so edges line up from page to page.
enum PageColumn {
  static let width: CGFloat = 932
  static let margin: CGFloat = 24
  /// How wide the content is on a page this wide.
  static func content(_ page: CGFloat) -> CGFloat { max(0, min(width, page - margin * 2)) }
  /// The Companion scene shrinks with a short window so the care bar and Today stay in view.
  static func sceneHeight(_ page: CGFloat) -> CGFloat { min(360, max(240, (page * 0.62).rounded())) }
  /// Two panels side by side when each gets at least 300 pt.
  static func twoPanels(_ content: CGFloat) -> Bool { content >= 640 }
}
/// A scrolling page. The column is placed from the window's width, so a visible scroll bar never nudges it.
private struct PageScroll<Content: View>: View {
  /// The column's width and the page's height.
  @ViewBuilder var content: (CGFloat, CGFloat) -> Content
  var body: some View {
    GeometryReader { page in
      let width = PageColumn.content(page.size.width)
      ScrollView {
        content(width, page.size.height)
          .frame(width: width)
          .padding(.vertical, PageColumn.margin)
          .padding(.leading, (page.size.width - width) / 2)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
  }
}
extension View {
  /// Forms add 20 pt of their own and stop growing at 704 pt (Apple's limit), centered on the same line.
  /// Until then this puts their edges on the column.
  @ViewBuilder func formColumn() -> some View {
    if #available(macOS 14.0, *) {
      contentMargins(.horizontal, PageColumn.margin - 20, for: .scrollContent)
    } else {
      padding(.horizontal, PageColumn.margin - 20)
    }
  }
}

struct HomeView: View {
  @ObservedObject var model: HomeModel
  @ObservedObject var focus: FocusSession
  let portrait: PetPortrait
  let routine: EyeBreaks
  let reminders: Reminders
  let journal: Journal
  let prefs: Prefs
  let chat: ChatLog
  let guardian: FocusGuard
  let rhythm: Rhythm
  let diary: DreamDiary
  let updates: UpdateChecker
  let landscape: NSImage
  let actions: HomeActions
  var body: some View {
    NavigationSplitView {
      List(selection: $model.place) {
        ForEach(Place.allCases) { place in
          Label(place.title, systemImage: place.symbol)
            .badge(place == .focus && focus.active ? Text(focus.clock).monospacedDigit() : nil)
            .tag(place)
        }
      }
      // The Companion scene already shows the mood.
      .safeAreaInset(edge: .bottom) {
        if (model.place ?? .companion) != .companion { MoodFooter(journal: journal).padding(12) }
      }
      .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 260)
    } detail: {
      ZStack {
        Backdrop(landscape: landscape)
        detail
      }
      .navigationTitle((model.place ?? .companion).title)
    }
    .tint(.sage)
  }
  @ViewBuilder var detail: some View {
    switch model.place ?? .companion {
    case .companion:
      CompanionPage(
        model: model, portrait: portrait, journal: journal, routine: routine,
        reminders: reminders, focus: focus, prefs: prefs, rhythm: rhythm, diary: diary,
        updates: updates, landscape: landscape, actions: actions)
    case .collection: CollectionPage(model:model,choose:actions.choose)
    case .chat: ChatPage(chat: chat, model: model, prefs: prefs, journal: journal, name: model.active.name, landscape: landscape, send: actions.send)
    case .focus:
      FocusPage(
        focus: focus, prefs: prefs, model: model, guardian: guardian, portrait: portrait,
        landscape: landscape, actions: actions)
    case .reminders: RemindersPage(routine: routine, reminders: reminders, actions: actions)
    case .settings: SettingsPage(prefs: prefs, model: model, rhythm: rhythm, updates: updates, actions: actions)
    }
  }
}

// MARK: - Shared pieces

private struct MoodFooter: View {
  @ObservedObject var journal: Journal
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Hearts(value: journal.happiness)
      Text(journal.mood).font(.caption).foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Your companion feels \(journal.mood.lowercased())")
  }
}

private struct Hearts: View {
  let value: Double
  var body: some View {
    let filled = Int((value / 20).rounded())
    HStack(spacing: 2) {
      ForEach(0..<5, id: \.self) { i in
        Image(systemName: i < filled ? "heart.fill" : "heart")
          .foregroundStyle(i < filled ? Color.pink : Color.secondary)
      }
    }.font(.system(size: 11))
  }
}

private struct Card<Content: View>: View {
  @ViewBuilder var content: Content
  var body: some View {
    content.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .glass(cornerRadius: 22)
  }
}

// MARK: - Memory (1.9)

/// 2.1.1: a newer meme is on GitHub.
private struct UpdateBanner: View {
  let update: AvailableUpdate
  let open: () -> Void
  let later: () -> Void
  var body: some View {
    HStack(alignment: .center, spacing: 14) {
      Image(systemName: "arrow.down.circle.fill").font(.system(size: 26))
        .symbolRenderingMode(.palette).foregroundStyle(.white, Color.fern)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text("meme \(update.version) is out").font(.system(.headline, design: .rounded))
        Text("See what’s new and download it from GitHub.").font(.callout).foregroundStyle(.secondary)
      }
      Spacer(minLength: 8)
      Button("Not now", action: later).buttonStyle(PillButtonStyle())
      Button(action: open) { Label("Download", systemImage: "arrow.down") }
        .buttonStyle(PillButtonStyle(prominent: true))
        .help("Opens the release page on GitHub")
    }
    .padding(.horizontal, 18).padding(.vertical, 14)
    .glass(cornerRadius: 22)
  }
}

/// Last night's dream: one line until you read it.
private struct DreamCard: View {
  let dream: Dream
  let name: String
  let done: () -> Void
  @State private var reading = false
  var body: some View {
    HStack(alignment: reading ? .top : .center, spacing: 14) {
      Image(systemName: "moon.stars.fill").font(.title2).foregroundStyle(Color.sage).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: reading ? 6 : 2) {
        Text("\(name)’s dream last night").font(.system(.headline, design: .rounded))
        Text(dream.text).lineLimit(reading ? nil : 1).fixedSize(horizontal: false, vertical: true)
          .foregroundStyle(reading ? .primary : .secondary)
        if reading {
          Button("Sweet dreams", action: done).buttonStyle(PillButtonStyle(prominent: true)).padding(.top, 4)
        }
      }
      Spacer(minLength: 0)
      if !reading {
        Button("Read") { withAnimation(.easeOut(duration: 0.2)) { reading = true } }
          .buttonStyle(PillButtonStyle()).glass(in: Capsule(), interactive: true).accessibilityLabel("Read the dream")
      }
    }
    .padding(.horizontal, 18).padding(.vertical, reading ? 18 : 12).frame(maxWidth: .infinity, alignment: .leading)
    .glass(cornerRadius: 22, tint: Color.sage.opacity(0.35))
    .accessibilityElement(children: .contain)
  }
}

/// 2.2: last week in one card, until you close it.
private struct WeekCard: View {
  let week: WeekRecap
  let kind: CompanionKind
  let done: () -> Void
  var numbers: [(Int, String)] {
    let all: [(Journal.Moment, String, String)] = [
      (.focusMinutes, "focus minute", "focus minutes"), (.breaks, "eye break", "eye breaks"),
      (.cares, "reminder done", "reminders done"), (.catches, "catch", "catches"),
      kind.vehicle ? (.treats, "refuel", "refuels") : (.treats, "treat", "treats"),
    ]
    return all.map { (week.count($0.0), week.count($0.0) == 1 ? $0.1 : $0.2) }.filter { $0.0 > 0 }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack(alignment: .firstTextBaseline) {
        PanelTitle("Your week together")
        Spacer(minLength: 8)
        Text(week.range).font(.callout).foregroundStyle(.secondary)
      }
      HStack(alignment: .bottom, spacing: 24) {
        VStack(alignment: .leading, spacing: 5) {
          ForEach(numbers, id: \.1) { value, label in
            HStack(alignment: .firstTextBaseline, spacing: 6) {
              Text("\(value)").font(.system(size: 18, weight: .bold, design: .rounded)).monospacedDigit()
              Text(label).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
          }
        }
        .fixedSize()
        if week.count(.focusMinutes) > 0 { FocusBars(week: week).frame(maxWidth: 360) }
        Spacer(minLength: 0)
      }
      if let comparison = week.comparison { Text(comparison) }
      if let dream = week.dream {
        Label {
          Text("Best dream: \(dream)").fixedSize(horizontal: false, vertical: true)
        } icon: {
          Image(systemName: "moon.stars.fill").foregroundStyle(Color.sage).accessibilityHidden(true)
        }
        .foregroundStyle(.secondary)
      }
      Button("Close recap", action: done).buttonStyle(PillButtonStyle()).glass(in: Capsule(), interactive: true)
    }
    .padding(18).frame(maxWidth: .infinity, alignment: .leading)
    .glass(cornerRadius: 22)
    .accessibilityElement(children: .contain)
  }
}

/// Focus minutes for each day of the week, the fullest day labelled.
private struct FocusBars: View {
  let week: WeekRecap
  var body: some View {
    let top = max(1, week.focus.max() ?? 1), best = week.focus.firstIndex(of: top)
    HStack(alignment: .bottom, spacing: 8) {
      ForEach(0..<7, id: \.self) { i in
        VStack(spacing: 4) {
          Text(i == best ? "\(top)" : " ").font(.caption2.weight(.semibold)).monospacedDigit()
          RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(week.focus[i] > 0 ? Color.sage : Color.secondary.opacity(0.25))
            .frame(width: 22, height: max(4, 64 * CGFloat(week.focus[i]) / CGFloat(top)))
          Text(day(i).formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Focus minutes by day: " + (0..<7).map { "\(day($0).formatted(.dateTime.weekday(.wide))) \(week.focus[$0])" }.joined(separator: ", "))
  }
  func day(_ i: Int) -> Date { Calendar.current.date(byAdding: .day, value: i, to: week.start)! }
}

private struct LearnedRow: View {
  let symbol: String
  let title: String
  let detail: String
  let forget: (() -> Void)?
  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      Image(systemName: symbol).foregroundStyle(Color.sage).frame(width: 22).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(title).font(.headline)
        Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      Spacer()
      if let forget {
        Button("Forget", role: .destructive, action: forget).help("Forget what I learned about this")
      }
    }
  }
}

/// 24 bars: how often you're at your desk in each hour.
private struct RhythmGraph: View {
  let profile: [Double]
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(alignment: .bottom, spacing: 2) {
        ForEach(0..<24, id: \.self) { h in
          RoundedRectangle(cornerRadius: 2)
            .fill(profile[h] > 0 ? Color.sage : Color.secondary.opacity(0.2))
            .frame(height: max(3, 44 * profile[h]))
            .frame(maxWidth: .infinity)
        }
      }
      .frame(height: 44)
      HStack {
        ForEach([0, 6, 12, 18], id: \.self) { h in
          Text(Rhythm.hourText(h)).font(.caption2).foregroundStyle(.secondary)
          if h != 18 { Spacer() }
        }
        Spacer()
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Hours you’re usually at your desk")
  }
}

// MARK: - Companion

/// The window seat, sharp, with the companion on the sill.
private struct WindowSeat: View {
  let name: String
  @ObservedObject var portrait: PetPortrait
  let landscape: NSImage
  var body: some View {
    GeometryReader { g in
      ZStack(alignment: .bottom) {
        Scenery(landscape: landscape)
        if let frame = portrait.frame {
          Image(nsImage: frame).resizable().scaledToFit()
            .frame(height: g.size.height * 0.6)
            .shadow(color: .brown.opacity(0.32), radius: 6, x: 0, y: 4)
            .padding(.bottom, g.size.height * 0.11)
            .accessibilityLabel(name + ", " + portrait.activity)
        }
      }
      .frame(width: g.size.width, height: g.size.height)
    }
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.35)))
  }
}

/// Name and what she's doing. A menu to switch companions on the spot.
private struct NameTag: View {
  @ObservedObject var model: HomeModel
  let portrait: PetPortrait
  let choose: (CompanionKind) -> Void
  var body: some View {
    Menu {
      ForEach(CompanionKind.Family.allCases, id: \.self) { family in
        Section(family.rawValue) {
          ForEach(CompanionKind.allCases.filter { $0.family == family }) { kind in
            Toggle(kind.name, isOn: Binding(get: { model.active == kind }, set: { _ in if model.active != kind { choose(kind) } }))
          }
        }
      }
      Divider()
      Button("Show Collection") { model.place = .collection }
    } label: {
      HStack(spacing: 10) {
        VStack(alignment: .leading, spacing: 1) {
          Text(model.active.name).font(.system(size: 20, weight: .bold, design: .rounded))
          Activity(portrait: portrait)
        }
        Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
      }
      .padding(.horizontal, 15).padding(.vertical, 8).contentShape(Rectangle())
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("\(model.active.name). Choose a companion")
    }
    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
    .glass(cornerRadius: 20, interactive: true)
    .help("Choose a companion")
  }
  /// On its own so a new animation frame redraws this line, not the open menu.
  private struct Activity: View {
    @ObservedObject var portrait: PetPortrait
    var body: some View { Text(portrait.activity).font(.caption).foregroundStyle(.secondary) }
  }
}

/// What she last said on the desktop, while it's still fresh.
private struct LastWords: View {
  let name: String
  @ObservedObject var portrait: PetPortrait
  let width: CGFloat
  var body: some View {
    if let words = portrait.words {
      SpeechBubble(text: words).lineLimit(5).frame(maxWidth: width, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name) said: \(words)")
    }
  }
}

/// A capsule button for glass bars. Works the same on every macOS version.
struct PillButtonStyle: ButtonStyle {
  var prominent = false
  /// A solid fill, e.g. for the selected choice in a row.
  var fill: Color? = nil
  func makeBody(configuration: Configuration) -> some View {
    Pill(configuration: configuration, fill: fill ?? (prominent ? Color.tabby : nil))
  }
  private struct Pill: View {
    let configuration: ButtonStyleConfiguration
    let fill: Color?
    @Environment(\.isEnabled) private var enabled
    @State private var hover = false
    var body: some View {
      configuration.label
        .font(.system(size: 13, weight: .semibold))
        .padding(.horizontal, 14).frame(minHeight: 34)
        .foregroundStyle(fill != nil ? Color.white : Color.primary)
        .background(
          fill.map { AnyShapeStyle($0) }
            ?? AnyShapeStyle(Color.primary.opacity(configuration.isPressed ? 0.14 : hover ? 0.07 : 0)),
          in: Capsule()
        )
        .contentShape(Capsule())
        .opacity(enabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
        .onHover { hover = $0 }
    }
  }
}

/// Play, treat, come, nap and the signature trick, floating over the bottom of the scene.
private struct CareBar: View {
  @ObservedObject var portrait: PetPortrait
  let kind: CompanionKind
  let busy: Bool
  let actions: HomeActions
  var body: some View {
    ViewThatFits(in: .horizontal) {
      bar(titles: true)
      bar(titles: false)
    }
  }
  func bar(titles: Bool) -> some View {
    HStack(spacing: 2) {
      pill("Play ball", "tennisball.fill", titles, actions.play)
      pill(kind.vehicle ? "Refuel" : "Treat", kind.vehicle ? "fuelpump.fill" : "fish.fill", titles, actions.treat, prominent: true)
      pill("Come here", "hand.wave.fill", titles, actions.come)
      pill(portrait.sleeping ? "Wake" : "Nap", portrait.sleeping ? "sun.max.fill" : "moon.fill", titles, actions.toggleNap)
      pill(kind.signature, "sparkles", titles, actions.trick).disabled(busy)
    }
    .padding(5)
    .fixedSize()
    .glass(in: Capsule())
  }
  @ViewBuilder
  func pill(_ title: String, _ symbol: String, _ titles: Bool, _ action: @escaping () -> Void, prominent: Bool = false) -> some View {
    Button(action: action) {
      if titles { Label(title, systemImage: symbol) } else { Label(title, systemImage: symbol).labelStyle(.iconOnly) }
    }
    .buttonStyle(PillButtonStyle(prominent: prominent))
    .help(title)
    .accessibilityLabel(title)
  }
}

private struct CompanionPage: View {
  @ObservedObject var model: HomeModel
  let portrait: PetPortrait
  @ObservedObject var journal: Journal
  @ObservedObject var routine: EyeBreaks
  @ObservedObject var reminders: Reminders
  @ObservedObject var focus: FocusSession
  @ObservedObject var prefs: Prefs
  @ObservedObject var rhythm: Rhythm
  @ObservedObject var diary: DreamDiary
  @ObservedObject var updates: UpdateChecker
  let landscape: NSImage
  let actions: HomeActions
  @State private var showDiary = false
  var treatsLeftText: String { "\(journal.treatsLeft) \(model.active.vehicle ? "refuels" : "treats") left" }
  func moodCapsule(full: Bool) -> some View {
    HStack(spacing: 8) {
      Hearts(value: journal.happiness)
      Text(journal.mood).font(.caption.weight(.semibold))
      if full {
        Text("·").foregroundStyle(.secondary)
        Text("\(Int(journal.happiness.rounded()))% happy").font(.caption).foregroundStyle(.secondary)
        Text("·").foregroundStyle(.secondary)
        Text(treatsLeftText).font(.caption).foregroundStyle(.secondary)
      }
    }
    .monospacedDigit()
    .lineLimit(1)
    .fixedSize()
    .padding(.horizontal, 13).padding(.vertical, 9)
    .glass(in: Capsule())
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Feeling \(journal.mood.lowercased()), \(Int(journal.happiness.rounded())) percent happy, \(treatsLeftText) today")
  }
  var body: some View {
    PageScroll { width, height in
      let sceneHeight = PageColumn.sceneHeight(height)
      VStack(alignment: .leading, spacing: 18) {
        if prefs.checkUpdates, let update = updates.available {
          UpdateBanner(update: update, open: actions.openUpdate) { withAnimation { updates.dismiss() } }
        }
        WindowSeat(name: model.active.name, portrait: portrait, landscape: landscape)
          .frame(height: sceneHeight)
          .overlay(alignment: .top) {
            HStack(alignment: .top, spacing: 12) {
              VStack(alignment: .leading, spacing: 10) {
                NameTag(model: model, portrait: portrait, choose: actions.choose)
                // As wide as the space beside her, so the bubble never covers her face.
                LastWords(name: model.active.name, portrait: portrait, width: max(140, min(280, width / 2 - sceneHeight * 0.28 - 22)))
              }
              Spacer(minLength: 0)
              // The full readout when there's room beside the name, hearts and mood otherwise.
              moodCapsule(full: width >= 640)
            }
            .padding(14)
          }
          .overlay(alignment: .bottom) {
            CareBar(
              portrait: portrait, kind: model.active,
              busy: focus.running || routine.phase == .asking || routine.phase == .resting, actions: actions
            )
            .padding(.horizontal, 14)
            .offset(y: 22)
          }
          .padding(.bottom, 24)

        if let dream = diary.unread {
          DreamCard(dream: dream, name: CompanionKind(rawValue: dream.companion)?.name ?? model.active.name) {
            withAnimation { diary.markRead() }
          }
        }

        HStack(spacing: 0) {
          Stat(symbol: "eye.fill", value: journal.count(.breaks), label: "Eye breaks")
          Divider().frame(height: 44)
          Stat(symbol: "tennisball.fill", value: journal.count(.catches), label: "Catches")
          Divider().frame(height: 44)
          Stat(symbol: "timer", value: journal.count(.focusMinutes), label: "Focus minutes")
          Divider().frame(height: 44)
          Stat(symbol: "checkmark.circle.fill", value: journal.count(.cares), label: "Reminders done")
        }
        .padding(.vertical, 14)
        .glass(cornerRadius: 22)

        if let week = WeekRecap.last(history: journal.history, dreams: diary.dreams), week.key != journal.recapSeen {
          WeekCard(week: week, kind: model.active) {
            withAnimation { journal.closeRecap(week.key) }
          }
        }
        if PageColumn.twoPanels(width) {
          HStack(alignment: .top, spacing: 16) {
            comingUp
            learned
          }
          .fixedSize(horizontal: false, vertical: true)
        } else {
          comingUp
          learned
        }
      }
    }
  }

  var comingUp: some View {
    Card {
      VStack(alignment: .leading, spacing: 12) {
        PanelTitle("Coming up")
        if focus.active {
          UpcomingRow(
            symbol: "timer", title: "Focus session",
            caption: focus.running ? "\(focus.clock) left" : "Paused at \(focus.clock)")
        }
        UpcomingRow(symbol: "eye.fill", title: "Eye break", caption: routine.status)
        let upcoming = reminders.upcoming()
        ForEach(upcoming.prefix(4)) { r in
          UpcomingRow(symbol: r.symbol, title: r.title, caption: reminders.caption(r))
        }
        if upcoming.count > 4 {
          Text("+\(upcoming.count - 4) more").font(.callout).foregroundStyle(.secondary)
        }
        Button("Manage reminders…") { model.place = .reminders }.buttonStyle(.link)
      }
    }
  }

  var learned: some View {
    Card {
      VStack(alignment: .leading, spacing: 14) {
        PanelTitle("What \(model.active.name) has learned")
        LearnedRow(
          symbol: "scope", title: "Focus spot",
          detail: prefs.focusSpot.map { "During focus, I settle on \(actions.describeSpot($0))." }
            ?? "Drag me somewhere during a focus session to teach me a spot.",
          forget: prefs.focusSpot == nil ? nil : { prefs.focusSpot = nil })
        LearnedRow(
          symbol: "sunrise", title: "Your day",
          detail: !prefs.learnRhythm
            ? "Off. Turn it on in Settings."
            : rhythm.usualStart().flatMap { start in
              rhythm.usualStop().map {
                "You usually start around \(Rhythm.hourText(start)) and wrap up around \(Rhythm.hourText($0))."
              }
            } ?? "Still learning: \(rhythm.learnedDays()) of \(Rhythm.minimumDays) days so far.",
          forget: rhythm.days.isEmpty ? nil : { rhythm.reset() })
        if prefs.learnRhythm && !rhythm.days.isEmpty {
          RhythmGraph(profile: rhythm.profile()).padding(.leading, 34)
        }
        LearnedRow(
          symbol: "moon.stars", title: "Dream diary",
          detail: diary.dreams.isEmpty
            ? "After a day together, I’ll dream about it overnight."
            : "\(diary.dreams.count) dream\(diary.dreams.count == 1 ? "" : "s") saved.",
          forget: diary.dreams.isEmpty ? nil : { diary.forget() })
        if !diary.dreams.isEmpty {
          DisclosureGroup("Read past dreams", isExpanded: $showDiary) {
            VStack(alignment: .leading, spacing: 10) {
              ForEach(diary.dreams) { dream in
                VStack(alignment: .leading, spacing: 2) {
                  Text(Journal.date(fromKey: dream.day)?.formatted(date: .abbreviated, time: .omitted) ?? dream.day)
                    .font(.caption).foregroundStyle(.secondary)
                  Text(dream.text).fixedSize(horizontal: false, vertical: true)
                }
              }
            }
            .padding(.top, 6)
          }
        }
      }
    }
  }
}

private struct PanelTitle: View {
  let text: String
  init(_ text: String) { self.text = text }
  var body: some View {
    Text(text).font(.system(.title3, design: .rounded).weight(.bold))
      .accessibilityAddTraits(.isHeader)
  }
}

private struct Stat: View {
  let symbol: String
  let value: Int
  let label: String
  var body: some View {
    VStack(spacing: 3) {
      HStack(spacing: 6) {
        Image(systemName: symbol).foregroundStyle(Color.sage).font(.system(size: 14, weight: .semibold))
        Text("\(value)").font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit()
      }
      Text(label).font(.caption).foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(value) \(label) today")
  }
}

private struct UpcomingRow: View {
  let symbol: String
  let title: String
  let caption: String
  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: symbol).foregroundStyle(.white).font(.system(size: 13, weight: .semibold))
        .frame(width: 28, height: 28)
        .background(Color.sage, in: Circle()).accessibilityHidden(true)
      Text(title)
      Spacer()
      Text(caption).foregroundStyle(.secondary).monospacedDigit()
    }
  }
}

// MARK: - Chat

private struct ChatPage: View {
  static let end = "chat-end"

  @ObservedObject var chat: ChatLog
  @ObservedObject var model: HomeModel
  @ObservedObject var prefs: Prefs
  @ObservedObject var journal: Journal
  let name: String
  let landscape: NSImage
  let send: (String) -> Void
  @State private var draft = ""
  @FocusState private var typing: Bool
  @State private var atBottom = true
  /// 2.1.1: a reply that has arrived but is still being "typed", like Messages.
  @State private var held: UUID?
  @State private var lastPost = Date.distantPast
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  /// Show the typing dots while the model writes, or while a quick reply is being "typed".
  var typingShown: Bool { model.thinking || held != nil }
  let suggestions = [
    "Play ball", "What’s coming up?", "Have a treat", "Tell me a joke", "Start a focus session", "Come here",
    "Remind me to stretch every 45 minutes", "Take a nap",
  ]
  var body: some View {
    GeometryReader { g in
      // A scroll view that never scrolls: on macOS 26 the title bar only goes clear over one.
      ScrollView {
        HStack(alignment: .top, spacing: 16) {
          conversation(compact: g.size.width <= 880).scrollDisabled(false)
          if g.size.width > 880 {
            ChatInspector(kind: model.active, journal: journal, landscape: landscape, smart: model.brain == .ready && prefs.smartChat)
              .frame(width: 250)
          }
        }
        .frame(maxWidth: PageColumn.width)
        .padding(PageColumn.margin)
        .frame(width: g.size.width, height: g.size.height)
      }
      .scrollDisabled(true)
    }
    .onAppear { typing = true }
  }

  func conversation(compact: Bool) -> some View {
    VStack(spacing: 0) {
      ScrollViewReader { proxy in
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 10) {
            ForEach(chat.lines) { line in
              if line.id != held { ChatRow(line: line).id(line.id) }
            }
            if typingShown { TypingRow(kind: model.active).id("typing").transition(.opacity) }
            // The list's bottom margin. Scrolling to it shows the newest message with breathing room,
            // and its visibility tells us whether the reader has scrolled up to read.
            Color.clear.frame(height: 10).id(ChatPage.end)
              .onAppear { atBottom = true }
              .onDisappear { atBottom = false }
          }
          .padding(.horizontal, 18).padding(.top, compact ? 80 : 64)
          .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: typingShown)
        }
        // Messages fade out under the status capsule instead of colliding with it.
        .mask {
          VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: compact ? 74 : 58)
            Color.black
          }
        }
        .onAppear { proxy.scrollTo(ChatPage.end, anchor: .bottom) }
        // Watch the newest line, not the count: the count stops changing at the 200-line cap.
        .onChange(of: chat.lines.last?.id) { _ in
          holdIfTyping()
          follow(proxy)
        }
        .onChange(of: typingShown) { _ in follow(proxy) }
      }
      // As many suggestions as fit, and the rest under More.
      ViewThatFits(in: .horizontal) {
        ForEach(Array((1...suggestions.count).reversed()), id: \.self) { suggestionRow($0) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 16).padding(.vertical, 8)
      HStack(spacing: 8) {
        TextField("Message \(name)", text: $draft)
          .textFieldStyle(.plain).font(.system(size: 14))
          .focused($typing)
          .onSubmit(submit)
          .onReceive(model.$chatDraft) { text in
            guard let text else { return }
            draft = text
            typing = true
            DispatchQueue.main.async { model.chatDraft = nil }
          }
          .help("Type, or use Dictation, then press Return")
          .accessibilityLabel("Message \(name)")
        Button(action: submit) {
          Image(systemName: "arrow.up").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(Color.fern, in: Circle())
        }
        .buttonStyle(.plain)
        .opacity(draft.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)
        .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
        .keyboardShortcut(.defaultAction)
        .accessibilityLabel("Send")
      }
      .padding(.leading, 18).padding(.trailing, 5).padding(.vertical, 5)
      .glass(in: Capsule())
      .padding([.horizontal, .bottom], 14)
    }
    .background { Scenery(landscape: landscape, alignment: .center) }
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.35)))
    .overlay(alignment: .top) {
      if compact { profileHeader } else { statusCapsule }
    }
  }

  func suggestionRow(_ count: Int) -> some View {
    HStack(spacing: 6) {
      ForEach(suggestions.prefix(count), id: \.self) { s in
        Button(s) { post(s) }.buttonStyle(PillButtonStyle()).glass(in: Capsule(), interactive: true)
      }
      if count < suggestions.count {
        Menu {
          ForEach(suggestions.dropFirst(count), id: \.self) { s in Button(s) { post(s) } }
        } label: {
          Label("More", systemImage: "ellipsis")
        }
        .menuStyle(.button).buttonStyle(PillButtonStyle()).menuIndicator(.hidden)
        .glass(in: Capsule(), interactive: true)
        .accessibilityLabel("More suggestions")
      }
    }
    .fixedSize()
  }

  var smart: Bool { model.brain == .ready && prefs.smartChat }
  var statusCapsule: some View {
    HStack(spacing: 6) {
      if smart {
        Image(systemName: "apple.intelligence")
        Text("Apple Intelligence, on this Mac")
      } else {
        Text("Scripted replies")
      }
    }
    .font(.caption.weight(.semibold))
    .padding(.horizontal, 12).padding(.vertical, 7)
    .glass(in: Capsule())
    .padding(.top, 14)
  }
  /// 2.1.1: who you're talking to, when the window is too narrow for the profile panel.
  var profileHeader: some View {
    let kind = model.active
    return HStack(spacing: 10) {
      Group {
        if let face = kind.thumbnail { Image(nsImage: face).resizable().scaledToFill() } else { Image(systemName: "pawprint.fill") }
      }
      .frame(width: 34, height: 34).background(Color(red: 0.95, green: 0.76, blue: 0.48)).clipShape(Circle())
      .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 1) {
        HStack(spacing: 6) {
          Text(kind.name).font(.system(.headline, design: .rounded))
          Text("\(Int(journal.happiness.rounded()))% happy · \(journal.treatsLeft) \(kind.vehicle ? "refuels" : "treats") left")
            .font(.caption).foregroundStyle(.secondary).monospacedDigit()
        }
        Text(kind.bio).font(.caption).foregroundStyle(.secondary).lineLimit(1)
      }
      Spacer(minLength: 4)
      Image(systemName: smart ? "apple.intelligence" : "text.bubble")
        .foregroundStyle(.secondary)
        .help(smart ? "Apple Intelligence, on this Mac. Nothing you type leaves it." : "Scripted replies, on this Mac.")
        .accessibilityLabel(smart ? "Apple Intelligence, on this Mac" : "Scripted replies")
    }
    .padding(.leading, 8).padding(.trailing, 14).padding(.vertical, 7)
    .glass(in: Capsule())
    .padding(.horizontal, 14).padding(.top, 12)
    .accessibilityElement(children: .combine)
  }

  func submit() {
    let line = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !line.isEmpty else { return }
    draft = ""
    post(String(line.prefix(500)))
  }
  /// Sending always jumps to the newest message, even if the reader had scrolled up.
  func post(_ line: String) {
    atBottom = true
    lastPost = Date()
    send(line)
  }
  /// A scripted reply lands instantly. Hold it back behind the typing dots for a beat that
  /// grows a little with its length, so it reads like she typed it. Model replies already took
  /// their time, so they show at once.
  func holdIfTyping() {
    guard let last = chat.lines.last, last.fromMeme else { return }
    let waited = Date().timeIntervalSince(lastPost)
    let beat = ChatPage.typingBeat(last.text) - waited
    guard waited < 2, beat > 0.15 else { return }
    held = last.id
    DispatchQueue.main.asyncAfter(deadline: .now() + beat) {
      if held == last.id { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { held = nil } }
    }
  }
  static func typingBeat(_ text: String) -> Double { min(1.4, 0.55 + Double(text.count) * 0.008) }
  func follow(_ proxy: ScrollViewProxy) {
    guard atBottom else { return }
    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
      proxy.scrollTo(ChatPage.end, anchor: .bottom)
    }
  }
}

/// 2.1.1: happiness, treats left and chats today, as in the design mockup.
private struct ProfileStats: View {
  @ObservedObject var journal: Journal
  let kind: CompanionKind
  var body: some View {
    HStack(spacing: 0) {
      item("\(Int(journal.happiness.rounded()))%", "happy")
      Divider().frame(height: 26)
      item("\(journal.treatsLeft)", kind.vehicle ? "refuels left" : "treats left")
      Divider().frame(height: 26)
      item("\(journal.count(.chats))", journal.count(.chats) == 1 ? "chat today" : "chats today")
    }
    .padding(.vertical, 8)
    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
  }
  func item(_ value: String, _ label: String) -> some View {
    VStack(spacing: 1) {
      Text(value).font(.system(size: 17, weight: .bold, design: .rounded)).monospacedDigit()
      Text(label).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(value) \(label)")
  }
}

/// Who you're talking to and what they can do, beside the chat in a wide window.
private struct ChatInspector: View {
  let kind: CompanionKind
  @ObservedObject var journal: Journal
  let landscape: NSImage
  let smart: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      ZStack(alignment: .bottom) {
        Scenery(landscape: landscape, alignment: .bottomLeading)
        if let face = kind.thumbnail {
          Image(nsImage: face).resizable().scaledToFit().frame(height: 130).padding(.bottom, 14)
            .shadow(color: .brown.opacity(0.3), radius: 5, y: 3)
        }
      }
      .frame(height: 190)
      .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
      .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        HStack(alignment: .firstTextBaseline) {
          Text(kind.name).font(.system(.title3, design: .rounded).weight(.bold))
          Spacer(minLength: 4)
          Text(kind.species).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        Text(kind.bio).font(.callout).fixedSize(horizontal: false, vertical: true)
      }
      .padding(.horizontal, 6)
      ProfileStats(journal: journal, kind: kind).padding(.horizontal, 6)
      VStack(alignment: .leading, spacing: 9) {
        Text("\(kind.name) can do this from chat").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        ability("bell.fill", "Set a reminder")
        ability("timer", "Start or pause focus")
        ability(kind.vehicle ? "fuelpump.fill" : "tennisball.fill", kind.vehicle ? "Play, refuel or rest" : "Play ball or take a nap")
        ability("speaker.slash.fill", "Go quiet for a while")
      }
      .padding(.horizontal, 6)
      Spacer(minLength: 0)
      Text(smart ? "Replies are written on this Mac. Nothing you type leaves it." : "Replies are scripted on this Mac. Nothing you type leaves it.")
        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 6)
    }
    .padding(12)
    .frame(maxHeight: .infinity, alignment: .top)
    .glass(cornerRadius: 26)
  }
  func ability(_ symbol: String, _ text: String) -> some View {
    HStack(spacing: 10) {
      Image(systemName: symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.sage)
        .frame(width: 26, height: 26).background(Color.sage.opacity(0.15), in: Circle())
      Text(text).font(.callout)
    }
  }
}

/// Three dots in a glass bubble while the companion writes, like Messages.
private struct TypingRow: View {
  let kind: CompanionKind
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  var body: some View {
    HStack(alignment: .bottom, spacing: 8) {
      Group {
        if let face = kind.thumbnail {
          Image(nsImage: face).resizable().scaledToFill()
        } else {
          Image(systemName: "pawprint.fill")
        }
      }
      .frame(width: 30, height: 30).background(Color(red: 0.95, green: 0.76, blue: 0.48)).clipShape(Circle())
      .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1.5))
      TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { t in
        let phase = t.date.timeIntervalSinceReferenceDate
        HStack(spacing: 5) {
          ForEach(0..<3, id: \.self) { i in
            Circle().fill(Color.primary)
              .frame(width: 8, height: 8)
              .opacity(reduceMotion ? 0.5 : TypingRow.opacity(phase, i))
              .offset(y: reduceMotion ? 0 : TypingRow.lift(phase, i))
          }
        }
      }
      .padding(.horizontal, 15).frame(height: 38)
      .glass(cornerRadius: 18)
      Spacer(minLength: 80)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(kind.name) is typing")
  }
  /// Each dot rises and brightens in turn, 1.2 s per wave.
  static func wave(_ t: Double, _ i: Int) -> Double {
    let x = (t / 1.2 - Double(i) * 0.16).truncatingRemainder(dividingBy: 1)
    return x < 0.4 ? sin(x / 0.4 * .pi) : 0
  }
  static func opacity(_ t: Double, _ i: Int) -> Double { 0.32 + 0.5 * wave(t, i) }
  static func lift(_ t: Double, _ i: Int) -> CGFloat { -3 * wave(t, i) }
}

private struct ChatRow: View {
  let line: ChatLog.Line
  var body: some View {
    HStack(alignment: .bottom, spacing: 8) {
      if line.fromMeme {
        Group {
          if let face = line.kind.thumbnail {
            Image(nsImage: face).resizable().scaledToFill()
          } else {
            Image(systemName: "pawprint.fill")
          }
        }
        .frame(width: 30, height: 30).background(Color(red: 0.95, green: 0.76, blue: 0.48)).clipShape(Circle())
        .overlay(Circle().stroke(.white.opacity(0.8), lineWidth: 1.5))
        .accessibilityHidden(true)
      } else {
        Spacer(minLength: 80)
      }
      Group {
        if line.fromMeme {
          Text(line.text).textSelection(.enabled)
            .padding(.horizontal, 14).padding(.vertical, 9)
            .glass(cornerRadius: 18)
        } else {
          Text(line.text).textSelection(.enabled)
            .padding(.horizontal, 14).padding(.vertical, 9)
            .foregroundStyle(.white)
            .background(Color.fern, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
        }
      }
      .frame(maxWidth: 440, alignment: line.fromMeme ? .leading : .trailing)
      if line.fromMeme { Spacer(minLength: 80) }
    }
    // 2.1.1: one element per row. A label on the selectable glass text alone made VoiceOver
    // re-resolve labels recursively and crash in a long chat.
    .accessibilityElement(children: .ignore)
    .accessibilityLabel((line.fromMeme ? line.kind.name + ": " : "You: ") + line.text)
  }
}

// MARK: - Focus

private struct FocusPage: View {
  @ObservedObject var focus: FocusSession
  @ObservedObject var prefs: Prefs
  @ObservedObject var model: HomeModel
  @ObservedObject var guardian: FocusGuard
  @ObservedObject var portrait: PetPortrait
  let landscape: NSImage
  let actions: HomeActions
  @Environment(\.colorScheme) private var scheme
  @State private var choosingLength = false
  @State private var customLength = 40
  /// Running apps that aren't distractions yet, alphabetically.
  var candidates: [AppChoice] {
    AppChoice.running()
      .filter { !prefs.distractions.contains($0.id) }
      .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
  }
  var guardStatus: String {
    let treat = model.active.persona.treat
    if guardian.gone { return "The \(treat) is gone." }
    switch guardian.bites {
    case 0: return "The \(treat) is safe so far."
    case 1: return "One bite taken."
    default: return "\(guardian.bites) bites taken. Careful."
    }
  }
  var body: some View {
    PageScroll { _, _ in
      VStack(spacing: 18) {
        scene
          .frame(height: 400)
          .overlay(alignment: .bottom) { controls.offset(y: 22) }
          .padding(.bottom, 24)
        settings
      }
    }
  }

  /// The window seat with the timer in a glass lens, the companion on the sill and the guarded treat.
  var scene: some View {
    GeometryReader { g in
      let lens: CGFloat = max(200, min(270, g.size.height - 90, g.size.width * 0.42))
      let side = (g.size.width - lens) / 2
      // 2.1.1: the card needs 170 pt beside the lens; with less it becomes a capsule up top.
      let roomy = side - 28 >= 170
      ZStack {
        Scenery(landscape: landscape)
        if let frame = portrait.frame {
          Image(nsImage: frame).resizable().scaledToFit()
            .frame(width: min(side - 24, 190), height: g.size.height * 0.46)
            .shadow(color: .brown.opacity(0.32), radius: 6, y: 4)
            .position(x: side / 2, y: g.size.height * 0.89 - g.size.height * 0.23)
            .accessibilityLabel(model.active.name + ", " + portrait.activity)
        }
        timer.frame(width: lens, height: lens)
          .position(x: g.size.width / 2, y: g.size.height / 2 - 8)
        if prefs.guardTreat {
          if roomy {
            treatCard.frame(width: min(210, side - 28))
              .position(x: g.size.width - side / 2, y: g.size.height * 0.5)
          } else {
            treatCapsule
              .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
              .padding(14)
          }
        }
      }
    }
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.35)))
  }

  var timer: some View {
    ZStack {
      Circle().stroke(.white.opacity(0.55), lineWidth: 10).padding(16)
      Circle().trim(from: 0, to: focus.active ? 1 - focus.progress : 1)
        .stroke(focus.active ? Color.fern : Color.white.opacity(0.0), style: StrokeStyle(lineWidth: 10, lineCap: .round))
        .rotationEffect(.degrees(-90))
        .padding(16)
        .animation(.linear(duration: 0.9), value: focus.progress)
      VStack(spacing: 4) {
        Text(focus.clock).font(.system(size: 60, weight: .bold, design: .rounded)).monospacedDigit()
        Text(focus.running ? "left of \(focus.length) minutes" : focus.active ? "Paused" : "Ready when you are")
          .font(.callout.weight(.semibold))
      }
      .shadow(color: scheme == .dark ? .black.opacity(0.35) : .white.opacity(0.6), radius: scheme == .dark ? 3 : 0, y: 1)
    }
    .lens()
    .accessibilityElement(children: .combine)
  }

  var treatCard: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 8) {
        Text(model.active.persona.treatEmoji).font(.system(size: 20))
          .frame(width: 34, height: 34)
          .background(Color(red: 0.95, green: 0.76, blue: 0.48), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        Text(guardian.active ? "Treat guarded" : "Guards the treat").font(.system(.headline, design: .rounded))
      }
      Text(guardian.active ? guardStatus : "During focus, distracting apps cost the \(model.active.persona.treat) a bite.")
        .font(.callout).fixedSize(horizontal: false, vertical: true)
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .glass(cornerRadius: 20)
    .accessibilityElement(children: .combine)
  }

  /// The treat card's short form for a narrow window.
  var treatCapsule: some View {
    HStack(spacing: 7) {
      Text(model.active.persona.treatEmoji)
      Text(guardian.active ? guardStatus : "Guards the \(model.active.persona.treat)")
        .font(.callout.weight(.semibold)).lineLimit(1)
    }
    .padding(.horizontal, 12).padding(.vertical, 7)
    .glass(in: Capsule())
    .help("During focus, distracting apps cost the \(model.active.persona.treat) a bite.")
    .accessibilityElement(children: .combine)
  }

  var isCustom: Bool { !FocusSession.presets.contains(focus.length) }

  /// 2.1.1: any length from 5 minutes to 3 hours.
  var lengthChooser: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Focus length").font(.system(.headline, design: .rounded))
      HStack(spacing: 8) {
        TextField("Minutes", value: $customLength, format: .number)
          .textFieldStyle(.roundedBorder).frame(width: 64).multilineTextAlignment(.trailing)
          .onSubmit(setCustom)
          .accessibilityLabel("Minutes")
        Text("minutes")
        Stepper("Minutes", value: $customLength, in: FocusSession.lengths, step: 5).labelsHidden()
      }
      Text("Anywhere from 5 minutes to 3 hours.").font(.caption).foregroundStyle(.secondary)
      HStack {
        Spacer()
        Button("Cancel") { choosingLength = false }.keyboardShortcut(.cancelAction)
        Button("Set", action: setCustom).keyboardShortcut(.defaultAction)
      }
    }
    .padding(16)
    .frame(width: 260)
  }
  func setCustom() {
    focus.setLength(customLength)
    choosingLength = false
  }

  @ViewBuilder var controls: some View {
    GlassGroup {
      HStack(spacing: 1) {
        if !focus.active {
          ForEach(FocusSession.presets, id: \.self) { m in
            Button("\(m) min") { focus.setLength(m) }
              .buttonStyle(PillButtonStyle(fill: focus.length == m ? Color.fern : nil))
              .accessibilityAddTraits(focus.length == m ? .isSelected : [])
          }
          Button {
            customLength = focus.length
            choosingLength = true
          } label: {
            if isCustom { Text("\(focus.length) min") } else { Label("Custom", systemImage: "slider.horizontal.3") }
          }
          .buttonStyle(PillButtonStyle(fill: isCustom ? Color.fern : nil))
          .help("Choose any length")
          .accessibilityLabel(isCustom ? "Custom, \(focus.length) minutes" : "Custom length")
          .accessibilityAddTraits(isCustom ? .isSelected : [])
          .popover(isPresented: $choosingLength, arrowEdge: .bottom) { lengthChooser }
          Divider().frame(height: 22).padding(.horizontal, 1)
          Button(action: actions.startFocus) { Label("Start focus", systemImage: "play.fill") }
            .buttonStyle(PillButtonStyle(prominent: true))
        } else {
          Button {
            focus.running ? focus.pause() : focus.start()
          } label: {
            Label(focus.running ? "Pause" : "Resume", systemImage: focus.running ? "pause.fill" : "play.fill")
          }
          .buttonStyle(PillButtonStyle(prominent: true))
          Button(action: actions.endFocus) { Label("End", systemImage: "stop.fill") }
            .buttonStyle(PillButtonStyle())
        }
      }
      .padding(5)
      .fixedSize()
      .glass(in: Capsule())
    }
  }

  var settings: some View {
    VStack(alignment: .leading, spacing: 12) {
      Toggle("Hold reminders until the session ends", isOn: $prefs.holdDuringFocus)
      Divider()
      Toggle(isOn: $prefs.guardTreat) {
        VStack(alignment: .leading, spacing: 2) {
          Text("\(model.active.name) guards the \(model.active.persona.treat) \(model.active.persona.treatEmoji)")
          Text("Opening a distracting app costs a bite, at most one a minute. Finish with it whole and you share it.")
            .font(.caption).foregroundStyle(.secondary)
        }
      }
      if prefs.guardTreat {
        Divider()
        Text("Distracting apps").font(.system(.headline, design: .rounded))
        if prefs.distractions.isEmpty {
          Text("None yet. Add the apps that tend to pull you away.")
            .font(.caption).foregroundStyle(.secondary)
        }
        ForEach(prefs.distractions.map(AppChoice.named)) { app in
          HStack(spacing: 8) {
            if let icon = app.icon {
              Image(nsImage: icon).resizable().frame(width: 18, height: 18)
            }
            Text(app.name)
            Spacer()
            Button {
              prefs.distractions.removeAll { $0 == app.id }
            } label: {
              Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless).help("Remove").accessibilityLabel("Remove \(app.name)")
          }
        }
        Menu {
          ForEach(candidates) { app in
            Button(app.name) { prefs.distractions.append(app.id) }
          }
        } label: {
          Label("Add app", systemImage: "plus")
        }
        .menuStyle(.borderlessButton).fixedSize().disabled(candidates.isEmpty)
      }
      Divider()
      Text("\(model.active.name) settles down beside you and cheers when you finish. The time also shows in the menu bar.")
        .font(.caption).foregroundStyle(.secondary)
    }
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .glass(cornerRadius: 22)
  }
}

// MARK: - Reminders

private struct RemindersPage: View {
  @ObservedObject var routine: EyeBreaks
  @ObservedObject var reminders: Reminders
  let actions: HomeActions
  var body: some View {
    Form {
      Section {
        Toggle(isOn: Binding(get: { routine.enabled }, set: routine.setEnabled)) {
          Label("Eye-break reminders", systemImage: "eye.fill")
        }
        LabeledContent("Remind me every") {
          HStack(spacing: 6) {
            Stepper(
              value: Binding(get: { routine.minutes }, set: routine.setMinutes), in: 1...180
            ) {
              Text("\(routine.minutes) min").monospacedDigit()
            }
            Menu {
              ForEach([10, 20, 30, 45, 60], id: \.self) { value in
                Button("\(value) minutes") { routine.setMinutes(value) }
              }
            } label: {
              Image(systemName: "chevron.down.circle")
            }
            .menuStyle(.borderlessButton).fixedSize().accessibilityLabel("Common intervals")
          }
        }.disabled(!routine.enabled)
        LabeledContent {
          Button("Try now", action: actions.tryEyeBreak)
            .disabled(!routine.enabled || routine.phase == .resting)
        } label: {
          Text(routine.status).monospacedDigit()
        }
      } header: {
        Text("Eye breaks")
      } footer: {
        Text(
          "Your companion offers a 20-second break to look into the distance. A minute away from your Mac starts a fresh interval. Quiet mode pauses scheduled reminders."
        ).foregroundStyle(.secondary)
      }

      Section {
        if reminders.items.isEmpty {
          Text("No reminders yet. Add one below, or ask your companion in Chat.")
            .foregroundStyle(.secondary)
        }
        ForEach(reminders.items) { r in
          ReminderRow(reminder: r, reminders: reminders, tryIt: { actions.tryReminder(r.id) })
        }
        Menu {
          ForEach(CareReminder.templates, id: \.title) { t in
            Button {
              reminders.add(t)
            } label: {
              Label(t.title, systemImage: t.symbol)
            }
          }
          Divider()
          Button("Custom reminder") {
            reminders.add(CareReminder(title: "New reminder", symbol: "bell.fill", minutes: 30))
          }
        } label: {
          Label("Add reminder", systemImage: "plus")
        }
        .menuStyle(.borderlessButton).fixedSize()
      } header: {
        Text("Your reminders")
      } footer: {
        Text(
          "Repeating reminders count time at your desk, so they wait while you're away. Tip: say in Chat, “remind me to drink water every 40 minutes” or “remind me in 10 minutes to call Sam.”"
        ).foregroundStyle(.secondary)
      }
    }
    .formStyle(.grouped)
    .seeThrough()
    .formColumn()
  }
}

private struct ReminderRow: View {
  let reminder: CareReminder
  @ObservedObject var reminders: Reminders
  let tryIt: () -> Void
  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: reminder.symbol).foregroundStyle(.white)
        .font(.system(size: 13, weight: .semibold))
        .frame(width: 28, height: 28)
        .background(
          reminder.enabled ? Color.sage : Color.secondary,
          in: RoundedRectangle(cornerRadius: 7, style: .continuous))
      VStack(alignment: .leading, spacing: 2) {
        TextField(
          "Reminder",
          text: Binding(
            get: { reminder.title },
            set: { var r = reminder; r.title = $0; reminders.update(r) })
        )
        .textFieldStyle(.plain).labelsHidden()
        Text(reminders.caption(reminder)).font(.caption).foregroundStyle(.secondary)
          .monospacedDigit().lineLimit(1)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      if reminder.fireDate == nil {
        Text("\(reminder.minutes) min").monospacedDigit().foregroundStyle(.secondary)
          .fixedSize()
        Stepper(
          "Interval",
          value: Binding(
            get: { reminder.minutes },
            set: { var r = reminder; r.minutes = $0; reminders.update(r) }),
          in: 1...CareReminder.maxRepeatMinutes, step: 5
        )
        .labelsHidden()
      }
      Button(action: tryIt) { Image(systemName: "play.circle") }
        .buttonStyle(.borderless).help("Try this reminder now")
        .accessibilityLabel("Try \(reminder.title)")
      Toggle(
        "Enabled",
        isOn: Binding(
          get: { reminder.enabled },
          set: { var r = reminder; r.enabled = $0; reminders.update(r) })
      )
      .labelsHidden().toggleStyle(.switch).controlSize(.small)
      Button(role: .destructive) {
        reminders.remove(reminder.id)
      } label: {
        Image(systemName: "trash")
      }
      .buttonStyle(.borderless).help("Delete reminder").accessibilityLabel("Delete \(reminder.title)")
    }
  }
}

// MARK: - Settings

private struct SettingsPage: View {
  @ObservedObject var prefs: Prefs
  @ObservedObject var model: HomeModel
  @ObservedObject var rhythm: Rhythm
  @ObservedObject var updates: UpdateChecker
  let actions: HomeActions
  @State private var loginError: String?
  var body: some View {
    Form {
      Section("Personality") {
        Toggle(isOn: $prefs.quiet) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Quiet mode")
            Text("No spontaneous chatter or voice. Scheduled reminders pause.")
              .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Quiet mode")
        Picker("Chattiness", selection: $prefs.chatter) {
          Text("Rarely").tag(Prefs.Chatter.rarely)
          Text("Sometimes").tag(Prefs.Chatter.sometimes)
          Text("Often").tag(Prefs.Chatter.often)
        }
        .disabled(prefs.quiet)
        Toggle("Read replies aloud", isOn: $prefs.spoken)
      }
      Section("Manners") {
        Toggle(isOn: $prefs.mannerly) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Step away during calls and full-screen apps")
            Text(
              "Hides while your camera is on and leaves any display showing a full-screen app. Reminders wait until \(model.active.name) is back."
            )
            .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Step away during calls and full-screen apps")
        Toggle("Leave \(model.active.persona.trail.label)", isOn: $prefs.trails)
        Toggle(isOn: $prefs.dancesToMusic) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Dance when music plays")
            Text("Works with Music and Spotify.").font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Dance when music plays")
      }
      Section {
        Toggle(isOn: $prefs.smartChat) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Smarter chat with Apple Intelligence")
            Text(
              model.brain == .ready
                ? "\(model.active.name) writes replies and dreams on this Mac and can set reminders, start focus and more from what you say. Scripted replies take over if it can’t."
                : model.brain.note
            )
            .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Smarter chat with Apple Intelligence")
        .disabled(model.brain != .ready)
      } header: {
        Text("Chat")
      }
      Section {
        Toggle(isOn: $prefs.learnRhythm) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Learn my daily rhythm")
            Text(
              "\(model.active.name) notices the hours you’re at your desk, then greets you in the morning and nudges you when you work late. Kept on this Mac for 14 days."
            )
            .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Learn my daily rhythm")
        if prefs.learnRhythm && rhythm.learnedDays() == 0 {
          Text("Your usual hours appear here after your first full day.")
            .font(.caption).foregroundStyle(.secondary)
        } else if prefs.learnRhythm {
          RhythmGraph(profile: rhythm.profile())
          LabeledContent("Learned from \(rhythm.learnedDays()) day\(rhythm.learnedDays() == 1 ? "" : "s")") {
            Button("Reset", role: .destructive) { rhythm.reset() }.disabled(rhythm.days.isEmpty)
          }
        }
      } header: {
        Text("Your day")
      }
      Section("On your desktop") {
        Picker("Size", selection: $prefs.size) {
          Text("Small").tag(Prefs.Size.small)
          Text("Medium").tag(Prefs.Size.medium)
          Text("Large").tag(Prefs.Size.large)
        }
        .pickerStyle(.segmented)
        Toggle(
          "Stay on this display",
          isOn: Binding(get: { model.pinned }, set: { if $0 != model.pinned { actions.togglePin() } }))
        Toggle("Keep companion visible when showing the desktop", isOn: $prefs.keepOnDesktop)
        Toggle(isOn: $prefs.perches) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Sit on windows")
            Text("\(model.active.name) hops onto the front window, and tumbles off when you move or close it.")
              .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Sit on windows")
        Toggle(isOn: $prefs.laser) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Laser pointer")
            Text("Hold ⌥⌘ and move the pointer. \(model.active.name) chases the red dot.")
              .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Laser pointer")
        Toggle(isOn: $prefs.feelsMac) {
          VStack(alignment: .leading, spacing: 2) {
            Text("React to heat and battery")
            Text("A word when your Mac runs hot or the battery drops to 20%.")
              .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("React to heat and battery")
        LabeledContent("Find companion") {
          Button("Call to the pointer", action: actions.come)
        }
      }
      Section {
        Toggle(
          "Open meme at login",
          isOn: Binding(
            get: { prefs.launchAtLogin || prefs.loginNeedsApproval },
            set: { loginError = prefs.setLaunchAtLogin($0) }))
        if prefs.loginNeedsApproval {
          Text("Approve meme in System Settings → General → Login Items.")
            .font(.caption).foregroundStyle(.secondary)
        }
        if let loginError {
          Text(loginError).font(.caption).foregroundStyle(.red)
        }
        Toggle("Show My Companion when meme opens", isOn: $prefs.openHomeAtLaunch)
      } header: {
        Text("General")
      }
      Section {
        LabeledContent("Version") {
          Text(
            (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "–") + " ("
              + (Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "–") + ")")
        }
        Toggle(isOn: $prefs.checkUpdates) {
          VStack(alignment: .leading, spacing: 2) {
            Text("Check for updates")
            Text("Once a day, meme asks GitHub for the newest version number. Nothing about you or your Mac is sent.")
              .font(.caption).foregroundStyle(.secondary)
          }
        }
        .accessibilityLabel("Check for updates")
        .onChange(of: prefs.checkUpdates) { on in
          if on { actions.checkUpdates() } else { updates.forget() }
        }
        if prefs.checkUpdates {
          LabeledContent {
            HStack(spacing: 8) {
              if updates.checking { ProgressView().controlSize(.small) }
              if updates.newest != nil {
                Button("Download", action: actions.openUpdate)
              }
              Button("Check now", action: actions.checkUpdates).disabled(updates.checking)
            }
          } label: {
            Text(updates.status.isEmpty ? "Not checked yet" : updates.status)
              .foregroundStyle(.secondary)
          }
        }
        Text("Apart from that check, meme lives entirely on this Mac. No account, no tracking.")
          .font(.caption).foregroundStyle(.secondary)
      } header: {
        Text("About")
      }
    }
    .formStyle(.grouped)
    .seeThrough()
    .formColumn()
  }
}
