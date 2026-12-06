import AppKit
import SwiftUI

// My Companion: the one window for everything — meme's home, chat, focus,
// reminders and settings live side by side in a sidebar.

final class PetPortrait: ObservableObject {
  @Published var frame: NSImage?
  @Published var activity = "At home"
  @Published var sleeping = false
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
    let file = kind.illustration("idle", 0)
    guard let url=Bundle.main.url(forResource:file,withExtension:"png",subdirectory:"Art"), let image=NSImage(contentsOf:url) else {return nil}
    return (kind,image)
  })
}

private struct CollectionPage: View {
  @ObservedObject var model: HomeModel
  let choose: (CompanionKind)->Void
  var body: some View {
    ScrollView {
      VStack(alignment:.leading,spacing:18) {
        ForEach(CompanionKind.Family.allCases,id:\.self) { family in
          Text(family.rawValue).font(.title3.weight(.semibold))
          LazyVGrid(columns:[GridItem(.adaptive(minimum:125,maximum:220),spacing:12)],spacing:12) {
            ForEach(CompanionKind.allCases.filter{$0.family == family}) { kind in
              let selected = model.active == kind
              Button { choose(kind) } label: {
                VStack(alignment:.leading,spacing:3) {
                  if let image=kind.thumbnail { Image(nsImage:image).resizable().scaledToFit().frame(maxWidth:.infinity).frame(height:80) }
                  Text(kind.name).font(.headline)
                  Text(kind.species).font(.caption).foregroundStyle(.secondary)
                }.padding(12).frame(maxWidth:.infinity,alignment:.leading)
                  .background(selected ? Color.sage.opacity(0.13):Color.primary.opacity(0.035),in:RoundedRectangle(cornerRadius:14))
                  .overlay(RoundedRectangle(cornerRadius:14).strokeBorder(selected ? Color.sage : Color.secondary.opacity(0.25),lineWidth:selected ? 2:1))
                  .overlay(alignment:.topTrailing){if selected {Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.sage).padding(8)}}
              }.buttonStyle(.plain).accessibilityLabel("\(kind.name), \(kind.species)").accessibilityValue(selected ? "Active":"")
            }
          }
        }
      }.padding(22)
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
}

extension Color {
  /// meme's sage green, brighter in Dark Mode.
  static let sage = Color(
    nsColor: NSColor(name: nil) { a in
      a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        ? NSColor(calibratedRed: 0.58, green: 0.74, blue: 0.46, alpha: 1)
        : NSColor(calibratedRed: 0.29, green: 0.43, blue: 0.22, alpha: 1)
    })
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
      .safeAreaInset(edge: .bottom) { MoodFooter(journal: journal).padding(12) }
      .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 260)
    } detail: {
      detail.navigationTitle((model.place ?? .companion).title)
    }
    .tint(.sage)
  }
  @ViewBuilder var detail: some View {
    switch model.place ?? .companion {
    case .companion:
      CompanionPage(
        model: model, portrait: portrait, journal: journal, routine: routine,
        reminders: reminders, focus: focus, landscape: landscape, actions: actions)
    case .collection: CollectionPage(model:model,choose:actions.choose)
    case .chat: ChatPage(chat: chat, name:model.active.name, send: actions.send)
    case .focus: FocusPage(focus: focus, prefs: prefs, actions: actions)
    case .reminders: RemindersPage(routine: routine, reminders: reminders, actions: actions)
    case .settings: SettingsPage(prefs: prefs, model: model, actions: actions)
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
    content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
      .background(.background.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.separator.opacity(0.6)))
  }
}

// MARK: - Companion

private struct WindowSeat: View {
  let name:String
  @ObservedObject var portrait: PetPortrait
  let landscape: NSImage
  var body: some View {
    GeometryReader { g in
      ZStack(alignment: .bottom) {
        Image(nsImage: landscape).resizable().scaledToFill()
          .frame(width: g.size.width, height: g.size.height).clipped().accessibilityHidden(true)
        if let frame = portrait.frame {
          Image(nsImage: frame).resizable().scaledToFit()
            .frame(height: g.size.height * 0.72)
            .shadow(color: .brown.opacity(0.23), radius: 2, x: 0, y: 2)
            .padding(.bottom, g.size.height * 0.09)
            .accessibilityLabel(name + ", " + portrait.activity)
        }
      }.frame(width: g.size.width, height: g.size.height)
    }
    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    .overlay(alignment: .bottomLeading) {
      VStack(alignment: .leading, spacing: 1) {
        Text(name).font(.system(size: 26, weight: .semibold, design: .serif)).italic()
        Text(portrait.activity).font(.callout).foregroundStyle(.secondary)
      }
      .padding(.horizontal, 14).padding(.vertical, 9)
      .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
      .padding(14)
    }
    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.black.opacity(0.08)))
  }
}

private struct NapButton: View {
  @ObservedObject var portrait: PetPortrait
  let action: () -> Void
  var body: some View {
    Button(action: action) {
      Label(
        portrait.sleeping ? "Wake" : "Nap", systemImage: portrait.sleeping ? "sun.max.fill" : "moon.fill")
    }
  }
}

private struct CompanionPage: View {
  @ObservedObject var model: HomeModel
  let portrait: PetPortrait
  @ObservedObject var journal: Journal
  @ObservedObject var routine: EyeBreaks
  @ObservedObject var reminders: Reminders
  @ObservedObject var focus: FocusSession
  let landscape: NSImage
  let actions: HomeActions
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 22) {
        WindowSeat(name:model.active.name,portrait: portrait, landscape: landscape)
          .frame(height: 300)
          .overlay(alignment:.bottomTrailing) {
            Button(action: actions.trick) { Label(model.active.signature, systemImage:"sparkles") }
              .buttonStyle(.borderedProminent).disabled(focus.running || routine.phase == .asking || routine.phase == .resting).padding(12)
          }
          .overlay(alignment:.topLeading) {
            Button {model.place = .collection} label:{Label("Choose companion",systemImage:"square.grid.2x2")}
              .buttonStyle(.plain).padding(8).background(.regularMaterial,in:Capsule()).padding(12)
          }
          .overlay(alignment: .topTrailing) {
            HStack(spacing: 8) {
              Hearts(value: journal.happiness)
              Text(journal.mood).font(.caption.weight(.medium))
            }
            .padding(.horizontal, 11).padding(.vertical, 7)
            .background(.regularMaterial, in: Capsule()).padding(14)
          }
        HStack(spacing: 10) {
          Button(action: actions.play) { Label("Play ball", systemImage: "tennisball.fill") }
            .buttonStyle(.borderedProminent)
          Button(action: actions.treat) { Label(model.active.vehicle ? "Refuel":"Treat", systemImage:model.active.vehicle ? "fuelpump.fill":"fish.fill") }
          Button(action: actions.come) { Label("Come here", systemImage: "hand.wave.fill") }
          NapButton(portrait: portrait, action: actions.toggleNap)
          Spacer()
          Button {
            model.place = .chat
          } label: {
            Label("Chat", systemImage: "bubble.left.fill")
          }
        }
        .controlSize(.large)

        Text("Today").font(.title3.weight(.semibold))
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 12)], spacing: 12) {
          Stat(symbol: "eye.fill", value: journal.count(.breaks), label: "Eye breaks")
          Stat(symbol: "tennisball.fill", value: journal.count(.catches), label: "Catches")
          Stat(symbol: "timer", value: journal.count(.focusMinutes), label: "Focus minutes")
          Stat(symbol: "checkmark.circle.fill", value: journal.count(.cares), label: "Reminders done")
        }

        Text("Coming up").font(.title3.weight(.semibold))
        Card {
          VStack(alignment: .leading, spacing: 12) {
            if focus.active {
              UpcomingRow(
                symbol: "timer", title: "Focus session",
                caption: focus.running ? "\(focus.clock) left" : "Paused at \(focus.clock)")
            }
            UpcomingRow(symbol: "eye.fill", title: "Eye break", caption: routine.status)
            ForEach(reminders.items.filter(\.enabled).prefix(4)) { r in
              UpcomingRow(symbol: r.symbol, title: r.title, caption: reminders.caption(r))
            }
            HStack {
              Spacer()
              Button("Manage reminders…") { model.place = .reminders }
                .buttonStyle(.link)
            }
          }
        }
      }
      .padding(24)
      .frame(maxWidth: 860)
      .frame(maxWidth: .infinity)
    }
  }
}

private struct Stat: View {
  let symbol: String
  let value: Int
  let label: String
  var body: some View {
    Card {
      VStack(alignment: .leading, spacing: 6) {
        Image(systemName: symbol).foregroundStyle(Color.sage).font(.title3)
        Text("\(value)").font(.system(size: 28, weight: .semibold, design: .rounded))
          .monospacedDigit()
        Text(label).font(.callout).foregroundStyle(.secondary)
      }
    }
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
        .background(Color.sage, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
      Text(title)
      Spacer()
      Text(caption).foregroundStyle(.secondary).monospacedDigit()
    }
  }
}

// MARK: - Chat

private struct ChatPage: View {
  
  @ObservedObject var chat: ChatLog
  let name:String
  let send: (String) -> Void
  @State private var draft = ""
  @FocusState private var typing: Bool
  let suggestions = [
    "Play ball", "Come here", "Have a treat", "Tell me a joke", "Start a focus session",
    "Remind me to stretch every 45 minutes", "Take a nap",
  ]
  var body: some View {
    VStack(spacing: 0) {
      ScrollViewReader { proxy in
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 10) {
            ForEach(chat.lines) { line in ChatRow(line: line).id(line.id) }
          }.padding(20)
        }
        .onAppear { proxy.scrollTo(chat.lines.last?.id, anchor: .bottom) }
        .onChange(of: chat.lines.count) { _ in
          withAnimation(.easeOut(duration: 0.2)) {
            proxy.scrollTo(chat.lines.last?.id, anchor: .bottom)
          }
        }
      }
      Divider()
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          ForEach(suggestions, id: \.self) { s in
            Button(s) { send(s) }.buttonStyle(.bordered).controlSize(.small)
          }
        }.padding(.horizontal, 16).padding(.top, 12)
      }
      HStack(spacing: 8) {
        TextField("Message \(name)", text: $draft)
          .textFieldStyle(.roundedBorder).controlSize(.large)
          .focused($typing)
          .onSubmit(submit)
          .help("Type, or use Dictation, then press Return")
        Button(action: submit) {
          Image(systemName: "arrow.up.circle.fill").font(.system(size: 24))
        }
        .buttonStyle(.plain).foregroundStyle(Color.sage)
        .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
        .keyboardShortcut(.defaultAction)
        .accessibilityLabel("Send")
      }.padding(16)
    }
    .onAppear { typing = true }
  }
  func submit() {
    let line = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !line.isEmpty else { return }
    draft = ""
    send(String(line.prefix(500)))
  }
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
        .frame(width: 28, height: 28).background(Color.sage.opacity(0.18)).clipShape(Circle())
        .accessibilityHidden(true)
      } else {
        Spacer(minLength: 80)
      }
      Text(line.text)
        .textSelection(.enabled)
        .padding(.horizontal, 13).padding(.vertical, 8)
        .foregroundStyle(line.fromMeme ? Color.primary : Color.white)
        .background(
          line.fromMeme ? AnyShapeStyle(.quaternary) : AnyShapeStyle(Color.sage),
          in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(maxWidth: 440, alignment: line.fromMeme ? .leading : .trailing)
        .accessibilityLabel((line.fromMeme ? line.kind.name + ": " : "You: ") + line.text)
      if line.fromMeme { Spacer(minLength: 80) }
    }
  }
}

// MARK: - Focus

private struct FocusPage: View {
  @ObservedObject var focus: FocusSession
  @ObservedObject var prefs: Prefs
  let actions: HomeActions
  var body: some View {
    ScrollView {
      VStack(spacing: 26) {
        ZStack {
          Circle().stroke(.quaternary, lineWidth: 14)
          Circle().trim(from: 0, to: focus.active ? focus.progress : 0)
            .stroke(Color.sage, style: StrokeStyle(lineWidth: 14, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .animation(.linear(duration: 0.9), value: focus.progress)
          VStack(spacing: 4) {
            Text(focus.clock).font(.system(size: 56, weight: .semibold, design: .rounded))
              .monospacedDigit()
            Text(focus.running ? "Focusing" : focus.active ? "Paused" : "Ready when you are")
              .foregroundStyle(.secondary)
          }
        }
        .frame(width: 250, height: 250)
        .accessibilityElement(children: .combine)

        Picker(
          "Length",
          selection: Binding(get: { focus.length }, set: { focus.setLength($0) })
        ) {
          ForEach([15, 25, 50, 90], id: \.self) { Text("\($0) min").tag($0) }
        }
        .pickerStyle(.segmented).labelsHidden().frame(width: 340).disabled(focus.active)

        HStack(spacing: 12) {
          if !focus.active {
            Button(action: actions.startFocus) {
              Label("Start focus", systemImage: "play.fill").frame(minWidth: 140)
            }.buttonStyle(.borderedProminent)
          } else {
            Button {
              focus.running ? focus.pause() : focus.start()
            } label: {
              Label(
                focus.running ? "Pause" : "Resume",
                systemImage: focus.running ? "pause.fill" : "play.fill"
              ).frame(minWidth: 110)
            }.buttonStyle(.borderedProminent)
            Button(role: .destructive, action: actions.endFocus) {
              Label("End", systemImage: "stop.fill").frame(minWidth: 80)
            }
          }
        }.controlSize(.large)

        Form {
          Toggle("Hold reminders until the session ends", isOn: $prefs.holdDuringFocus)
        }
        .formStyle(.grouped).scrollDisabled(true).frame(width: 440, height: 70)

        Text(
          "Your companion settles down beside you and cheers when you finish. The time also shows in the menu bar."
        )
        .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
        .frame(maxWidth: 420)
      }
      .padding(32).frame(maxWidth: .infinity)
    }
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
          in: 1...600, step: 5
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
        Picker("Chattiness", selection: $prefs.chatter) {
          Text("Rarely").tag(Prefs.Chatter.rarely)
          Text("Sometimes").tag(Prefs.Chatter.sometimes)
          Text("Often").tag(Prefs.Chatter.often)
        }
        .disabled(prefs.quiet)
        Toggle("Read replies aloud", isOn: $prefs.spoken)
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
        Text("meme lives entirely on this Mac. No account, no network, no tracking.")
          .font(.caption).foregroundStyle(.secondary)
      } header: {
        Text("About")
      }
    }
    .formStyle(.grouped)
  }
}
