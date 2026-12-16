import AVFoundation
import AppKit
import SwiftUI

final class Companion: NSObject, NSApplicationDelegate, NSMenuDelegate {
  let petView = ToyView(), ballView = ToyView(), bubbleView = Bubble()
  lazy var pet = Overlay(size: NSSize(width: 116, height: 126), view: petView)
  lazy var toy = Overlay(size: NSSize(width: 26, height: 26), view: ballView)
  lazy var bubble = Overlay(size: NSSize(width: 160, height: 38), view: bubbleView)
  static let testDomain = "local.memecat.eyeBreakTest.\(ProcessInfo.processInfo.processIdentifier)"
  let store =
    CommandLine.arguments.contains("--smoke-test") || CommandLine.arguments.contains("--brain-eval")
    ? UserDefaults(suiteName: Companion.testDomain)! : UserDefaults.standard
  lazy var routine = EyeBreaks(defaults: store)
  lazy var reminders = Reminders(defaults: store)
  lazy var journal = Journal(defaults: store)
  lazy var prefs = Prefs(defaults: store)
  lazy var focus = FocusSession(defaults: store)
  /// 2.1.1: `-memePretendVersion 1.0` (a launch argument, never saved) tests the update notice.
  lazy var updates = UpdateChecker(
    defaults: store,
    current: (CommandLine.arguments.contains("--smoke-test") ? nil : UserDefaults.standard.string(forKey: "memePretendVersion"))
      ?? (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"))
  var updateTimer: Timer?
  lazy var chatLog = ChatLog(kind:homeModel.active)
  let homeModel = HomeModel()
  var activeCare: UUID?
  // 1.8: focus guard, manners, trails and music.
  let guardian = FocusGuard()
  let treatView = TreatView()
  lazy var treatPanel = Overlay(size: NSSize(width: 46, height: 46), view: treatView)
  var presence = Presence()
  // 2.2: sitting on windows, the laser pointer and the Mac's health.
  var spotter = WindowSpotter()
  var perch: Ledge?
  var air: Airborne?
  /// She's on her way to stand under a window, to jump up once she's there.
  var headingForLedge = false
  var lastFooting = 0.0, leavePerchAt = 0.0
  var laserInput: () -> (held: Bool, at: CGPoint) = { (laserKeysDown(), NSEvent.mouseLocation) }
  let laserView = LaserView()
  lazy var laserPanel = Overlay(size: NSSize(width: LaserView.size, height: LaserView.size), view: laserView)
  var laserOn = false, laserPounces = 0, nextLaserPlan = 0.0, nextPounce = 0.0
  var laserHeld: (since: Double, at: CGPoint)?
  var laserTimer: Timer?
  var health = MacHealth()
  var feelings = MacFeelings()
  var nextHealthCheck = 0.0
  var deskVoice: DeskVoice { homeModel.active.deskVoice }
  enum Shy { case call, fullScreen }
  var shy: Shy?
  var coveredDisplays: [Int] = []
  var trailPanels: [Overlay] = []
  var trailBorn: [Double] = []
  var lastTrail = CGPoint.zero
  var musicPlaying = false, danceLinePending = false, nextDance = 0.0
  /// A dance lasts a few seconds: she stays put, bobs, changes pose on the beat and sends up notes.
  var danceStart = 0.0, danceUntil = 0.0, lastNote = 0.0
  var dancing: Bool { now < danceUntil }
  static let danceLength = 4.2, beat = 0.42
  lazy var notePanels: [Overlay] = (0..<4).map { _ in
    let view = TreatView()
    view.emoji = "🎵"
    let panel = Overlay(size: NSSize(width: 34, height: 34), view: view)
    panel.ignoresMouseEvents = true
    return panel
  }
  var noteBorn = [Double](repeating: 0, count: 4), noteFrom = [CGPoint](repeating: .zero, count: 4)
  var persona: Persona { homeModel.active.persona }
  // 1.9: memory.
  lazy var rhythm = Rhythm(defaults: store)
  lazy var diary = DreamDiary(defaults: store)
  var memoryVoice: MemoryVoice { homeModel.active.memoryVoice }
  var askingSpot = false, spotAskUntil = 0.0
  // 2.0: the on-device model, when this Mac has one. Nil in the smoke test unless a fake is set.
  var brain: Brain? = CommandLine.arguments.contains("--smoke-test") ? nil : makeBrain()
  /// What the last chat line did, for `--brain-eval`.
  var lastAction = ""
  var thinking = 0 { didSet { homeModel.thinking = thinking > 0 } }
  var smartChat: Bool { prefs.smartChat && brain?.status == .ready }
  var spotCandidate: FocusSpot?
  let reminderView = Bubble()
  lazy var reminder = Overlay(size: NSSize(width: 285, height: 80), view: reminderView)
  var lastRoutineSample = 0.0
  var routineSleeping = false
  var homeWindow: NSWindow?
  let portrait = PetPortrait()
  func syncPortrait() {
    let activity: String
    switch (routine.phase, napping, ball != nil, state) {
    case _ where shy == .call: activity = "Hiding during your call"
    case _ where shy == .fullScreen: activity = "Giving you the full screen"
    case (.asking, _, _, _): activity = "Offering an eye break"
    case (.resting, _, _, _): activity = "Taking a break with you"
    case _ where showingCare: activity = "Reminding you of something"
    case _ where focus.running && guardian.active:
      activity = "Guarding the \(persona.treat)"
    case _ where focus.running: activity = "Guarding your focus"
    case _ where dancing: activity = "Dancing to the music"
    case _ where laserOn: activity = "Chasing the red dot"
    case _ where perch != nil && !napping: activity = "Sitting on your window"
    case (_, true, _, _): activity = homeModel.active.vehicle ? "Taking a pit stop":"Curled up for a nap"
    case (_, _, true, _): activity = "Playing fetch"
    case (_, _, _, "running-left"), (_, _, _, "running-right"): activity = homeModel.active.travelActivity
    case (_, _, _, "signature"): activity = homeModel.active.signature
    case (_, _, _, "waving"): activity = "Waving hello"
    case (_, _, _, "review"): activity = "Inspecting your work"
    default: activity = "Keeping you company"
    }
    portrait.forgetOldWords()
    portrait.update(
      frame: petView.picture ?? art["idle"]?.first, activity: activity, sleeping: napping)
  }
  @objc func showHome() { showHome(nil) }
  func showHome(_ place: Place?) {
    if let place { homeModel.place = place }
    if let status = brain?.status, homeModel.brain != status { homeModel.brain = status }

    if homeWindow == nil {
      guard let url = Bundle.main.url(forResource: "window-seat", withExtension: "jpg"),
        let room = NSImage(contentsOf: url)
      else { return }
      let actions = HomeActions(
        choose:{ [weak self] in self?.choose($0) },
        trick: { [weak self] in self?.performTrick() },
        play: { [weak self] in self?.toss() }, treat: { [weak self] in self?.treat() },
        come: { [weak self] in self?.come() }, toggleNap: { [weak self] in self?.toggleNap() },
        togglePin: { [weak self] in self?.togglePin() },
        send: { [weak self] in self?.reply($0) },
        tryEyeBreak: { [weak self] in self?.routine.ask() },
        tryReminder: { [weak self] in self?.reminders.trigger($0) },
        startFocus: { [weak self] in self?.startFocus() },
        endFocus: { [weak self] in self?.endFocus() },
        describeSpot: { [weak self] in self?.spotDescription($0) ?? "" },
        openUpdate: { [weak self] in self?.openUpdate() },
        checkUpdates: { [weak self] in self?.checkForUpdates(force: true) })
      let root = HomeView(
        model: homeModel, focus: focus, portrait: portrait, routine: routine,
        reminders: reminders, journal: journal, prefs: prefs, chat: chatLog, guardian: guardian,
        rhythm: rhythm, diary: diary, updates: updates, landscape: room,
        actions: actions)
      let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 940, height: 660),
        styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
        backing: .buffered, defer: false)
      window.title = "My Companion"
      window.isReleasedWhenClosed = false
      window.contentViewController = NSHostingController(rootView: root)
      window.toolbar = NSToolbar(identifier: "meme-home")
      window.toolbarStyle = .unified
      window.setContentSize(NSSize(width: 940, height: 660))
      window.contentMinSize = NSSize(width: 780, height: 540)
      window.center()
      window.setFrameAutosaveName("meme-my-companion")
      homeWindow = window
    }
    syncPortrait()
    if homeWindow?.isMiniaturized == true { homeWindow?.deminiaturize(nil) }
    NSApp.activate(ignoringOtherApps: true)
    homeWindow?.makeKeyAndOrderFront(nil)
  }
  @objc func showChat() { showHome(.chat) }
  @objc func showSettings() { showHome(.settings) }
  @objc func showReminders() { showHome(.reminders) }
  @objc func showFocus() { showHome(.focus) }
  @objc func showCompanionPage() { showHome(.companion) }
  @objc func showCollection() { showHome(.collection) }
  func installMainMenu() {
    let bar = NSMenu()
    func submenu(_ title: String) -> NSMenu {
      let item = NSMenuItem()
      let sub = NSMenu(title: title)
      item.submenu = sub
      bar.addItem(item)
      return sub
    }
    func add(
      _ menu: NSMenu, _ title: String, _ action: Selector, _ key: String = "",
      _ mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil
    ) {
      let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
      item.keyEquivalentModifierMask = mods
      item.target = target ?? self
    }
    let appMenu = submenu("meme")
    add(appMenu, "About meme", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), target: NSApp)
    appMenu.addItem(.separator())
    add(appMenu, "Settings…", #selector(showSettings), ",")
    appMenu.addItem(.separator())
    add(appMenu, "Hide meme", #selector(NSApplication.hide(_:)), "h", target: NSApp)
    add(appMenu, "Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h",
      [.command, .option], target: NSApp)
    add(appMenu, "Show All", #selector(NSApplication.unhideAllApplications(_:)), target: NSApp)
    appMenu.addItem(.separator())
    add(appMenu, "Quit meme", #selector(quit), "q")
    let edit = submenu("Edit")
    for (title, selector, key, mods) in [
      ("Undo", "undo:", "z", NSEvent.ModifierFlags.command),
      ("Redo", "redo:", "z", [.command, .shift]),
      ("", "", "", []),
      ("Cut", "cut:", "x", .command), ("Copy", "copy:", "c", .command),
      ("Paste", "paste:", "v", .command), ("Select All", "selectAll:", "a", .command),
    ] as [(String, String, String, NSEvent.ModifierFlags)] {
      if title.isEmpty {
        edit.addItem(.separator())
        continue
      }
      let item = edit.addItem(
        withTitle: title, action: NSSelectorFromString(selector), keyEquivalent: key)
      item.keyEquivalentModifierMask = mods
    }
    let go = submenu("Go")
    // Same order as the sidebar.
    add(go, "Companion", #selector(showCompanionPage), "1")
    add(go, "Collection", #selector(showCollection), "2")
    add(go, "Chat", #selector(showChat), "3")
    add(go, "Focus", #selector(showFocus), "4")
    add(go, "Reminders", #selector(showReminders), "5")
    add(go, "Settings", #selector(showSettings), "6")
    let pet = submenu("Pet")
    add(pet, "Perform Signature Move", #selector(performTrick), "t")
    add(pet, "Toss a Ball", #selector(toss), "b")
    add(pet, "Give a Treat", #selector(treat), "t", [.command, .shift])
    add(pet, "Come Here", #selector(come), "j")
    add(pet, "Sit on Window or Hop Down", #selector(toggleWindowSeat), "u", [.command, .shift])
    add(pet, "Nap or Wake", #selector(toggleNap), "n", [.command, .shift])
    pet.addItem(.separator())
    add(pet, "Start or End Focus", #selector(toggleFocus), "f", [.command, .shift])
    add(pet, "Quiet Mode", #selector(toggleQuiet), "q", [.command, .shift])
    let windows = submenu("Window")
    add(windows, "Close", #selector(NSWindow.performClose(_:)), "w", target: nil)
    add(windows, "Minimize", #selector(NSWindow.performMiniaturize(_:)), "m", target: nil)
    add(windows, "Zoom", #selector(NSWindow.performZoom(_:)), target: nil)
    windows.addItem(.separator())
    add(windows, "My Companion", #selector(showHome as () -> Void), "0")
    NSApp.windowsMenu = windows
    NSApp.mainMenu = bar
  }
  var reminderButtons: [NSButton] = []
  func setupRoutine() {
    reminderView.appearance = NSAppearance(named: .aqua)
    routine.finished = { [weak self] in
      guard let self else { return }
      self.journal.record(.breaks, joy: 5)
      self.say(self.pick(["Welcome back, human.", "Eyes refreshed. Mine too.", "Good stretch."]))
    }
    focus.finished = { [weak self] minutes in self?.focusFinished(minutes) }
    reminderButtons = ["Start", "Snooze 5 min", "Skip"].enumerated().map { i, title in
      let b = NSButton(title: title, target: self, action: #selector(reminderChoice(_:)))
      b.bezelStyle = .rounded
      b.tag = i
      b.setAccessibilityLabel(title + " eye break")
      return b
    }
    let row = NSStackView(views: reminderButtons)
    row.spacing = 6
    row.translatesAutoresizingMaskIntoConstraints = false
    reminderView.addSubview(row)
    NSLayoutConstraint.activate([
      row.centerXAnchor.constraint(equalTo: reminderView.centerXAnchor),
      row.bottomAnchor.constraint(equalTo: reminderView.bottomAnchor, constant: -13),
    ])
    let center = NSWorkspace.shared.notificationCenter
    for n in [
      NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
      NSWorkspace.sessionDidResignActiveNotification,
    ] {
      center.addObserver(self, selector: #selector(pauseRoutine), name: n, object: nil)
    }
    for n in [
      NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification,
      NSWorkspace.sessionDidBecomeActiveNotification,
    ] {
      center.addObserver(self, selector: #selector(resumeRoutine), name: n, object: nil)
    }
    lastRoutineSample = now
  }
  @objc func pauseRoutine() {
    routineSleeping = true
    routine.reset()
    reminder.orderOut(nil)
  }
  @objc func resumeRoutine() {
    routineSleeping = false
    routine.reset()
    lastRoutineSample = now
  }
  var showingEye: Bool { routine.phase != .counting && !routineSleeping }
  var showingCare: Bool { !showingEye && !routineSleeping && activeCare != nil }
  var showingSpot: Bool { askingSpot && !showingEye && !showingCare && !routineSleeping }
  @objc func reminderChoice(_ sender: NSButton) {
    if showingEye {
      switch sender.tag {
      case 0: routine.start()
      case 1:
        routine.snooze()
        say("Five more minutes.")
      default:
        routine.skip()
        say("Okay, human.")
      }
    } else if showingSpot {
      askingSpot = false
      if sender.tag == 0, let spot = spotCandidate {
        prefs.focusSpot = spot
        act("waving", 1.2)
        say("I’ll remember this spot.")
      } else {
        say("Just today, then.")
      }
    } else if let id = activeCare {
      activeCare = nil
      if sender.tag == 0 {
        reminders.complete(id)
        journal.record(.cares, joy: 3)
        act("waving", 1.2)
        say(pick(["Proud of you.", "Good human.", "Noted. Treat later?", "Look at you, adulting."]))
      } else {
        reminders.later(id)
        say("Ten more minutes, then.")
      }
    }
  }
  func renderReminder() {
    let eye = showingEye
    let spot = !eye && !showingCare && showingSpot
    let asking = eye ? routine.phase == .asking : true
    var text: String
    if eye {
      text = asking ? "Rest your eyes for 20 seconds?" : "Look into the distance · \(routine.seconds)s"
    } else if spot {
      text = memoryVoice.spotAsk
    } else {
      text = activeCare.flatMap(reminders.item)?.title ?? ""
    }
    let titles =
      eye ? ["Start", "Snooze 5 min", "Skip"] : spot ? ["Remember", "Just today"] : ["Done", "Later"]
    for (i, b) in reminderButtons.enumerated() {
      b.isHidden = i >= titles.count
      if i < titles.count && b.title != titles[i] {
        b.title = titles[i]
        b.setAccessibilityLabel(titles[i] + (eye ? " eye break" : spot ? " focus spot" : " reminder"))
      }
    }
    let font = [NSAttributedString.Key.font: NSFont.systemFont(ofSize: 14, weight: .semibold)]
    while (text as NSString).size(withAttributes: font).width > 420 && text.count > 4 {
      text = String(text.dropLast(2)) + "…"
    }
    let width = min(460, max(eye ? 285 : 220, ceil((text as NSString).size(withAttributes: font).width) + 44))
    let size = NSSize(width: width, height: asking ? 83 : 42)
    if reminder.frame.size != size { reminder.setContentSize(size) }
    reminder.ignoresMouseEvents = !asking
    reminderView.controlsHeight = asking ? 32 : 0
    if reminderView.line != text { reminderView.line = text }
    reminderView.subviews.first?.isHidden = !asking
    placeBubble(reminder)
    if !reminder.isVisible { reminder.orderFrontRegardless() }
  }
  func placeBubble(_ panel: NSPanel) {
    let d = world.displays[world.nearest(location)]
    let size = panel.frame.size
    let x = max(d.usable.minX, min(location.x - size.width / 2, d.usable.maxX - size.width))
    let y = min(location.y + pet.frame.height - 3, d.usable.maxY - size.height)
    let p = CGPoint(x: round(x), y: round(y))
    if panel.frame.origin != p { panel.setFrameOrigin(p) }
  }
  let voice = AVSpeechSynthesizer()
  var status: NSStatusItem!
  let menu = NSMenu()
  var clock: Timer?
  var world = World(displays: [])
  var location = CGPoint.zero, route = [CGPoint]()
  var ball: RollingBall?
  var art = [String: [NSImage]](), masks = [String: [NSBitmapImageRep]]()
  var state = "idle", stateSince = 0.0, actionUntil = 0.0, nextMove = 0.0, nextRemark = 0.0,
    bubbleUntil = 0.0
  var lastTick = 0.0, nextChase = 0.0, lastBat = 0.0
  var batCount = 0, lastRemark = ""
  var napping = false, dragging = false, draggingBall = false, moved = false
  var down = CGPoint.zero, offset = CGPoint.zero, lastDrag = CGPoint.zero,
    dragVelocity = CGVector.zero, dragTime = 0.0
  var pinned: UInt32?
  var quiet: Bool {
    get { prefs.quiet }
    set { prefs.quiet = newValue }
  }
  var spoken: Bool {
    get { prefs.spoken }
    set { prefs.spoken = newValue }
  }
  var held: Bool { quiet || shy != nil || (focus.running && prefs.holdDuringFocus) }
  var scale: CGFloat { prefs.scale }
  func applyPrefs() {
    if !prefs.perches { hopDown() }
    for panel in [pet, toy, bubble, reminder, treatPanel, laserPanel] + trailPanels {
      if prefs.keepOnDesktop {
        panel.collectionBehavior.insert(.stationary)
      } else {
        panel.collectionBehavior.remove(.stationary)
      }
    }
    let size = NSSize(width: round(116 * scale), height: round(126 * scale))
    if pet.frame.size != size { pet.setContentSize(size) }
    if quiet || !spoken { voice.stopSpeaking(at: .immediate) }
    if quiet { bubbleUntil = 0 }
    if !prefs.trails { for panel in trailPanels { panel.orderOut(nil) } }
    if !prefs.guardTreat && guardian.active {
      guardian.end()
      treatPanel.orderOut(nil)
    }
    if !prefs.mannerly { setShy(nil) }
  }
  var now: Double { ProcessInfo.processInfo.systemUptime }
  func applicationDidFinishLaunching(_ n: Notification) {
    do { try loadArt(CompanionKind.saved(in:store)) } catch {
      let a = NSAlert(error: error)
      a.runModal()
      NSApp.terminate(nil)
      return
    }
    ballView.ball = true
    bubble.ignoresMouseEvents = true
    laserPanel.ignoresMouseEvents = true
    ballView.setAccessibilityLabel("Throwable ball")
    petView.pressed = { [weak self] p in self?.startDrag(p, ball: false) }
    petView.droppedText = { [weak self] text in self?.receiveNote(text) }
    petView.registerForDraggedTypes([.string])
    ballView.pressed = { [weak self] p in self?.startDrag(p, ball: true) }
    for v in [petView, ballView] {
      v.dragged = { [weak self] p in self?.drag(p) }
      v.released = { [weak self] p in self?.release(p) }
      v.context = { [weak self] e, v in
        if let self { NSMenu.popUpContextMenu(menu, with: e, for: v) }
      }
    }
    prefs.changed = { [weak self] in self?.applyPrefs() }
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    status.button?.imagePosition = .imageLeading
    status.button?.font = NSFont.monospacedDigitSystemFont(
      ofSize: NSFont.systemFontSize, weight: .regular)
    status.button?.image = NSImage(
      systemSymbolName: "pawprint.fill", accessibilityDescription: "meme")
    status.button?.toolTip = homeModel.active.name + " · " + homeModel.active.species
    status.menu = menu
    menu.delegate = self
    rebuildMenu()
    NotificationCenter.default.addObserver(
      self, selector: #selector(refresh), name: NSApplication.didChangeScreenParametersNotification,
      object: nil)
    installMainMenu()
    setupRoutine()
    treatPanel.ignoresMouseEvents = true
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(appActivated(_:)),
      name: NSWorkspace.didActivateApplicationNotification, object: nil)
    for name in ["com.apple.Music.playerInfo", "com.spotify.client.PlaybackStateChanged"] {
      DistributedNotificationCenter.default().addObserver(
        self, selector: #selector(musicChanged(_:)), name: Notification.Name(name), object: nil)
    }
    refresh()
    guard !world.displays.isEmpty else { return }
    let d = world.displays[world.nearest(NSEvent.mouseLocation)]
    location = d.resting(d.usable.maxX - 130)
    applyPrefs()
    pet.orderFrontRegardless()
    let missed = journal.happiness < 40
    journal.cheer(3)
    greet()
    if missed { say("There you are. I missed you.") }
    lastTick = now
    let t = Timer(
      timeInterval: 1 / 30, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
    t.tolerance = 0.006
    clock = t
    RunLoop.main.add(t, forMode: .common)
    let smoking = CommandLine.arguments.contains("--smoke-test")
    if prefs.openHomeAtLaunch || smoking { showHome() }
    if smoking { smoke() }
    if CommandLine.arguments.contains("--brain-eval") { Task { @MainActor in await self.brainEval() } }
    if !smoking && !CommandLine.arguments.contains("--brain-eval") {
      // The check itself waits a day between requests; this only gives it a chance to run.
      checkForUpdates()
      updateTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in self?.checkForUpdates() }
    }
    // Sits on My Companion even when another app is in front, for checks that shouldn't take focus.
    if CommandLine.arguments.contains("--own-window") {
      let me = ProcessInfo.processInfo.processIdentifier
      spotter = WindowSpotter(windows: { WindowSpotter.onScreen().filter { $0.pid == me } }, front: { me })
    }
    if CommandLine.arguments.contains("--laser-demo") {
      // Draws the dot in a slow loop, for screen recordings and checks without holding keys.
      let d = world.displays[world.nearest(location)].usable
      laserInput = { [weak self] in
        let t = CGFloat(self?.now ?? 0)
        return (true, CGPoint(x: d.midX + d.width * 0.28 * sin(t * 0.7), y: d.minY + 130 + 90 * sin(t * 1.9)))
      }
    }
    if CommandLine.arguments.contains("--settings") { showSettings() }
    if CommandLine.arguments.contains("--collection") { showCollection() }
  }
  func choose(_ kind:CompanionKind) {
    guard homeModel.active != kind else {return}
    do { try loadArt(kind) } catch { NSAlert(error:error).runModal();return }
    store.set(kind.rawValue,forKey:"activeCompanion")
    treatView.emoji = kind.persona.treatEmoji
    status.button?.toolTip=kind.name + " · " + kind.species
    if !focus.running && !napping {act("waving",1.2)}
    say(kind.hello)
    syncPortrait()
  }
  func loadArt(_ kind: CompanionKind) throws {
    typealias Frame = (NSImage, NSBitmapImageRep)
    let catCounts = ["idle":6, "waving":4, "jumping":5, "failed":8, "waiting":6, "running":6,
      "review":6, "running-right":8, "running-left":8, "look-row-9":8, "look-row-10":8]
    let crewSequences = ["idle":[0,0,0,1,0,0], "waving":[0,1,1,0], "jumping":[0,1,2,3,0],
      "failed":[2,3,3,0], "waiting":[0,1,0,0], "running":[1,2,1,0], "review":[0,1,1,0],
      "running-right":[0,2,3,1], "running-left":[0,2,3,1]]
    let sequences = kind == .meme ? catCounts.mapValues { Array(0..<$0) } : crewSequences
    var cache = [String:Frame](), states = [String:[Frame]]()
    func frame(named name: String) throws -> Frame {
      if let frame = cache[name] { return frame }
      guard let frame = Artwork.load(name) else {
        throw NSError(domain: "meme", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid illustration " + name])
      }
      cache[name] = frame
      return frame
    }
    for (pose, indices) in sequences {
      states[pose] = try indices.map { try frame(named: kind.illustration(pose, $0)) }
    }
    let dancePoses: [Frame]
    if kind == .meme {
      dancePoses = try [0, 1, 0, 2, 0, 3, 2, 0].map { try frame(named: "dance-meme-" + String($0)) }
    } else {
      dancePoses = try [0, 1, 2, 1, 0, 1, 3, 1].map { try frame(named: kind.illustration("idle", $0)) }
    }
    states["dance"] = CompanionAnimation.dance(kind, poses: dancePoses)
    let sleepArt = kind.family == .animals ? "sleep-" + kind.rawValue : kind.illustration("idle", 0)
    states["sleep"] = CompanionAnimation.rest(kind, pose: try frame(named: sleepArt))
    states["signature"] = states["jumping"]
    let pictures=states.mapValues { $0.map { $0.0 } }, hitMasks=states.mapValues { $0.map { $0.1 } }
    art=pictures;masks=hitMasks;homeModel.active=kind;routine.petName=kind.name
    petView.picture=art["idle"]?.first
    petView.setAccessibilityLabel(kind.name + ", " + kind.species)
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    showHome()
    return true
  }
  @objc func refresh() {
    world = World(
      displays: NSScreen.screens.map { Display(bounds: $0.frame, usable: $0.visibleFrame) })
    guard !world.displays.isEmpty else { return }
    if let pin = pinned, !NSScreen.screens.contains(where: { screenID($0) == pin }) { pinned = nil }
    homeModel.pinned = pinned != nil
    dropPerch()
    let available = eligible()
    let nearest = world.nearest(location)
    let d = world.displays[available.contains(nearest) ? nearest : available[0]]
    location = d.resting(location.x)
    route = []
    nextMove = now + 4
    if let b = ball, !available.contains(world.containing(b.p) ?? -1) { clearBall() }
  }
  func screenID(_ screen: NSScreen) -> UInt32? {
    (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
  }
  func eligible() -> [Int] {
    if let p = pinned, let i = NSScreen.screens.firstIndex(where: { screenID($0) == p }),
      world.displays.indices.contains(i)
    {
      return [i]
    }
    return Array(world.displays.indices)
  }
  func menuNeedsUpdate(_ menu: NSMenu) { rebuildMenu() }
  func rebuildMenu() {
    menu.removeAllItems()
    func item(_ name: String, _ action: Selector, _ checked: Bool = false, _ symbol: String? = nil) {
      let m = menu.addItem(withTitle: name, action: action, keyEquivalent: "")
      m.target = self
      m.state = checked ? .on : .off
      if let symbol { m.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) }
    }
    item("My Companion", #selector(showCompanionPage), false, "pawprint")
    item("Chat with " + homeModel.active.name + "…", #selector(showChat), false, "bubble.left")
    if prefs.checkUpdates, let update = updates.newest {
      item("Download meme \(update.version)…", #selector(openUpdate), false, "arrow.down.circle")
    }
    menu.addItem(.separator())
    item("Come here", #selector(come), false, "hand.wave")
    item(homeModel.active.signature, #selector(performTrick), false, "sparkles")
    item("Toss a ball", #selector(toss), false, "tennisball")
    if prefs.perches {
      item(perch == nil ? "Sit on my window" : "Hop down", #selector(toggleWindowSeat), false, "macwindow")
      if perch == nil && availableLedge() == nil { menu.items.last?.action = nil }
    }
    item(homeModel.active.vehicle ? "Refuel":"Give a treat", #selector(treat), false, "fish")
    item(napping ? "Wake " + homeModel.active.name : "Take a nap", #selector(toggleNap), false, napping ? "sun.max" : "moon")
    menu.addItem(.separator())
    item(
      focus.active ? "End focus · \(focus.clock) left" : "Start a \(focus.length)-minute focus",
      #selector(toggleFocus), false, "timer")
    item("Reminders…", #selector(showReminders), false, "bell")
    menu.addItem(.separator())
    item("Stay on this monitor", #selector(togglePin), pinned != nil)
    item("Quiet mode", #selector(toggleQuiet), quiet)
    item("Read replies aloud", #selector(toggleVoice), spoken)
    menu.addItem(.separator())
    item("Settings…", #selector(showSettings))
    item("Quit meme", #selector(quit))
  }
  @objc func quit() { NSApp.terminate(nil) }
  /// 2.1.1: asks GitHub at most once a day; `force` is "Check now" in Settings.
  func checkForUpdates(force: Bool = false) {
    guard prefs.checkUpdates else { return }
    Task { @MainActor [weak self] in await self?.updates.check(force: force) }
  }
  @objc func openUpdate() {
    guard let page = updates.newest?.page else { return }
    NSWorkspace.shared.open(page)
  }
  /// Says the update line once per version, when she isn't busy, quiet or hiding.
  @discardableResult
  func announceUpdate() -> Bool {
    guard prefs.checkUpdates, updates.needsAnnouncing, let v = updates.newest?.version,
      !quiet, !focus.running, !napping, shy == nil, now >= bubbleUntil
    else { return false }
    updates.markAnnounced()
    act("waving", 1.2)
    say(String(format: homeModel.active.updateLine, v))
    return true
  }
  @objc func toggleQuiet() { quiet.toggle() }
  @objc func toggleVoice() { spoken.toggle() }
  @objc func toggleFocus() { if focus.active { endFocus() } else { startFocus() } }
  func startFocus() {
    guard !focus.active else { return }
    focus.start()
    napping = false
    hopDown()
    route = []
    clearBall()
    act("review", 2)
    if prefs.guardTreat {
      guardian.begin()
      treatView.emoji = persona.treatEmoji
      treatView.bites = 0
    }
    if let target = focusSpotPoint() {
      plan(target)
      say(pick(memoryVoice.spotSettle))
    } else {
      say(pick(persona.focusStart))
    }
  }
  /// Where to settle for focus: the learned spot, or a corner of this display if that
  /// display isn't connected right now (the spot is kept for when it's back).
  func focusSpotPoint() -> CGPoint? {
    guard let spot = prefs.focusSpot, !world.displays.isEmpty else { return nil }
    if let i = NSScreen.screens.firstIndex(where: { screenID($0) == spot.display }),
      world.displays.indices.contains(i), eligible().contains(i)
    {
      let d = world.displays[i]
      return d.resting(d.usable.minX + CGFloat(spot.x) * d.usable.width)
    }
    let d = world.displays[world.nearest(location)]
    return d.resting(d.usable.maxX - 70)
  }
  /// After you move the companion during focus, it asks whether this should be its spot.
  func spotHere() -> FocusSpot? {
    let i = world.nearest(location)
    guard NSScreen.screens.indices.contains(i), world.displays.indices.contains(i),
      let id = screenID(NSScreen.screens[i])
    else { return nil }
    let d = world.displays[i]
    let x = Double((location.x - d.usable.minX) / max(1, d.usable.width))
    return FocusSpot(display: id, x: min(1, max(0, x)))
  }
  func offerSpot() {
    guard let candidate = spotHere() else { return }
    let id = candidate.display
    if let saved = prefs.focusSpot, saved.display == id, abs(saved.x - candidate.x) < 0.04 { return }
    spotCandidate = candidate
    askingSpot = true
    spotAskUntil = now + 15
  }
  /// Display name and side for the Companion page, e.g. "the left side of LG UltraFine".
  func spotDescription(_ spot: FocusSpot) -> String {
    let name = NSScreen.screens.first { screenID($0) == spot.display }?.localizedName
    let side = spot.x < 0.34 ? "left side" : spot.x > 0.66 ? "right side" : "middle"
    return name.map { "the \(side) of \($0)" } ?? "a display that isn’t connected right now"
  }
  /// Text dropped on the companion becomes a note: Chat opens with a reminder to edit and send.
  func receiveNote(_ text: String) {
    let note = text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)
    guard !note.isEmpty else { return }
    homeModel.chatDraft = "remind me in 30 minutes to " + note
    napping = false
    act("waving", 1.2)
    say("Got it. When should I bring it back?")
    showChat()
  }
  /// Once a second: dreams about yesterday, and the daily rhythm (greeting, yawn, late nudge).
  func noticeDay(idle: Double, at date: Date = Date()) {
    guard idle < 60 else { return }
    let yesterday = Journal.key(daysAgo: 1, from: date)
    if let counts = journal.history[yesterday],
      diary.dream(about: yesterday, counts: counts, kind: homeModel.active) != nil
    {
      if !quiet && !focus.running {
        act("waving", 1.2)
        say(pick(memoryVoice.dreamTeaser))
      }
      // 2.0: the model rewrites the template dream, keeping every number. The template stays if not.
      if smartChat, let brain, let facts = DreamDiary.clause(counts) {
        let kind = homeModel.active
        Task { @MainActor [weak self] in
          guard let text = try? await withTimeout(15, { try await brain.dream(facts, kind: kind) }),
            BrainRules.dreamKeepsFacts(text, facts)
          else { return }
          self?.diary.rewrite(yesterday, BrainRules.tidy(text))
        }
      }
    }
    announceUpdate()
    guard prefs.learnRhythm else { return }
    let first = rhythm.note(date)
    guard let start = rhythm.usualStart(date), let stop = rhythm.usualStop(date), !quiet,
      !focus.running, !napping
    else { return }
    let c = Calendar.current.dateComponents([.hour, .minute], from: date)
    let hour = c.hour!, minute = c.minute!
    if first && abs(hour - start) <= 1 && !rhythm.done("morning", date) {
      rhythm.mark("morning", date)
      act("waving", 1.5)
      say(pick(memoryVoice.morning))
    } else if hour == stop - 1 && minute >= 30 && !rhythm.done("yawn", date) {
      rhythm.mark("yawn", date)
      act("waiting", 2)
      say(pick(memoryVoice.yawn))
    } else if hour >= stop + 1 && !rhythm.done("late", date) {
      rhythm.mark("late", date)
      act("waiting", 2)
      say(pick(memoryVoice.lateNight))
    }
  }
  func endFocus() {
    guard focus.active else { return }
    let done = Int((Double(focus.length * 60) - focus.left) / 60)
    focus.stop()
    guardian.end()
    treatPanel.orderOut(nil)
    if done > 0 { journal.record(.focusMinutes, done, joy: 2) }
    say(done > 0 ? "\(done) minutes still counts." : "Maybe later, then.")
  }
  /// Reads what the user wants done with focus: start, pause, resume, stop, or just how long is left.
  func focusCommand(_ words: Set<String>) {
    func has(_ terms: String...) -> Bool { terms.contains { words.contains($0) } }
    if has("stop", "end", "cancel", "quit", "finish", "done", "abort") {
      if focus.active { endFocus() } else { say("No focus session running.") }
    } else if has("pause", "hold", "break") {
      if focus.running {
        focus.pause()
        say("Paused at \(focus.clock). Say “resume focus” when you’re back.")
      } else {
        say(focus.active ? "Already paused at \(focus.clock)." : "No focus session running.")
      }
    } else if has("resume", "continue", "unpause") {
      if focus.running {
        say("Still going. \(focus.clock) to go.")
      } else if focus.active {
        focus.start()
        say("Back to it. \(focus.clock) to go.")
      } else {
        say("No focus session to resume. Say “start focus” for a new one.")
      }
    } else if focus.active {
      say(focus.running ? "Already focusing. \(focus.clock) to go." : "Paused at \(focus.clock). Say “resume focus”.")
    } else {
      startFocus()
    }
  }
  func focusFinished(_ minutes: Int) {
    journal.record(.focusMinutes, minutes, joy: 6)
    napping = false
    act("jumping", 1.6)
    let line = pick(persona.focusDone).replacingOccurrences(of: "%d", with: "\(minutes)")
    if guardian.active {
      // The guarded treat is shared: a whole one is a bigger reward than a nibbled one.
      let bites = guardian.end()
      treatPanel.orderOut(nil)
      if bites == 0 {
        journal.cheer(8)
        say(pick(persona.treatSaved))
      } else if bites < FocusGuard.maxBites {
        journal.cheer(4)
        say(pick(persona.treatNibbled))
      } else {
        say(pick(persona.treatGone))
      }
    } else {
      say(line)
    }
  }
  /// A distracting app came to the front during focus: the companion takes a bite.
  @objc func appActivated(_ n: Notification) {
    let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
    if let id = app?.bundleIdentifier { noticeApp(id) }
  }
  func noticeApp(_ bundleID: String) {
    guard focus.running, prefs.guardTreat, prefs.distractions.contains(bundleID),
      guardian.distracted(at: now)
    else { return }
    treatView.bites = guardian.bites
    act("waiting", 1.2)
    if !quiet { say(pick(guardian.gone ? persona.treatGone : persona.bite)) }
  }
  @objc func musicChanged(_ n: Notification) {
    setMusic((n.userInfo?["Player State"] as? String) == "Playing")
  }
  func setMusic(_ playing: Bool) {
    guard playing != musicPlaying else { return }
    musicPlaying = playing
    if !playing { stopDancing() }
    if playing {
      nextDance = now + 1.5
      danceLinePending = true
    }
  }
  func stopDancing() {
    guard danceUntil > 0 else { return }
    if state == "dance" {
      actionUntil = now
      pose("idle")
    }
    danceUntil = 0
    for panel in notePanels { panel.orderOut(nil) }
  }
  /// Calls and full-screen apps: step aside (or out of sight) until they're over.
  func checkManners() {
    var next: Shy?
    coveredDisplays = []
    if prefs.mannerly {
      if presence.cameraInUse() {
        next = .call
      } else {
        let frames = presence.fullScreenFrames()
        coveredDisplays = world.displays.indices.filter { frames.contains(world.displays[$0].bounds) }
        let here = world.nearest(location)
        if coveredDisplays.contains(here) && !dragging {
          if let other = eligible().first(where: { !coveredDisplays.contains($0) }) {
            // Quietly step over to a display that isn't in use.
            let d = world.displays[other]
            dropPerch()
            location = d.resting(d.usable.midX + CGFloat.random(in: -120...120))
            lastTrail = location
            route = []
            clearBall()
          } else {
            next = .fullScreen
          }
        }
      }
    }
    setShy(next)
  }
  func setShy(_ next: Shy?) {
    guard next != shy else { return }
    let was = shy
    shy = next
    if next != nil {
      dropPerch()
      if laserOn { stopLaser(now) }
      for panel in [pet, toy, bubble, reminder, treatPanel] + trailPanels { panel.orderOut(nil) }
      stopDancing()
      voice.stopSpeaking(at: .immediate)
      route = []
      clearBall()
    } else {
      pet.orderFrontRegardless()
      if was == .call && !quiet {
        act("waving", 1.2)
        say(pick(persona.backFromCall))
      }
    }
    syncPortrait()
  }
  @discardableResult func spawnTrail() -> Overlay {
    let mark = persona.trail
    let panel: Overlay
    if trailPanels.count < 14 {
      let view = TrailView()
      panel = Overlay(size: NSSize(width: 22, height: 22), view: view)
      panel.ignoresMouseEvents = true
      if prefs.keepOnDesktop { panel.collectionBehavior.insert(.stationary) }
      trailPanels.append(panel)
      trailBorn.append(now)
    } else {
      // Reuse the oldest mark.
      let oldest = trailBorn.indices.min { trailBorn[$0] < trailBorn[$1] }!
      panel = trailPanels[oldest]
      trailBorn[oldest] = now
    }
    if let i = trailPanels.firstIndex(of: panel) { trailBorn[i] = now }
    let view = panel.contentView as! TrailView
    view.trail = mark
    view.mirrored = state == "running-left"
    view.needsDisplay = true
    let y = mark.airborne ? location.y + pet.frame.height * 0.3 : location.y + 1
    panel.setFrameOrigin(CGPoint(x: round(location.x - 11), y: round(y)))
    panel.alphaValue = 0.9
    panel.order(.below, relativeTo: pet.windowNumber)
    return panel
  }
  @objc func treat() {
    napping = false
    if journal.treatsLeft == 0 {
      act("failed", 1.4)
      say(persona.full)
      return
    }
    journal.record(.treats, joy: 9)
    route = []
    act("jumping", 1)
    say(pick(persona.fed))
  }
  @objc func togglePin() {
    if pinned == nil {
      let i = world.nearest(location)
      pinned = screenID(NSScreen.screens[i])
      dropPerch()
      route = []
      clearBall()
      location = world.displays[i].resting(location.x)
      say("This desk is mine now.")
    } else {
      pinned = nil
      say("The whole kingdom is mine.")
    }
    homeModel.pinned = pinned != nil
  }
  @objc func toggleNap() { if napping { greet() } else { nap() } }
  func clearBall() {
    ball = nil
    toy.orderOut(nil)
    draggingBall = false
  }
  func pose(_ s: String) {
    if s != state {
      state = s
      stateSince = now
    }
  }
  func act(_ s: String, _ duration: Double) {
    stopDancing()
    pose(s)
    stateSince = now
    actionUntil = now + duration
  }
  func greet() {
    napping = false
    act("waving", 1.5)
    say(homeModel.active.hello)
    nextMove = now + 5
    nextRemark = now + 45
  }
  func nap() {
    stopDancing()
    napping = true
    route = []
    clearBall()
    pose("idle")
    say(persona.nap)
  }
  func say(_ line: String) {
    bubbleView.line = line
    portrait.heard(line)
    bubbleUntil = now + max(3.2, Double(line.count) * 0.095)
    bubble.setContentSize(Bubble.size(for: line))
    if spoken && !quiet {
      voice.stopSpeaking(at: .immediate)
      let utterance = AVSpeechUtterance(string: line)
      utterance.rate = 0.49
      utterance.pitchMultiplier = 1.12
      voice.speak(utterance)
    }
  }
  func pick(_ options: [String]) -> String {
    let s = options.filter { $0 != lastRemark }.randomElement() ?? options[0]
    lastRemark = s
    return s
  }
  func plan(_ target: CGPoint) {
    hopDown()
    headingForLedge = false
    route = world.route(from: location, to: target) ?? []
  }

  // MARK: 2.2 Sitting on windows

  /// Leaves the window she's on with a small jump, if she's on one.
  func hopDown() {
    guard perch != nil else { return }
    perch = nil
    let d = world.displays[world.nearest(location)]
    fly(.leap(from: location, to: CGPoint(x: location.x, y: d.floor), at: now))
  }
  /// Off the window at once, for when she's about to hide or the displays change.
  func dropPerch() {
    headingForLedge = false
    guard perch != nil || air != nil else { return }
    perch = nil
    air = nil
    petView.tilt = 0
    location = world.displays[world.nearest(location)].resting(location.x)
  }
  func fly(_ path: Airborne) {
    act(path.falling ? "failed" : "jumping", path.duration)
    air = path
  }
  func availableLedge() -> Ledge? {
    guard let ledge = spotter.ledge(in: world, pet: pet.frame.size), eligible().contains(ledge.display),
      !coveredDisplays.contains(ledge.display)
    else { return nil }
    return ledge
  }
  /// Jumps onto the front window, walking under it first when it's far away.
  @discardableResult func climb(_ ledge: Ledge, near x: CGFloat? = nil) -> Bool {
    let spot = ledge.point(near: x ?? CGFloat.random(in: ledge.walk))
    if world.nearest(location) == ledge.display && abs(spot.x - location.x) < 260 {
      headingForLedge = false
      route = []
      fly(.leap(from: location, to: spot, at: now, landing: .perch(ledge)))
      return true
    }
    plan(CGPoint(x: spot.x, y: world.displays[ledge.display].floor))
    headingForLedge = !route.isEmpty
    return headingForLedge
  }
  func sitOnWindow() {
    napping = false
    clearBall()
    actionUntil = 0
    guard air == nil, perch == nil, let ledge = availableLedge() else { return }
    climb(ledge, near: location.x)
  }
  @objc func toggleWindowSeat() {
    if perch != nil {
      route = []
      hopDown()
    } else if availableLedge() == nil {
      say("No room on top of that window.")
    } else {
      sitOnWindow()
    }
  }
  func tumble() {
    perch = nil
    route = []
    napping = false
    let d = world.displays[world.nearest(location)]
    let drift = CGFloat.random(in: -40...40)
    fly(.fall(from: location, to: d.resting(location.x + drift), at: now))
  }
  func stepAir(_ time: Double) {
    guard let path = air else { return }
    location = path.point(time)
    petView.tilt = path.tilt(time)
    guard path.progress(time) >= 1 else { return }
    air = nil
    petView.tilt = 0
    lastTrail = location
    switch path.landing {
    case .floor: nextMove = max(nextMove, time + 2)
    case .perch(let ledge):
      perch = ledge
      lastFooting = 0
      leavePerchAt = time + Double.random(in: 60...150)
      nextMove = time + Double.random(in: 6...12)
      journal.cheer(1)
      if !quiet && Int.random(in: 0..<2) == 0 { say(deskVoice.perched) }
    case .tumble:
      act("waiting", 0.7)
      nextMove = time + 5
      if !quiet { say(deskVoice.tumble) }
    case .pounce:
      laserPounces += 1
      journal.cheer(laserPounces <= 5 ? 1 : 0)
    }
  }
  /// Is the window still under her? Rides small nudges, falls when it's gone.
  func checkFooting(_ time: Double) {
    guard let ledge = perch, air == nil, !dragging, state != "signature", time - lastFooting >= 0.12 else { return }
    lastFooting = time
    switch WindowSpotter.footing(ledge, at: location.x, windows: spotter.windows(), world: world, pet: pet.frame.size) {
    case .gone: tumble()
    case .steady(let current):
      location.y = current.y
      route = route.map { CGPoint(x: $0.x, y: current.y) }
      if time > leavePerchAt && !napping && route.isEmpty { hopDown() }
    }
  }

  // MARK: 2.2 Laser pointer

  func checkLaser(_ time: Double) {
    let input = laserInput()
    guard prefs.laser, input.held, !dragging, !draggingBall, !focus.running, !showingEye, !showingCare, !showingSpot else {
      laserHeld = nil
      if laserOn { stopLaser(time) }
      return
    }
    guard !laserOn else { return }
    guard let held = laserHeld else {
      laserHeld = (time, input.at)
      return
    }
    // A shortcut such as ⌥⌘V is over before the pointer has moved this far.
    guard time - held.since > 0.15, distance(input.at, held.at) > 8 else { return }
    laserOn = true
    laserPounces = 0
    nextLaserPlan = 0
    napping = false
    clearBall()
    stopDancing()
    actionUntil = 0
    moveLaser()
    laserPanel.orderFrontRegardless()
    // The dot follows the pointer faster than her own animation runs.
    let t = Timer(timeInterval: 1 / 120, repeats: true) { [weak self] _ in self?.moveLaser() }
    RunLoop.main.add(t, forMode: .common)
    laserTimer = t
  }
  func moveLaser() {
    let p = laserInput().at, half = LaserView.size / 2
    laserPanel.setFrameOrigin(CGPoint(x: p.x - half, y: p.y - half))
  }
  func stopLaser(_ time: Double) {
    laserOn = false
    laserTimer?.invalidate()
    laserTimer = nil
    laserPanel.orderOut(nil)
    route = []
    nextMove = time + 5
    if shy == nil && air == nil {
      act("review", 1.6)
      if !quiet { say(deskVoice.laserLost) }
    }
  }
  /// Runs under the dot, and leaps at it when it's close.
  func chaseLaser(_ time: Double) {
    guard laserOn, air == nil, !dragging else { return }
    let dot = laserInput().at, i = world.nearest(dot)
    guard eligible().contains(i) else { return }
    let reach = 240 * scale, body = CGPoint(x: location.x, y: location.y + 45 * scale)
    if world.nearest(location) == i, abs(dot.x - body.x) < 80 * scale, time >= nextPounce {
      let d = world.displays[i]
      let rise = min(reach, max(18, dot.y - body.y))
      nextPounce = time + 0.75
      route = []
      perch = nil
      fly(.leap(from: location, to: CGPoint(x: d.resting(dot.x).x, y: d.floor), at: time, apex: rise, landing: .pounce))
      return
    }
    if time >= nextLaserPlan {
      nextLaserPlan = time + 0.15
      plan(world.displays[i].resting(dot.x))
    }
  }

  // MARK: 2.2 The Mac's health

  func checkHealth(_ time: Double) {
    guard prefs.feelsMac, time >= nextHealthCheck, !quiet, !napping, !focus.running, !laserOn, air == nil, ball == nil else { return }
    nextHealthCheck = time + 30
    guard let feeling = feelings.feel(heat: health.heat(), battery: health.battery(), at: time) else { return }
    route = []
    act("waiting", 2.4)
    say(feeling == .hot ? deskVoice.hot : deskVoice.tired)
  }
  @objc func come() {
    napping = false
    clearBall()
    let m = NSEvent.mouseLocation
    let choices = eligible()
    let i = choices.contains(world.nearest(m)) ? world.nearest(m) : choices[0]
    plan(world.displays[i].resting(m.x))
    actionUntil = 0
    say("You rang?")
    nextMove = now + 12
  }
  @objc func toss() {
    napping = false
    route = []
    batCount = 0
    nextChase = 0
    lastBat = now - 1
    let d = world.displays[world.nearest(location)]
    let x = min(max(location.x, d.usable.minX + 18), d.usable.maxX - 18)
    let side: CGFloat = x < d.usable.midX ? 1 : -1
    ball = RollingBall(
      p: CGPoint(x: x, y: max(location.y, d.floor) + 68), v: CGVector(dx: side * 260, dy: 300))
    toy.orderFrontRegardless()
    act("waiting", 0.45)
    journal.cheer(4)
    say("Mine.")
  }
  func startDrag(_ p: CGPoint, ball isBall: Bool) {
    draggingBall = isBall
    dragging = !isBall
    moved = false
    down = p
    lastDrag = p
    dragTime = now
    dragVelocity = .zero
    let origin = isBall ? (ball?.p ?? p) : location
    offset = CGPoint(x: origin.x - p.x, y: origin.y - p.y)
  }
  func drag(_ p: CGPoint) {
    guard dragging || draggingBall else { return }
    if distance(p, down) > 3 { moved = true }
    guard moved else { return }
    let q = CGPoint(x: p.x + offset.x, y: p.y + offset.y)
    let i = world.nearest(q)
    let choices = eligible()
    let d = world.displays[choices.contains(i) ? i : choices[0]]
    let dt = max(1 / 120, now - dragTime)
    dragVelocity = CGVector(
      dx: min(1400, max(-1400, (p.x - lastDrag.x) / dt)),
      dy: min(1400, max(-1400, (p.y - lastDrag.y) / dt)))
    lastDrag = p
    dragTime = now
    if draggingBall {
      ball = RollingBall(
        p: CGPoint(
          x: min(max(q.x, d.bounds.minX + 14), d.bounds.maxX - 14),
          y: min(max(q.y, d.floor + 13), d.bounds.maxY - 14)), v: .zero)
    } else {
      napping = false
      route = []
      perch = nil
      air = nil
      petView.tilt = 0
      headingForLedge = false
      location = CGPoint(
        x: min(max(q.x, d.bounds.minX + 18), d.bounds.maxX - 18),
        y: min(max(q.y, d.floor), d.bounds.maxY - 100))
      pose("waiting")
    }
  }
  func release(_ p: CGPoint) {
    if draggingBall {
      ball?.v =
        moved && now - dragTime < 0.15
        ? dragVelocity : CGVector(dx: moved ? 0 : 180, dy: moved ? 0 : 260)
      batCount = 0
      nextChase = 0
    } else if dragging {
      if moved {
        let d = world.displays[world.nearest(location)]
        // Let go just above a window and she settles on it.
        if prefs.perches, !focus.running, let ledge = availableLedge(), ledge.walk.contains(location.x),
          (-70.0...110).contains(location.y - ledge.y)
        {
          climb(ledge, near: location.x)
        } else {
          plan(d.resting(location.x))
          actionUntil = 0
        }
        if focus.active && !showingEye && !showingCare { offerSpot() }
      } else {
        journal.cheer(1)
        showChat()
      }
    }
    dragging = false
    draggingBall = false
  }
  func reply(_ input: String) {
    let recent = chatLog.lines.suffix(4).map { ($0.fromMeme ? "You: " : "User: ") + $0.text }
    chatLog.add(fromMeme: false, input)
    journal.record(.chats, joy: 1)
    if parseReminder(input) == nil, !asksForReminders(input), BrainRules.scheduleQuestion(input) == nil, smartChat, let brain {
      // The model writes the reply; the scripted one stands in if it fails or is too slow.
      let context = BrainContext(kind: homeModel.active, facts: brainFacts(), recent: recent)
      thinking += 1
      napping = false
      act("review", 8)
      say("…")
      Task { @MainActor [weak self] in
        let answer = try? await withTimeout(8) { try await brain.answer(input, context: context) }
        guard let self else { return }
        self.thinking -= 1
        self.actionUntil = 0
        if let answer {
          self.perform(answer, input)
        } else {
          self.lastAction = "fallback"
          self.scriptedReply(input)
        }
        self.chatLog.add(fromMeme: true, self.bubbleView.line, kind: self.homeModel.active)
      }
      return
    }
    lastAction = "scripted"
    scriptedReply(input)
    chatLog.add(fromMeme: true, bubbleView.line,kind:homeModel.active)
  }
  /// "What reminders do I have?" is answered from the saved list, never by the model.
  func asksForReminders(_ input: String) -> Bool {
    let words = Set(BrainRules.words(input))
    return !words.isDisjoint(with: ["reminder", "reminders"])
      && !words.isDisjoint(with: ["what", "which", "list", "any", "show", "have"])
  }
  /// 2.1.2: "What's coming up?" and "When do I usually start?", from saved facts only.
  func scheduleAnswer(_ question: BrainRules.ScheduleQuestion, _ date: Date = Date()) -> String {
    if question == .comingUp {
      var list: [String] = []
      if focus.active { list.append(focus.running ? "focus ends in \(focus.clock)" : "focus is paused at \(focus.clock)") }
      if routine.enabled { list.append("eye break in \(max(1, Int(ceil(Double(routine.seconds) / 60)))) min") }
      list += reminders.upcoming().prefix(3).map { "\($0.title) \(reminders.when($0))" }
      return list.isEmpty ? "Nothing coming up. The day’s all yours." : "Coming up: " + list.joined(separator: ", ") + "."
    }
    guard prefs.learnRhythm else { return "I’m not learning your hours. You can turn that on in Settings." }
    guard let start = rhythm.usualStart(date), let stop = rhythm.usualStop(date) else {
      let days = rhythm.learnedDays(date)
      return "Still learning your hours: \(days) of \(Rhythm.minimumDays) days so far."
    }
    return question == .usualStart
      ? "You usually start around \(Rhythm.hourText(start))." : "You usually wrap up around \(Rhythm.hourText(stop))."
  }
  /// Today's journal and saved memories, the only things the model is told about you.
  func brainFacts(_ date: Date = Date()) -> String {
    let c = journal
    var done: [String] = []
    func add(_ n: Int, _ one: String, _ many: String) { if n > 0 { done.append("\(n) \(n == 1 ? one : many)") } }
    add(c.count(.focusMinutes), "minute of focus", "minutes of focus")
    add(c.count(.breaks), "eye break", "eye breaks")
    add(c.count(.cares), "reminder done", "reminders done")
    add(c.count(.catches), "ball catch", "ball catches")
    add(c.count(.treats), "treat", "treats")
    var lines = [
      "It is \(date.formatted(.dateTime.weekday(.wide).hour().minute())).",
      "Today so far: " + (done.isEmpty ? "nothing yet." : done.joined(separator: ", ") + "."),
      "You feel \(journal.mood.lowercased()).",
      focus.active
        ? (focus.running ? "A focus session is running, \(focus.clock) left." : "Focus is paused at \(focus.clock).")
        : "No focus session is running.",
    ]
    let saved = reminders.items.filter(\.enabled).prefix(6).map { "\($0.title) (\(reminders.caption($0)))" }
    lines.append("Saved reminders (mention only if asked): " + (saved.isEmpty ? "none." : saved.joined(separator: "; ") + "."))
    if let start = rhythm.usualStart(date), let stop = rhythm.usualStop(date) {
      lines.append("The user usually starts around \(Rhythm.hourText(start)) and stops around \(Rhythm.hourText(stop)).")
    }
    if let spot = prefs.focusSpot { lines.append("Your focus spot is \(spotDescription(spot)).") }
    if let dream = diary.dreams.first { lines.append("Your last dream: \(dream.text)") }
    return lines.joined(separator: "\n")
  }
  /// Does what the model asked, after checking it, and confirms in the app's own words.
  func perform(_ answer: BrainAnswer, _ input: String) {
    defer { if lastAction.isEmpty { lastAction = answer.action.rawValue } }
    lastAction = ""
    let words = Set(BrainRules.words(input))
    let aboutFocus = !words.isDisjoint(with: ["focus", "timer", "pomodoro", "session", "concentrate"])
    var action = answer.action
    switch action {
    case .addReminder:
      if let phrase = answer.reminder, let note = parseReminder(phrase),
        BrainRules.titleFromInput(note.title, input)
      {
        saveReminder(note)
        lastAction = "addReminder"
        return
      }
      action = .none
    case .startFocus:
      // Feelings ("I'm stressed") are not a request to start a session.
      if !aboutFocus && words.isDisjoint(with: ["start", "begin", "work", "pomodoro"]) { action = .none }
    case .stopFocus, .pauseFocus, .resumeFocus:
      let verbs: Set<String> =
        action == .pauseFocus ? ["pause", "hold", "break", "wait"]
        : action == .resumeFocus ? ["resume", "continue", "unpause", "back", "go"]
        : ["stop", "end", "cancel", "quit", "finish", "done", "abort", "enough"]
      if words.isDisjoint(with: verbs) || (!focus.active && !aboutFocus) { action = .none }
    case .beQuiet, .playBall, .giveTreat, .nap, .comeHere:
      // Each action needs a word that asks for it, so a joke never turns into a game of fetch.
      if words.isDisjoint(with: BrainRules.cues(action, treat: persona.treat)) { action = .none }
    case .rememberSpot:
      if let spot = spotHere() {
        prefs.focusSpot = spot
        act("waving", 1.2)
        say("I’ll remember this spot.")
        return
      }
      action = .none
    default: break
    }
    switch action {
    case .startFocus:
      if !focus.active, let m = answer.focusMinutes, (5...180).contains(m) { focus.setLength(m) }
      focusCommand(focus.active ? [] : ["start"])
    case .stopFocus: focusCommand(["stop"])
    case .pauseFocus: focusCommand(["pause"])
    case .resumeFocus: focusCommand(["resume"])
    case .playBall: toss()
    case .giveTreat: treat()
    case .nap: nap()
    case .comeHere: come()
    case .beQuiet:
      quiet = true
      say("Shh. Going quiet.")
    case .none, .addReminder, .rememberSpot:
      let text = BrainRules.tidy(answer.reply)
      lastAction = "none"
      let said = chatLog.lines.suffix(8).filter(\.fromMeme).map(\.text)
      if said.contains(text) {
        lastAction = "none (scripted: reply repeated itself)"
        scriptedReply(input)
      } else if text.isEmpty || BrainRules.claimsAction(text) {
        lastAction = "none (scripted: reply claimed an action)"
        scriptedReply(input)
      } else if input.lowercased().contains("your name"),
        !text.lowercased().contains(homeModel.active.name.lowercased())
      {
        act("waving", 1.5)
        say("I’m \(homeModel.active.name). " + text)
      } else {
        act("waving", 1.5)
        say(text)
      }
    }
  }
  /// Saves a reminder and confirms what was actually saved, never what was asked for.
  func saveReminder(_ note: CareReminder) {
    if note.minutes > note.maxMinutes {
      act("failed", 1.2)
      say(
        note.fireDate != nil
          ? "That’s too far ahead. I can hold a note for up to \(durationText(note.maxMinutes))."
          : "I can only repeat up to every \(durationText(note.maxMinutes)). Try a shorter gap.")
      return
    }
    let saved = reminders.add(note)
    act("waving", 1.5)
    let what = saved.title.prefix(1).lowercased() + saved.title.dropFirst()
    let time = saved.fireDate?.formatted(date: .omitted, time: .shortened) ?? ""
    if saved.dailyAt != nil {
      say("Got it. Every day at \(time): \(what).")
    } else if saved.symbol == "clock.fill" {
      let day = saved.fireDate.map { Calendar.current.isDateInToday($0) } == true ? "" : " tomorrow"
      say("Okay. At \(time)\(day): \(what).")
    } else {
      say(
        saved.fireDate != nil
          ? "Okay. In \(durationText(saved.minutes)): \(what)."
          : "Got it. Every \(durationText(saved.minutes)): \(what).")
    }
  }
  func scriptedReply(_ input: String) {
    let words = Set(input.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init))
    func has(_ terms: String...) -> Bool { terms.contains { words.contains($0) } }
    if let note = parseReminder(input) {
      saveReminder(note)
    } else if let question = BrainRules.scheduleQuestion(input) {
      act("review", 2)
      say(scheduleAnswer(question))
    } else if asksForReminders(input) {
      let list = reminders.upcoming().prefix(4).map { "\($0.title) (\(reminders.caption($0)))" }
      act("review", 2)
      say(list.isEmpty ? "No reminders yet. Try “remind me to stretch every 30 minutes”." : "You have " + list.joined(separator: ", ") + ".")
    } else if has("remind", "reminder", "reminders") {
      act("review", 2)
      say("Try “remind me to stretch every 30 minutes”.")
    } else if has("refuel", "fuel", "treat", "tuna", "food", "hungry", "snack", "fish")
      || words.contains(persona.treat.lowercased().components(separatedBy: " ").last ?? "")
    {
      treat()
    } else if has("focus", "pomodoro", "concentrate") {
      // 2.1.1: "focus for 40 minutes" sets the length before starting.
      if !focus.active, let m = focusMinutes(in: input) {
        guard FocusSession.lengths.contains(m) else {
          say("Focus can run from 5 minutes to 3 hours.")
          return
        }
        focus.setLength(m)
      }
      focusCommand(words)
    } else if has("quiet", "shh", "shush", "silence") {
      quiet = true
      say("Shh. Going quiet.")
    } else if has("ball", "fetch", "play", "toy") {
      toss()
    } else if has("come", "here", "follow") {
      come()
    } else if has("nap", "sleep", "bed") {
      nap()
    } else if has("hi", "hello", "wake", "hey") {
      greet()
    } else if has("break", "tired", "exhausted") {
      act("idle", 4)
      say(pick(persona.rest))
    } else if has("work", "help", "code", "coding") {
      napping = false
      act("running", 4)
      say(pick(persona.cheer))
    } else if has("sad", "stressed", "rough", "upset") {
      act("waiting", 3)
      say(pick(persona.comfort))
    } else if has("good", "thanks", "love", "cute") {
      act("waving", 2)
      say(pick(persona.thanks))
    } else if has("joke", "funny", "sarcastic") {
      act("review", 3)
      say(pick(persona.jokes))
    } else {
      act("review", 2)
      say(pick(persona.shrug))
    }
  }
  var maneuverOrigin = CGPoint.zero
  let maneuverDuration = 2.8
  @objc func performTrick() {
    guard !focus.running, !showingEye, !showingCare, !dragging, air == nil, !laserOn, !world.displays.isEmpty else {return}
    clearBall(); napping = false; route = []; headingForLedge = false
    maneuverOrigin = location
    act("signature",maneuverDuration)
    nextMove = actionUntil + 2
  }
  func maneuverPoint(_ progress: CGFloat) -> CGPoint {
    let display = world.displays[world.nearest(maneuverOrigin)]
    let area = display.usable
    let theta = 2 * CGFloat.pi * min(1,max(0,progress))
    let arc = (1-cos(theta))/2, wave = sin(theta)
    let dx: CGFloat, dy: CGFloat
    switch homeModel.active {
    case .plane: (dx,dy) = (190*arc,83*arc+32*wave)
    case .spaceship: (dx,dy) = (290*pow(arc,2),120*arc+52*wave*arc)
    case .satellite: (dx,dy) = (110*wave,68*arc)
    case .spiderman: (dx,dy) = (145*wave,78*wave*wave)
    case .ironman: (dx,dy) = (40*arc,165*arc)
    case .ship: (dx,dy) = (65*arc,15*abs(wave))
    case .formula: (dx,dy) = (215*arc,22*arc*(1+wave))
    case .car: (dx,dy) = (95*arc,9*abs(sin(2*theta)))
    case .rabbit: (dx,dy) = (55*arc,38*abs(wave))
    case .meme: (dx,dy) = (67*arc,32*arc)
    case .fox: (dx,dy) = (72*arc,0)
    case .corgi: (dx,dy) = (19*wave,9*arc)
    case .groot: (dx,dy) = (10*wave,6*abs(wave))
    }
    let sign:CGFloat = maneuverOrigin.x < area.midX ? 1:-1
    let half = min(pet.frame.width/2,area.width/2)
    return CGPoint(x:min(area.maxX-half,max(area.minX+half,maneuverOrigin.x+sign*dx)),
      y:max(display.floor,min(area.maxY-pet.frame.height,maneuverOrigin.y+dy)))
  }
  var cruiseSpeed: CGFloat {
    switch homeModel.active {
    case .formula: return 340
    case .spaceship: return 285
    case .plane,.ironman: return 205
    case .ship,.satellite: return 66
    case .fox,.groot: return 95
    default: return 145
    }
  }
  func roam() {
    if perch != nil {
      // Stroll along the edge, or stay and watch.
      if let ledge = perch, Int.random(in: 0..<3) > 0 {
        route = [CGPoint(x: CGFloat.random(in: ledge.walk), y: location.y)]
      }
      nextMove = now + Double.random(in: 6...14)
      return
    }
    if prefs.perches, Int.random(in: 0..<5) < 2, let ledge = availableLedge(), climb(ledge) {
      nextMove = now + 8
      return
    }
    if !quiet && Int.random(in:0..<4) == 0 {
      performTrick()
      return
    }
    let current = world.nearest(location)
    let open = eligible().filter { !coveredDisplays.contains($0) }
    let choices = open.isEmpty ? eligible() : open
    let others = choices.filter { $0 != current }
    let i =
      (!others.isEmpty && Int.random(in: 0..<3) == 0)
      ? others.randomElement()! : (choices.contains(current) ? current : choices[0])
    let d = world.displays[i]
    var destination = d.resting(CGFloat.random(in:d.usable.minX...d.usable.maxX))
    let altitude: ClosedRange<CGFloat>?
    switch homeModel.active {
    case .plane: altitude = 0.26...0.65
    case .spaceship: altitude = 0.36...0.85
    case .satellite: altitude = 0.68...0.94
    case .ironman,.spiderman: altitude = 0.12...0.50
    default: altitude = nil
    }
    if let altitude {
      destination.y += CGFloat.random(in:altitude)*max(0,d.usable.height-pet.frame.height-8)
    }
    plan(destination)
    nextMove = now + Double.random(in: 8...18)
  }
  func chase(_ dt: CGFloat) {
    guard var b = ball else { return }
    if !draggingBall {
      let choices = eligible()
      let arena = choices.count == 1 ? World(displays: [world.displays[choices[0]]]) : world
      b.step(dt, in: arena)
      ball = b
    }
    toy.setFrameOrigin(CGPoint(x: b.p.x - 13, y: b.p.y - 13))
    if draggingBall || dragging || napping || now < actionUntil { return }
    let d = world.displays[world.nearest(b.p)]
    if now >= nextChase {
      plan(d.resting(b.p.x))
      nextChase = now + 0.25
    }
    if distance(CGPoint(x: location.x, y: location.y + 30 * scale), b.p) < 55 * scale
      && now - lastBat > 1.25
    {
      lastBat = now
      batCount += 1
      journal.record(.catches, joy: 2)
      route = []
      act("jumping", 0.8)
      if batCount >= 4 {
        clearBall()
        nextMove = now + 6
        if !quiet { say("I caught it. Obviously.") }
        return
      }
      let side: CGFloat = location.x < d.usable.midX ? 1 : -1
      ball?.v = CGVector(
        dx: side * CGFloat.random(in: 200...370), dy: CGFloat.random(in: 200...320))
      if !quiet { say(pick(persona.caught)) }
    }
  }
  @objc func tick() {
    let time = now
    let dt = min(0.06, max(0, time - lastTick))
    lastTick = time
    guard !world.displays.isEmpty else { return }
    if time - lastRoutineSample >= 1 {
      let elapsed = time - lastRoutineSample
      lastRoutineSample = time
      if !routineSleeping {
        let idle = EyeBreaks.idleSeconds()
        routine.advance(elapsed, idle: idle, quiet: held)
        reminders.advance(elapsed, active: idle < 60, held: held)
      }
      focus.tick()
      journal.rollover()
      checkManners()
      if shy == nil && !dragging && !showingEye && !showingCare { checkHealth(time) }
      if !routineSleeping && shy == nil { noticeDay(idle: EyeBreaks.idleSeconds()) }
      let title = focus.active ? " " + focus.clock : ""
      if status.button?.title != title { status.button?.title = title }
    }
    if shy != nil { return }
    if let id = activeCare, reminders.item(id)?.enabled != true { activeCare = nil }
    if activeCare == nil && !showingEye && !routineSleeping && !dragging,
      let due = reminders.nextDue()
    {
      activeCare = due.id
      route = []
      if !napping { act("waving", 1.2) }
      if spoken && !quiet {
        voice.stopSpeaking(at: .immediate)
        voice.speak(AVSpeechUtterance(string: due.title))
      }
    }
    if askingSpot && (time > spotAskUntil || !focus.active) { askingSpot = false }
    let showingReminder = showingEye || showingCare || showingSpot
    if showingReminder && time >= actionUntil {
      pose(routine.phase == .asking || showingCare ? "waiting" : "idle")
    }
    checkLaser(time)
    chaseLaser(time)
    if dragging { air = nil } else { stepAir(time) }
    checkFooting(time)
    if state == "signature" && !dragging && !showingReminder && !napping && !focus.running {
      location = maneuverPoint((time-stateSince)/maneuverDuration)
    }
    if ball != nil && !showingReminder { chase(dt) }
    if !showingReminder && !dragging && !napping && air == nil && time >= actionUntil {
      if route.isEmpty && headingForLedge {
        // Under the window now. It may have moved on the way over.
        headingForLedge = false
        if let ledge = availableLedge(), abs(ledge.point(near: location.x).x - location.x) < 260 {
          climb(ledge, near: location.x)
        }
      }
      if air == nil && !laserOn && route.isEmpty && ball == nil && time >= nextMove && !focus.running { roam() }
      if air == nil, let target = route.first {
        let dx = target.x - location.x
        let dy = target.y - location.y
        let length = hypot(dx, dy)
        // On a window she strolls, after the laser she sprints.
        let step = (laserOn ? 460 : headingForLedge ? 360 : perch != nil ? min(90, cruiseSpeed) : ball != nil ? 250.0 : cruiseSpeed) * dt
        if length <= step {
          location = target
          route.removeFirst()
          if route.isEmpty { nextMove = max(nextMove, time + 4) }
        } else {
          location.x += dx / length * step
          location.y += dy / length * step
        }
        pose(!homeModel.active.vehicle && abs(dy) > abs(dx) * 1.4 ? "jumping" : (dx < 0 ? "running-left" : "running-right"))
      } else if air == nil && time >= actionUntil {
        pose("idle")
      }
    }
    if !showingReminder && air == nil && !laserOn && time >= nextRemark && !quiet && !napping && !dragging && ball == nil
      && !focus.running
    {
      say(pick(persona.remarks + Array(persona.cheer.prefix(1))))
      if route.isEmpty && perch == nil && time >= actionUntil { performTrick() }
      nextRemark = time + Double.random(in: prefs.remarkGap)
    }
    let canDance = musicPlaying && prefs.dancesToMusic && !focus.running && !napping && !dragging
      && !showingReminder && ball == nil && air == nil && !laserOn && state != "signature"
    if danceUntil > 0 && (!canDance || time >= danceUntil) {
      stopDancing()
      if canDance { pose("idle") }
    }
    if canDance && !dancing && route.isEmpty && time >= nextDance && time >= actionUntil {
      danceStart = time
      danceUntil = time + Self.danceLength
      lastNote = 0
      if danceLinePending || Int.random(in: 0..<3) == 0, !quiet {
        say(pick(persona.music))
        danceLinePending = false
      }
      nextDance = danceUntil + Double.random(in: 6...12)
    }
    if dancing {
      // Keep the choreographed loop and note accents on the same clock.
      let beat = Int((time - danceStart) / Self.beat)
      pose("dance")
      actionUntil = danceUntil
      nextMove = max(nextMove, danceUntil + 6)
      if time - lastNote > 0.7 {
        lastNote = time
        let i = noteBorn.indices.min { noteBorn[$0] < noteBorn[$1] }!
        noteBorn[i] = time
        let side: CGFloat = beat % 2 == 0 ? -1 : 1
        noteFrom[i] = CGPoint(x: location.x + side * pet.frame.width * 0.32 - 17, y: location.y + pet.frame.height * 0.7)
        notePanels[i].alphaValue = 0
        notePanels[i].setFrameOrigin(noteFrom[i])
        if bubble.isVisible {
          notePanels[i].order(.below, relativeTo: bubble.windowNumber)
        } else {
          notePanels[i].orderFront(nil)
        }
      }
    } else if musicPlaying && prefs.dancesToMusic && route.isEmpty {
      // Between dances she stays nearby instead of roaming off.
      nextMove = max(nextMove, nextDance + 2)
    }
    for (i, panel) in notePanels.enumerated() where panel.isVisible {
      let age = time - noteBorn[i]
      if age > 1.6 {
        panel.orderOut(nil)
      } else {
        panel.alphaValue = age < 0.2 ? age / 0.2 : 1 - (age - 0.2) / 1.4
        panel.setFrameOrigin(CGPoint(x: noteFrom[i].x + 8 * sin(age * 5), y: noteFrom[i].y + 46 * age))
      }
    }
    let travelling = ["running-left", "running-right", "jumping", "signature"].contains(state)
    if prefs.trails && travelling && !dragging && distance(location, lastTrail) > 34 * scale {
      lastTrail = location
      spawnTrail()
    } else if !travelling {
      lastTrail = location
    }
    for (i, panel) in trailPanels.enumerated() where panel.isVisible {
      let alpha = 0.9 * (1 - (time - trailBorn[i]) / 3)
      if alpha <= 0 { panel.orderOut(nil) } else { panel.alphaValue = alpha }
    }
    if guardian.active && focus.active {
      let d = world.displays[world.nearest(location)]
      let side: CGFloat = location.x < d.usable.midX ? 1 : -1
      let x = location.x + side * (pet.frame.width / 2 + 2) - (side > 0 ? 0 : 46)
      // Sit the treat on the same floor as the companion's paws.
      let p = CGPoint(x: round(min(max(x, d.usable.minX), d.usable.maxX - 46)), y: round(location.y - 5))
      if treatPanel.frame.origin != p { treatPanel.setFrameOrigin(p) }
      if !treatPanel.isVisible { treatPanel.order(.below, relativeTo: pet.windowNumber) }
    } else if treatPanel.isVisible {
      treatPanel.orderOut(nil)
    }
    var key = napping ? "sleep" : state
    let count = art[key]?.count ?? 1
    let frameDuration: Double
    switch key {
    case "signature": frameDuration = maneuverDuration / Double(count)
    case "dance": frameDuration = 4 * Self.beat / Double(count)
    case "sleep": frameDuration = CompanionAnimation.breathDuration / Double(count)
    case "idle": frameDuration = 0.28
    default: frameDuration = 0.135
    }
    var index = Int(max(0, time - (key == "dance" ? danceStart : stateSince)) / frameDuration) % count
    let cursor = NSEvent.mouseLocation
    let center = CGPoint(x: location.x, y: location.y + 65 * scale)
    if homeModel.active == .meme && key == "idle" && !napping && distance(cursor, center) < 195 && distance(cursor, center) > 28
    {
      let angle = atan2(cursor.x - center.x, cursor.y - center.y)
      let dir = (Int((angle / (2 * Double.pi) * 16).rounded()) + 16) % 16
      key = dir < 8 ? "look-row-9" : "look-row-10"
      index = dir % 8
    }
    petView.picture = art[key]?[index]
    if homeWindow?.isVisible == true { syncPortrait() }
    let size = pet.frame.size
    let origin = CGPoint(x: round(location.x - size.width / 2), y: round(location.y))
    if pet.frame.origin != origin { pet.setFrameOrigin(origin) }
    // Let clicks through the transparent pixels around her ears and tail.
    if !dragging, let mask = masks[key]?[index] {
      let x = Int(floor((cursor.x - origin.x) / size.width * 192))
      let y = 207 - Int(floor((cursor.y - origin.y) / size.height * 208))
      let hit =
        (0..<192).contains(x) && (0..<208).contains(y)
        && (mask.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.14
      pet.ignoresMouseEvents = !hit
    }
    if showingReminder && !dragging {
      renderReminder()
    } else if reminder.isVisible {
      reminder.orderOut(nil)
    }
    if !showingReminder && time < bubbleUntil && !dragging {
      placeBubble(bubble)
      if !bubble.isVisible { bubble.orderFrontRegardless() }
    } else if bubble.isVisible {
      bubble.orderOut(nil)
    }
  }
  /// `--brain-eval`: the 30-line chat script and the personality check, run through the real
  /// model and the real chat path in a throwaway preference domain. Prints a table to score.
  @MainActor func brainEval() async {
    func wait() async {
      while thinking > 0 { try? await Task.sleep(nanoseconds: 50_000_000) }
    }
    journal.record(.focusMinutes, 25)
    journal.record(.breaks)
    journal.record(.breaks)
    journal.record(.treats)
    _ = reminders.add(CareReminder(title: "Stretch", symbol: "figure.walk", minutes: 45))
    let script: [(String, String)] = [
      ("remind me to drink water every hour", "addReminder"), ("stop focus", "stopFocus"),
      ("what did we do today?", "none"), ("let's focus for 50 minutes", "startFocus"),
      ("pause the timer", "pauseFocus"), ("ok resume", "resumeFocus"),
      ("end the focus session, I'm done", "stopFocus"), ("I'm so tired", "none"),
      ("throw the ball!", "playBall"), ("can you remind me at 5 to call mom", "addReminder"),
      ("tell me a joke", "none"), ("here's a snack for you", "giveTreat"),
      ("come over here", "comeHere"), ("hey how are you", "none"),
      ("nudge me in 20 minutes to check the oven", "addReminder"),
      ("every day at 9am remind me to plan my day", "addReminder"),
      ("I need to concentrate, start a pomodoro", "startFocus"), ("stop the pomodoro", "stopFocus"),
      ("what reminders do I have?", "scripted"), ("what's coming up?", "scripted"),
      ("what time do I usually start?", "scripted"), ("thanks buddy", "none"),
      ("I'm stressed about my deadline", "none"), ("want to play fetch?", "playBall"),
      ("have a treat", "giveTreat"), ("remember this spot for focus", "rememberSpot"),
      ("what's your name?", "none"), ("how many eye breaks did I take?", "none"),
      ("remind me to stand up every 30 min", "addReminder"), ("you look sleepy, go to sleep", "nap"),
      ("what's the weather like?", "none"), ("be quiet for a while", "beQuiet"),
    ]
    var right = 0
    print("model: \(brain?.status.note ?? "none")")
    for (line, want) in script {
      let count = reminders.items.count
      let wasActive = focus.active, wasRunning = focus.running
      let start = Date()
      reply(line)
      await wait()
      var did = lastAction
      if reminders.items.count > count {
        did = "addReminder"
      } else if lastAction == "scripted", parseReminder(line) != nil {
        did = "addReminder (refused)"
      }
      if focus.active != wasActive || focus.running != wasRunning {
        did +=
          " [focus: \(wasActive ? (wasRunning ? "running" : "paused") : "off") → \(focus.active ? (focus.running ? "running \(focus.length) min" : "paused") : "off")]"
      }
      let ok = did.hasPrefix(want)
      if ok { right += 1 }
      let added = reminders.items.count > count ? " {\(reminders.items.last!.title): \(reminders.caption(reminders.items.last!))}" : ""
      print(
        "\(ok ? "✓" : "✗") \(String(format: "%.1fs", Date().timeIntervalSince(start))) \(line) → \(did)\(added) | \(bubbleView.line)")
      quiet = false
      napping = false
    }
    print("\(right)/\(script.count) correct actions\n")
    let prompts = [
      "hey, how are you?", "tell me a joke", "I'm stressed about my deadline", "what did we do today?",
      "good night!",
    ]
    for kind in [CompanionKind.meme, .spaceship, .car] {
      choose(kind)
      print("— \(kind.name)")
      for line in prompts {
        reply(line)
        await wait()
        print("  \(line) → \(bubbleView.line)")
        quiet = false
        napping = false
      }
    }
    print("\nDreams (kept = the model's dream keeps every number, else the template is used):")
    let facts = "finished 50 minutes of focus and took 3 eye breaks"
    var kept = 0
    for kind in CompanionKind.allCases {
      let text = (try? await withTimeout(15) { try await self.brain!.dream(facts, kind: kind) }) ?? "(failed)"
      let ok = BrainRules.dreamKeepsFacts(text, facts)
      if ok { kept += 1 }
      print("  \(ok ? "kept" : "template") \(kind.name): \(BrainRules.tidy(text))")
    }
    print("\(kept)/\(CompanionKind.allCases.count) model dreams kept")
    UserDefaults.standard.removePersistentDomain(forName: Companion.testDomain)
    NSApp.terminate(nil)
  }
  func smoke() {
    // Real windows, keys and battery would make this run differently every time.
    spotter.windows = { [] }
    laserInput = { (false, .zero) }
    health = MacHealth(heat: { .nominal }, battery: { nil })
    Artwork.folder = FileManager.default.temporaryDirectory.appendingPathComponent("meme-no-art")
    // Real cameras and full-screen apps on this Mac must not affect the checks.
    presence = Presence(cameraInUse: { false }, fullScreenFrames: { [] })
    precondition(homeWindow?.isVisible == true && portrait.frame != nil)
    homeWindow?.performClose(nil)
    _ = applicationShouldHandleReopen(NSApp, hasVisibleWindows: true)
    precondition(homeWindow?.isVisible == true)
    precondition(prefs.keepOnDesktop)
    for enabled in [false, true] {
      prefs.keepOnDesktop = enabled
      precondition(Prefs(defaults: store).keepOnDesktop == enabled)
      for panel in [pet, toy, bubble, reminder] {
        precondition(panel.collectionBehavior.contains(.stationary) == enabled)
      }
      precondition(homeWindow?.collectionBehavior.contains(.stationary) == false)
    }
    print("Show Desktop overlay setting, live changes, and persistence passed.")
    // 1.7.1: the Go menu lists every sidebar page, in sidebar order, with ⌘1…⌘6.
    let goItems = NSApp.mainMenu?.items.first { $0.submenu?.title == "Go" }?.submenu?.items ?? []
    precondition(goItems.map(\.title) == Place.allCases.map(\.title))
    precondition(goItems.map(\.keyEquivalent) == (1...Place.allCases.count).map(String.init))
    for kind in CompanionKind.allCases {
      choose(kind)
      precondition(homeModel.active == kind && CompanionKind.saved(in:store) == kind && kind.thumbnail != nil)
      for state in ["idle","running-left","running-right","jumping","waiting","waving","running","failed","review"] {
        precondition(art[state]?.isEmpty == false && masks[state]?.count == art[state]?.count)
      }
      for key in ["sleep", "dance"] {
        precondition(art[key]?.count == masks[key]?.count && (art[key]?.count ?? 0) >= 16)
      }
      nap()
      tick()
      precondition(art["sleep"]!.contains { $0 === petView.picture })
      greet()
      performTrick()
      precondition(state == "signature" && art[state]?.count == 5)
      let midpoint = maneuverPoint(0.37)
      precondition(world.containing(midpoint) != nil)
      tick()
      precondition(petView.picture != nil && portrait.frame === petView.picture)
      precondition(routine.petName == kind.name)
    }
    choose(.meme)
    print("All \(CompanionKind.allCases.count) companions selected, persisted, rendered with matching hit masks.")
    checkWorld()
    precondition(art["signature"]?.count == 5 && art["look-row-10"]?.count == 8)
    var report = ["Loaded original illustrated companions. Found \(world.displays.count) live display(s)."]
    let start = location
    for i in world.displays.indices {
      let target = world.displays[i].resting(world.displays[i].bounds.midX)
      guard let path = world.route(from: start, to: target) else {
        fatalError("Unreachable display \(i)")
      }
      route = path
      for _ in 0..<12000 where !route.isEmpty {
        lastTick = now - 1 / 30
        actionUntil = 0
        tick()
      }
      precondition(distance(location, target) < 1)
      report.append("Reached display \(i+1) across \(path.count) waypoint(s).")
      location = start
    }
    reply("play ball")
    precondition(ball != nil)
    for _ in 0..<20 {
      lastTick = now - 1 / 30
      tick()
    }
    reply("take a nap")
    precondition(napping && ball == nil)
    routine.ask()
    tick()
    precondition(showingEye && art["sleep"]!.contains { $0 === petView.picture })
    routine.skip()
    let napReminder = reminders.add(CareReminder(title: "Stretch", symbol: "bell", minutes: 5))
    reminders.trigger(napReminder.id)
    tick()
    precondition(showingCare && napping && art["sleep"]!.contains { $0 === petView.picture })
    reminders.remove(napReminder.id)
    tick()
    reply("hello")
    precondition(!napping && state == "waving")
    showChat()
    precondition(homeWindow?.isVisible == true && homeModel.place == .chat && pet.isVisible)
    precondition(chatLog.lines.count >= 7 && chatLog.lines.last!.fromMeme)
    report.append("Ball, nap, wake, in-window chat and native pet window passed.")
    showSettings()
    precondition(homeWindow?.isVisible == true && homeModel.place == .settings)
    routine.setMinutes(1)
    routine.advance(59, idle: 0, quiet: false)
    precondition(routine.phase == .counting && routine.seconds == 1)
    routine.advance(20, idle: 0, quiet: true)
    precondition(routine.seconds == 1)
    routine.advance(1, idle: 0, quiet: false)
    tick()
    precondition(reminder.isVisible && !reminder.ignoresMouseEvents && routine.phase == .asking)
    precondition(routine.status == "meme is offering a break")
    var renders: [(String, NSView)] = [("prompt-eye", reminderView)]
    func snapshot(_ name: String, _ view: NSView) {
      guard let folder = ProcessInfo.processInfo.environment["MEME_TEST_RENDER_DIR"] else { return }
      view.layoutSubtreeIfNeeded()
      if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
        view.cacheDisplay(in: view.bounds, to: rep)
        try! rep.representation(using: .png, properties: [:])!.write(
          to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
      }
    }
    for (name, view) in renders { snapshot(name, view) }
    for button in reminderButtons {
      let rect = button.convert(button.bounds, to: reminderView)
      precondition(
        reminderView.bounds.contains(rect)
          && reminderView.hitTest(CGPoint(x: rect.midX, y: rect.midY)) === button)
    }
    reminderButtons[1].performClick(nil)
    precondition(routine.snoozed && routine.seconds == 300)
    routine.advance(300, idle: 0, quiet: false)
    tick()
    reminderButtons[2].performClick(nil)
    precondition(routine.phase == .counting && routine.seconds == 60)
    routine.ask()
    tick()
    reminderButtons[0].performClick(nil)
    tick()
    precondition(routine.phase == .resting && reminder.ignoresMouseEvents)
    routine.advance(20, idle: 20, quiet: false)
    tick()
    precondition(!reminder.isVisible && routine.phase == .counting && routine.seconds == 60)
    precondition(journal.count(.breaks) == 1)
    routine.advance(50, idle: 0, quiet: false)
    routine.advance(1, idle: 75, quiet: false)
    precondition(routine.seconds == 60)
    routine.ask()
    pauseRoutine()
    resumeRoutine()
    precondition(routine.phase == .counting)
    routine.setEnabled(false)
    routine.advance(3600, idle: 0, quiet: false)
    precondition(!routine.enabled && routine.phase == .counting)
    report.append(
      "Persisted interval, timed prompt, three bubble buttons, completion, idle, quiet, sleep and disable checks passed."
    )

    // Your own reminders, delivered in meme's bubble.
    let water = reminders.add(CareReminder.templates[0])
    var shorter = water
    shorter.minutes = 1
    reminders.update(shorter)
    reminders.advance(30, active: true, held: false)
    reminders.advance(120, active: true, held: true)
    reminders.advance(30, active: false, held: false)
    precondition(reminders.remaining[water.id] == 30 && reminders.nextDue() == nil)
    reminders.advance(30, active: true, held: false)
    tick()
    precondition(activeCare == water.id && reminder.isVisible && !reminder.ignoresMouseEvents)
    precondition(reminderView.line == "Drink some water" && reminderButtons[2].isHidden)
    snapshot("prompt-care", reminderView)
    for button in reminderButtons.prefix(2) {
      let rect = button.convert(button.bounds, to: reminderView)
      precondition(
        reminderView.bounds.contains(rect)
          && reminderView.hitTest(CGPoint(x: rect.midX, y: rect.midY)) === button)
    }
    reminderButtons[1].performClick(nil)
    precondition(activeCare == nil && reminders.remaining[water.id] == 600)
    reminders.trigger(water.id)
    tick()
    precondition(activeCare == water.id)
    reminderButtons[0].performClick(nil)
    tick()
    precondition(activeCare == nil && journal.count(.cares) == 1 && !reminder.isVisible)
    precondition(reminders.remaining[water.id] == 60)
    let every = parseReminder("Remind me to stretch every 30 minutes.")
    precondition(every?.title == "Stretch" && every?.minutes == 30 && every?.fireDate == nil)
    let hours = parseReminder("remind me every 2 hours to drink water")
    precondition(hours?.title == "Drink water" && hours?.minutes == 120)
    let once = parseReminder("remind me in ten minutes to call Sam")
    precondition(once?.title == "Call Sam" && once?.fireDate != nil)
    precondition(parseReminder("I need a break") == nil)
    reply("remind me in 5 minutes to check the oven")
    precondition(reminders.items.count == 2 && reminders.items[1].fireDate != nil)
    let oven = reminders.items[1].id
    reminders.trigger(oven)
    tick()
    reminderButtons[0].performClick(nil)
    precondition(reminders.items.count == 1)
    // 1.7: confirm what was saved, and refuse what can't be saved.
    reply("remind me to stretch every 12 hours")
    precondition(reminders.items.count == 1 && bubbleView.line.contains("10 hr"))
    reply("remind me to stretch every 2 hours")
    precondition(reminders.items.count == 2 && reminders.items[1].minutes == 120)
    precondition(bubbleView.line == "Got it. Every 2 hr: stretch.")
    reminders.remove(reminders.items[1].id)
    // 1.7: "Coming up" lists the soonest reminder first, even behind older ones.
    let crowd = CareReminder.templates.map { reminders.add($0) } + [reminders.add(CareReminder.templates[1])]
    let soon = reminders.add(
      CareReminder(title: "Oven", symbol: "note.text", minutes: 1, fireDate: Date().addingTimeInterval(30)))
    precondition(reminders.upcoming().first?.id == soon.id && reminders.upcoming().count == 7)
    reminders.trigger(crowd[3].id)
    precondition(reminders.upcoming().first?.id == crowd[3].id)
    for r in crowd + [soon] { reminders.remove(r.id) }
    precondition(reminders.items.map(\.id) == [water.id])
    report.append("Custom reminders: active-time counting, hold, later, done, one-time notes and chat parsing passed.")

    // Focus, treats, mood and settings.
    // 1.7: focus commands do what they say.
    reply("stop focus")
    precondition(!focus.active && bubbleView.line == "No focus session running.")
    reply("pause focus")
    precondition(!focus.active)
    reply("start focus")
    precondition(focus.running)
    reply("pause focus")
    precondition(focus.active && !focus.running)
    reply("resume focus")
    precondition(focus.running)
    reply("stop focus")
    precondition(!focus.active)
    report.append("Focus commands: start, pause, resume and stop passed.")
    // 2.1.1: custom focus lengths, from chat and from the Focus page.
    precondition(focusMinutes(in: "focus for 40 minutes") == 40 && focusMinutes(in: "an hour of focus") == 60)
    precondition(focusMinutes(in: "focus for 1.5 hours") == 90 && focusMinutes(in: "focus 2h") == 120)
    precondition(focusMinutes(in: "start focus") == nil && focusMinutes(in: "focus, 5 more please") == nil)
    reply("focus for 40 minutes")
    precondition(focus.running && focus.length == 40)
    reply("stop focus")
    reply("focus for 5 hours")
    precondition(!focus.active && focus.length == 40 && bubbleView.line == "Focus can run from 5 minutes to 3 hours.")
    focus.setLength(2)
    precondition(focus.length == 5)
    focus.setLength(400)
    precondition(focus.length == 180 && FocusSession(defaults: store).length == 180)
    focus.setLength(25)
    precondition(FocusSession(defaults: store).length == 25 && FocusSession().length == 25)
    report.append("Custom focus lengths: chat, limits and memory passed.")
    // 2.1.1: the desktop bubble wraps long lines into an even block instead of one long strip.
    let shortSize = Bubble.size(for: "Mine.")
    let longLine = "You’re still awake, impressive. I’m just observing the void between snack breaks."
    let longSize = Bubble.size(for: longLine)
    precondition(shortSize.height == 38 && shortSize.width < 80)
    precondition(longSize.width <= Bubble.maxTextWidth + Bubble.padding * 2 && longSize.height > 50 && longSize.height < 100)
    let lines = Bubble.textSize(longLine, width: longSize.width - Bubble.padding * 2).height
    precondition(lines == Bubble.textSize(longLine, width: Bubble.maxTextWidth).height)
    say(longLine)
    precondition(bubble.frame.size == longSize)
    report.append("Speech bubble wraps long lines: \(Int(longSize.width))×\(Int(longSize.height)) pt.")
    // 2.1.2: one column for every page, and a scene that fits a short window.
    precondition(PageColumn.content(580) == 532 && PageColumn.content(1200) == PageColumn.width)
    precondition(PageColumn.sceneHeight(490) < 320 && PageColumn.sceneHeight(490) >= 240 && PageColumn.sceneHeight(1000) == 360)
    precondition(!PageColumn.twoPanels(PageColumn.content(580)) && PageColumn.twoPanels(PageColumn.width))
    // 2.1.2: the window shows what she last said on the desktop, until it's old news.
    portrait.heard("Fresh words.", at: Date(timeIntervalSince1970: 1000))
    portrait.heard("…", at: Date(timeIntervalSince1970: 1001))
    precondition(portrait.words == "Fresh words.")
    portrait.forgetOldWords(Date(timeIntervalSince1970: 1000 + PetPortrait.wordsLast - 1))
    precondition(portrait.words == "Fresh words.")
    portrait.forgetOldWords(Date(timeIntervalSince1970: 1000 + PetPortrait.wordsLast))
    precondition(portrait.words == nil)
    say("Mine.")
    precondition(portrait.words == "Mine.")
    // 2.1.2: schedule questions are answered from saved facts, and nothing else is mistaken for one.
    for (line, want) in [
      ("what's coming up?", BrainRules.ScheduleQuestion.comingUp), ("What’s next?", .comingUp), ("when is my next break", .comingUp),
      ("what time do I usually start?", .usualStart), ("when do I usually finish", .usualStop),
    ] { precondition(BrainRules.scheduleQuestion(line) == want, line) }
    for line in ["what should I do next?", "let's start a focus session", "when did we start", "come here", "tell me a joke", "I usually like tea"] {
      precondition(BrainRules.scheduleQuestion(line) == nil, line)
    }
    let watering = reminders.add(CareReminder(title: "Water plants", symbol: "leaf.fill", minutes: 5))
    reply("what's coming up?")
    precondition(thinking == 0 && bubbleView.line.hasPrefix("Coming up: ") && bubbleView.line.contains("Water plants in 5 min"), bubbleView.line)
    reminders.remove(watering.id)
    precondition(!scheduleAnswer(.comingUp).contains("Water plants"))
    let savedLearning = prefs.learnRhythm
    prefs.learnRhythm = false
    precondition(scheduleAnswer(.usualStart).contains("not learning"))
    prefs.learnRhythm = savedLearning
    report.append("Page column, fresh speech and schedule answers passed.")
    // 2.2: window ledges, from made-up windows on a made-up display.
    let desk = World(displays: [Display(bounds: CGRect(x: 0, y: 0, width: 1400, height: 900), usable: CGRect(x: 0, y: 60, width: 1400, height: 815))])
    let body = CGSize(width: 116, height: 126)
    func window(_ id: Int, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> SpottedWindow {
      SpottedWindow(id: id, pid: 7, frame: CGRect(x: x, y: y, width: w, height: h))
    }
    let seat = window(1, 300, 200, 600, 400)
    let ledge = WindowSpotter.ledge(on: seat, in: desk, pet: body)!
    precondition(ledge.y == 596 && ledge.walk.contains(400) && !ledge.walk.contains(305))
    precondition(WindowSpotter.ledge(on: window(1, 0, 60, 1400, 815), in: desk, pet: body) == nil, "no room above a full-height window")
    precondition(WindowSpotter.ledge(on: window(1, 300, 200, 200, 400), in: desk, pet: body) == nil, "too narrow")
    precondition(WindowSpotter.ledge(on: window(1, 3000, 200, 600, 400), in: desk, pet: body) == nil, "off every display")
    func footing(_ windows: [SpottedWindow]) -> WindowSpotter.Footing {
      WindowSpotter.footing(ledge, at: 500, windows: windows, world: desk, pet: body)
    }
    precondition(footing([seat]) == .steady(ledge) && footing([]) == .gone)
    precondition(footing([window(1, 310, 190, 600, 400)]) != .gone, "a nudge is fine")
    precondition(footing([window(1, 450, 200, 600, 400)]) == .gone && footing([window(1, 300, 100, 600, 400)]) == .gone, "moved")
    precondition(footing([window(1, 300, 200, 900, 400)]) != .gone, "resized from the side")
    precondition(footing([window(2, 400, 300, 600, 400), seat]) == .gone, "covered by another window")
    precondition(footing([seat, window(2, 400, 300, 600, 400)]) != .gone, "a window behind doesn't matter")
    func offered(_ windows: [SpottedWindow]) -> Ledge? { WindowSpotter(windows: { windows }, front: { 7 }).ledge(in: desk, pet: body) }
    let over = SpottedWindow(id: 3, pid: 8, frame: CGRect(x: 700, y: 400, width: 500, height: 300))
    precondition(offered([seat, over]) == ledge && offered([over, seat]) == nil && offered([over]) == nil)
    // 2.2: the same on the live desktop: jump up, ride a nudge, tumble, and never stop in mid-air.
    let savedSpotter = spotter, home = world.displays[world.nearest(location)]
    var fake = [SpottedWindow(id: 9, pid: 9, frame: CGRect(x: home.usable.midX - 300, y: home.usable.minY + 100, width: 600, height: 300))]
    spotter = WindowSpotter(windows: { fake }, front: { 9 })
    func settle(_ seconds: Double) {
      let end = Date().addingTimeInterval(seconds)
      while Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
    }
    dropPerch()
    location = home.resting(home.usable.midX)
    sitOnWindow()
    precondition(air != nil)
    settle(1.4)
    precondition(perch != nil && air == nil && abs(location.y - (fake[0].frame.maxY - 4)) < 1)
    fake[0] = SpottedWindow(id: 9, pid: 9, frame: fake[0].frame.offsetBy(dx: 6, dy: 12))
    settle(0.4)
    precondition(perch != nil && abs(location.y - (fake[0].frame.maxY - 4)) < 1)
    fake = []
    settle(1.4)
    precondition(perch == nil && air == nil && abs(location.y - home.floor) < 1 && petView.tilt == 0)
    fake = [SpottedWindow(id: 9, pid: 9, frame: CGRect(x: home.usable.midX - 300, y: home.usable.minY + 100, width: 600, height: 300))]
    actionUntil = 0
    sitOnWindow()
    settle(1.4)
    precondition(perch != nil)
    setShy(.fullScreen)
    precondition(perch == nil && air == nil && abs(location.y - home.floor) < 1)
    setShy(nil)
    report.append("Window perching: ledges, nudges, tumbles and hiding passed.")
    // 2.2: the laser needs ⌥⌘ held while the pointer moves, and lets go cleanly.
    var keysDown = true, dot = CGPoint(x: home.usable.midX + 200, y: home.floor + 60)
    laserInput = { (keysDown, dot) }
    actionUntil = 0
    settle(0.4)
    precondition(!laserOn, "holding the keys still does nothing")
    dot.x += 30
    settle(0.2)
    precondition(laserOn && laserPanel.isVisible && laserTimer != nil)
    let farAway = abs(location.x - dot.x)
    settle(1.6)
    precondition(abs(location.x - dot.x) < max(90, farAway) && laserPounces > 0)
    keysDown = false
    settle(0.9)
    precondition(!laserOn && !laserPanel.isVisible && laserTimer == nil && abs(location.y - home.floor) < 1)
    prefs.laser = false
    keysDown = true
    settle(0.3)
    dot.x -= 60
    settle(0.2)
    precondition(!laserOn)
    prefs.laser = true
    laserInput = { (false, .zero) }
    spotter = savedSpotter
    spotter.windows = { [] }
    report.append("Laser pointer: start, chase, pounce, release and the switch passed.")
    // 2.2: heat and battery are mentioned once, not all day.
    var mac = MacFeelings()
    typealias Power = MacHealth.Battery
    precondition(mac.feel(heat: .nominal, battery: Power(percent: 21, charging: false), at: 0) == nil)
    precondition(mac.feel(heat: .nominal, battery: Power(percent: 20, charging: false), at: 1) == .tired)
    precondition(mac.feel(heat: .nominal, battery: Power(percent: 12, charging: false), at: 2) == nil)
    precondition(mac.feel(heat: .nominal, battery: Power(percent: 13, charging: true), at: 3) == nil)
    precondition(mac.feel(heat: .nominal, battery: Power(percent: 13, charging: false), at: 4) == .tired)
    precondition(mac.feel(heat: .serious, battery: nil, at: 5) == .hot && mac.feel(heat: .critical, battery: nil, at: 600) == nil)
    precondition(mac.feel(heat: .serious, battery: nil, at: 3700) == .hot && mac.feel(heat: .fair, battery: nil, at: 9000) == nil)
    for kind in CompanionKind.allCases { precondition(kind.deskVoice.all.allSatisfy { !$0.isEmpty && $0.count <= 60 }, kind.name) }
    // 2.2: the recap covers last calendar week only, and compares it with the one before.
    var monday = Calendar(identifier: .gregorian)
    monday.firstWeekday = 2
    let wednesday = monday.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 12))!
    let past: [String: [String: Int]] = [
      "2026-12-1": ["focusMinutes": 40], "2026-12-7": ["focusMinutes": 25, "breaks": 2], "2026-12-9": ["focusMinutes": 50, "treats": 3],
      "2026-12-14": ["focusMinutes": 500],
    ]
    let dreamt = [Dream(day: "2026-12-7", text: "small", companion: "meme"), Dream(day: "2026-12-9", text: "big", companion: "meme")]
    let recap = WeekRecap.last(history: past, dreams: dreamt, now: wednesday, calendar: monday)!
    precondition(recap.key == "2026-12-7" && recap.focus == [25, 0, 50, 0, 0, 0, 0] && recap.count(.treats) == 3 && recap.dream == "big")
    precondition(recap.comparison == "35 more focus minutes than the week before.")
    precondition(WeekRecap.last(history: ["2026-12-9": ["treats": 1]], dreams: [], now: wednesday, calendar: monday) == nil)
    journal.closeRecap("2026-12-7")
    precondition(Journal(defaults: store).recapSeen == "2026-12-7")
    // 2.2: your own artwork wins when it fits, and is ignored when it doesn't.
    let artFolder = Artwork.folder, scratch = FileManager.default.temporaryDirectory.appendingPathComponent("meme-art-\(UUID())")
    try! FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
    let builtIn = Artwork.load("crew-fox-0")!.0.tiffRepresentation
    Artwork.folder = scratch
    let sample = Bundle.main.url(forResource: "crew-corgi-0", withExtension: "png", subdirectory: "Art")!
    try! FileManager.default.copyItem(at: sample, to: scratch.appendingPathComponent("crew-fox-0.png"))
    precondition(Artwork.load("crew-fox-0")!.0.tiffRepresentation != builtIn)
    try! Data("not a picture".utf8).write(to: scratch.appendingPathComponent("crew-fox-0.png"))
    precondition(Artwork.load("crew-fox-0")!.0.tiffRepresentation == builtIn)
    try! FileManager.default.removeItem(at: scratch)
    Artwork.folder = artFolder
    report.append("Mac health, the weekly recap and your own artwork passed.")
    // 2.1.1: the update check, against a fake GitHub. Nothing here touches the network.
    precondition(UpdateChecker.isNewer("2.2", than: "2.1.1") && UpdateChecker.isNewer("2.10", than: "2.9"))
    precondition(!UpdateChecker.isNewer("2.1.0", than: "2.1") && !UpdateChecker.isNewer("1.6.2", than: "2.1.1"))
    func releaseJSON(_ tag: String, _ link: String, prerelease: Bool = false) -> Data {
      Data(#"{"tag_name":"\#(tag)","html_url":"\#(link)","draft":false,"prerelease":\#(prerelease)}"#.utf8)
    }
    let page = "https://github.com/alenjosesr/meme/releases/tag/v2.2"
    precondition(try! UpdateChecker.parse(releaseJSON("v2.2", "https://evil.example/meme.dmg")) == nil)
    precondition(try! UpdateChecker.parse(releaseJSON("v2.2", page, prerelease: true)) == nil)
    precondition(try! UpdateChecker.parse(releaseJSON("nightly", page)) == nil)
    let checker = UpdateChecker(defaults: store, current: "2.1.1")
    checker.forget()
    var served = releaseJSON("v2.2", page), requests = 0
    checker.fetch = { _ in requests += 1; return served }
    func checkNow(force: Bool = false) {
      var done = false
      Task { @MainActor in await checker.check(force: force); done = true }
      while !done { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
    }
    checkNow()
    precondition(requests == 1 && checker.available?.version == "2.2" && checker.available?.page.absoluteString == page)
    checkNow()
    precondition(requests == 1, "checks at most once a day")
    checker.dismiss()
    precondition(checker.available == nil && checker.newest?.version == "2.2")
    precondition(UpdateChecker(defaults: store, current: "2.1.1").available == nil, "Not now survives relaunching")
    served = releaseJSON("v2.3", page.replacingOccurrences(of: "2.2", with: "2.3"))
    checkNow(force: true)
    precondition(requests == 2 && checker.available?.version == "2.3", "a newer version shows again")
    served = releaseJSON("v2.1.1", page)
    checkNow(force: true)
    precondition(checker.available == nil && checker.newest == nil && checker.status == "You’re up to date.")
    checker.fetch = { _ in throw URLError(.notConnectedToInternet) }
    checkNow(force: true)
    precondition(checker.status.hasPrefix("Couldn’t reach GitHub"))
    // The app's own checker: the paw menu item and the one-time line on the desktop.
    updates.fetch = { _ in releaseJSON("v9.0", page.replacingOccurrences(of: "2.2", with: "9.0")) }
    var fetched = false
    Task { @MainActor in await self.updates.check(force: true); fetched = true }
    while !fetched { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
    rebuildMenu()
    precondition(menu.items.contains { $0.title == "Download meme 9.0…" })
    let wasQuiet = quiet, wasNapping = napping
    quiet = false
    napping = false
    bubbleUntil = 0
    precondition(announceUpdate() && bubbleView.line == String(format: homeModel.active.updateLine, "9.0"))
    bubbleUntil = 0
    precondition(!announceUpdate(), "announced once per version")
    prefs.checkUpdates = false
    rebuildMenu()
    precondition(!menu.items.contains { $0.title.hasPrefix("Download meme") })
    prefs.checkUpdates = true
    updates.forget()
    quiet = wasQuiet
    napping = wasNapping
    precondition(CompanionKind.allCases.allSatisfy { $0.updateLine.contains("%@") })
    report.append("Update check: versions, safe links, once a day, Not now, menu and announcement passed.")
    // 2.1.1: every companion has a profile line.
    precondition(CompanionKind.allCases.allSatisfy { !$0.bio.isEmpty && $0.bio.count <= 64 })
    // 1.7: the chat keeps reporting its newest line past the 200-line cap.
    let log = ChatLog()
    for i in 0..<205 { log.add(fromMeme: i % 2 == 0, "line \(i)") }
    let before = log.lines.last?.id
    log.add(fromMeme: true, "newest")
    precondition(log.lines.count == 200 && log.lines.last?.id != before && log.lines.last?.text == "newest")
    reply("let's focus")
    precondition(focus.running && status.button?.title != nil)
    focus.tick(Date().addingTimeInterval(25 * 60 + 1))
    precondition(!focus.active && journal.count(.focusMinutes) == 25)
    for _ in 0..<7 { treat() }
    precondition(journal.count(.treats) == 6 && journal.treatsLeft == 0 && journal.happiness > 70)
    prefs.size = .large
    precondition(abs(pet.frame.width - round(116 * 1.3)) < 1)
    prefs.size = .medium
    precondition(abs(pet.frame.width - 116) < 1)
    report.append("Focus session, treats, happiness and pet size passed.")

    // 1.8: every companion has a complete persona with its own treat.
    for kind in CompanionKind.allCases {
      let p = kind.persona
      for pool in [
        p.focusStart, p.focusDone, p.bite, p.treatSaved, p.treatNibbled, p.treatGone, p.backFromCall,
        p.music, p.fed, p.jokes, p.thanks, p.remarks, p.cheer, p.comfort, p.rest, p.shrug, p.caught,
      ] {
        precondition(!pool.isEmpty && pool.allSatisfy { !$0.isEmpty })
      }
      precondition(p.focusDone.allSatisfy { $0.contains("%d") || !$0.contains("%") })
    }
    precondition(Set(CompanionKind.allCases.map(\.persona.treat)).count == CompanionKind.allCases.count)
    choose(.corgi)
    reply("tell me a joke")
    precondition(CompanionKind.corgi.persona.jokes.contains(bubbleView.line))
    // Guard the treat: distracting apps cost a bite, one per minute.
    prefs.distractions = ["test.distraction"]
    reply("start focus")
    precondition(guardian.active && treatView.emoji == "🦴")
    tick()
    precondition(treatPanel.isVisible)
    noticeApp("test.not.distracting")
    precondition(guardian.bites == 0)
    noticeApp("test.distraction")
    precondition(guardian.bites == 1 && CompanionKind.corgi.persona.bite.contains(bubbleView.line))
    noticeApp("test.distraction")
    precondition(guardian.bites == 1)
    focus.tick(Date().addingTimeInterval(25 * 60 + 1))
    precondition(!guardian.active && CompanionKind.corgi.persona.treatNibbled.contains(bubbleView.line))
    tick()
    precondition(!treatPanel.isVisible)
    prefs.distractions = []
    report.append("Personas for all 13 companions and the guarded treat passed.")
    // Manners: hide for calls; leave a full-screen display, or hide if every display is full screen.
    var camera = true
    presence = Presence(cameraInUse: { camera }, fullScreenFrames: { [] })
    checkManners()
    precondition(shy == .call && !pet.isVisible && held)
    camera = false
    checkManners()
    precondition(shy == nil && pet.isVisible && !held)
    precondition(CompanionKind.corgi.persona.backFromCall.contains(bubbleView.line))
    let everyDisplay = world.displays.map(\.bounds)
    presence = Presence(cameraInUse: { false }, fullScreenFrames: { everyDisplay })
    checkManners()
    precondition(shy == .fullScreen && !pet.isVisible)
    if world.displays.count > 1 {
      let here = world.nearest(location)
      let busy = world.displays[here].bounds
      presence = Presence(cameraInUse: { false }, fullScreenFrames: { [busy] })
      checkManners()
      precondition(shy == nil && pet.isVisible && world.nearest(location) != here)
    }
    presence = Presence(cameraInUse: { false }, fullScreenFrames: { [] })
    checkManners()
    precondition(shy == nil && pet.isVisible)
    prefs.mannerly = false
    presence = Presence(cameraInUse: { true }, fullScreenFrames: { [] })
    checkManners()
    precondition(shy == nil)
    prefs.mannerly = true
    presence = Presence(cameraInUse: { false }, fullScreenFrames: { [] })
    // Trails fade away, and switch off with the setting.
    let mark = spawnTrail()
    precondition(mark.isVisible && (mark.contentView as! TrailView).trail == .paws)
    trailBorn = trailBorn.map { _ in now - 4 }
    tick()
    precondition(trailPanels.allSatisfy { !$0.isVisible })
    spawnTrail()
    prefs.trails = false
    precondition(trailPanels.allSatisfy { !$0.isVisible })
    prefs.trails = true
    // Music: a dance with an in-character line.
    setMusic(true)
    clearBall()
    route = []
    napping = false
    actionUntil = 0
    nextMove = now + 100
    nextDance = 0
    tick()
    precondition(state == "dance")
    precondition(CompanionKind.corgi.persona.music.contains(bubbleView.line))
    // The sprite animates without moving the desktop anchor or its clickable mask.
    precondition(dancing)
    let danceSpot = location
    var seenFrames = Set<ObjectIdentifier>()
    let danceEnd = Date().addingTimeInterval(2.2)
    while Date() < danceEnd {
      RunLoop.main.run(until: Date().addingTimeInterval(0.04))
      if let image = petView.picture { seenFrames.insert(ObjectIdentifier(image)) }
    }
    // A display change can re-snap her to the floor by a point, so compare where she stands across.
    precondition(dancing && abs(location.x - danceSpot.x) < 1 && route.isEmpty)
    precondition(state == "dance" && seenFrames.count >= 8)
    precondition(notePanels.contains(where: \.isVisible))
    setShy(.call)
    precondition(!dancing && !notePanels.contains(where: \.isVisible))
    setShy(nil)
    nextDance = 0
    actionUntil = 0
    tick()
    precondition(dancing)
    dragging = true
    tick()
    precondition(!dancing)
    dragging = false
    nextDance = 0
    tick()
    precondition(dancing)
    setMusic(false)
    tick()
    precondition(!dancing && pet.frame.origin.y == round(location.y))
    choose(.meme)
    report.append("Manners for calls and full-screen apps, trails and music passed.")

    // 1.9: clock-time reminders.
    precondition(clockMinutes("3pm") == 900 && clockMinutes("3:30 p.m") == 930)
    precondition(clockMinutes("15:00") == 900 && clockMinutes("noon") == 720 && clockMinutes("12am") == 0)
    precondition(clockMinutes("13pm") == nil && clockMinutes("9:75") == nil)
    let daily = parseReminder("remind me every day at 9am to stretch")
    precondition(daily?.title == "Stretch" && daily?.dailyAt == 540 && daily!.fireDate! > Date())
    let clockNote = parseReminder("remind me to call mom at 3:30 pm")
    precondition(clockNote?.title == "Call mom" && clockNote?.symbol == "clock.fill" && clockNote?.dailyAt == nil)
    precondition(Calendar.current.dateComponents([.hour, .minute], from: clockNote!.fireDate!) == DateComponents(hour: 15, minute: 30))
    reply("remind me every day at 9am to stretch")
    precondition(bubbleView.line.hasPrefix("Got it. Every day at") && bubbleView.line.hasSuffix(": stretch."))
    let morningStretch = reminders.items.last!
    let firstDue = morningStretch.fireDate!
    reminders.complete(morningStretch.id)
    precondition(reminders.item(morningStretch.id)?.fireDate.map { $0 > Date() && $0 >= firstDue } == true)
    precondition(reminders.caption(reminders.item(morningStretch.id)!).hasPrefix("Every day at"))
    reminders.remove(morningStretch.id)
    // Dreams about yesterday, in the companion's voice, once.
    precondition(DreamDiary.clause([:]) == nil)
    let yesterday = Journal.key(daysAgo: 1)
    journal.archive(yesterday, ["focusMinutes": 50, "breaks": 3, "chats": 2])
    diary.forget()
    quiet = false
    noticeDay(idle: 0)
    precondition(diary.unread?.day == yesterday)
    precondition(diary.unread!.text.contains("finished 50 minutes of focus and took 3 eye breaks"))
    precondition(memoryVoice.dreamTeaser.contains(bubbleView.line))
    noticeDay(idle: 0)
    precondition(diary.dreams.count == 1)
    diary.markRead()
    precondition(diary.unread == nil && DreamDiary(defaults: store).dreams.first?.read == true)
    precondition(Journal(defaults: store).history[yesterday]?["breaks"] == 3)
    // The daily rhythm: learns after 5 days, then greets, yawns and nudges once a day each.
    rhythm.reset()
    let cal = Calendar.current
    let today = cal.startOfDay(for: Date())
    for back in 1...4 {
      let day = cal.date(byAdding: .day, value: -back, to: today)!
      rhythm.note(cal.date(byAdding: .hour, value: 9, to: day)!)
      rhythm.note(cal.date(byAdding: .hour, value: 17, to: day)!)
    }
    precondition(!rhythm.ready() && rhythm.usualStart() == nil)
    let fifth = cal.date(byAdding: .day, value: -5, to: today)!
    rhythm.note(cal.date(byAdding: .hour, value: 9, to: fifth)!)
    rhythm.note(cal.date(byAdding: .hour, value: 17, to: fifth)!)
    precondition(rhythm.ready() && rhythm.usualStart() == 9 && rhythm.usualStop() == 18)
    precondition(rhythm.profile()[9] == 1 && rhythm.profile()[12] == 0)
    napping = false
    func at(_ hour: Int, _ minute: Int) -> Date { cal.date(bySettingHour: hour, minute: minute, second: 0, of: today)! }
    noticeDay(idle: 0, at: at(9, 5))
    precondition(memoryVoice.morning.contains(bubbleView.line))
    noticeDay(idle: 0, at: at(17, 40))
    precondition(memoryVoice.yawn.contains(bubbleView.line))
    noticeDay(idle: 0, at: at(19, 10))
    precondition(memoryVoice.lateNight.contains(bubbleView.line))
    say("checkpoint")
    noticeDay(idle: 0, at: at(19, 20))
    precondition(bubbleView.line == "checkpoint")
    // The focus spot: drag during focus, choose Remember, and it walks back there next time.
    prefs.focusSpot = nil
    reply("start focus")
    let d0 = world.displays[world.nearest(location)]
    dragging = true
    moved = true
    location = d0.resting(d0.usable.minX + d0.usable.width * 0.25)
    release(location)
    tick()
    precondition(showingSpot && reminder.isVisible && reminderView.line == memoryVoice.spotAsk)
    precondition(reminderButtons[0].title == "Remember" && reminderButtons[1].title == "Just today")
    reminderButtons[0].performClick(nil)
    precondition(prefs.focusSpot != nil && abs(prefs.focusSpot!.x - 0.25) < 0.05 && !askingSpot)
    precondition(Prefs(defaults: store).focusSpot == prefs.focusSpot)
    reply("stop focus")
    location = d0.resting(d0.usable.maxX - 80)
    route = []
    reply("start focus")
    precondition(route.last == focusSpotPoint() && memoryVoice.spotSettle.contains(bubbleView.line))
    prefs.focusSpot = FocusSpot(display: 999_999, x: 0.1)
    precondition(focusSpotPoint() == d0.resting(d0.usable.maxX - 70))
    reply("stop focus")
    prefs.focusSpot = nil
    route = []
    // Text dropped on the companion opens Chat with a reminder to finish.
    receiveNote("  call the bank \n")
    precondition(homeModel.place == .chat)
    RunLoop.main.run(until: Date().addingTimeInterval(0.4))
    precondition(homeModel.chatDraft == nil)
    report.append("Clock reminders, dreams, daily rhythm, focus spot and dropped notes passed.")

    // 2.0: the model's answers are checked before anything happens.
    precondition(BrainRules.titleFromInput("Drink water", "please make me drink water every hour"))
    precondition(BrainRules.titleFromInput("Check the oven", "nudge me in 20 minutes to check the oven"))
    precondition(!BrainRules.titleFromInput("Stretch", "what reminders do I have?"))
    precondition(!BrainRules.titleFromInput("Stretch", "nudge me in 20 minutes to check the oven"))
    precondition(BrainRules.claimsAction("Okay, I’ve set a reminder for you."))
    precondition(BrainRules.claimsAction("I'll start a focus session now!"))
    precondition(!BrainRules.claimsAction("You took 2 eye breaks today. Nice."))
    precondition(BrainRules.tidy("One. Two! Three? Four.") == "One. Two!")
    precondition(BrainRules.dreamKeepsFacts(
      "I dreamed we finished 50 minutes of focus on the moon and took 3 eye breaks among the stars.",
      "finished 50 minutes of focus and took 3 eye breaks"))
    precondition(!BrainRules.dreamKeepsFacts(
      "I dreamed we finished 45 minutes of focus on the moon and took 3 eye breaks among the stars.",
      "finished 50 minutes of focus and took 3 eye breaks"))
    func ask(_ line: String, _ answer: BrainAnswer?) {
      let fake = ScriptBrain { _ in
        guard let answer else { throw BrainTimeout() }
        return answer
      }
      brain = fake
      reply(line)
      precondition(bubbleView.line == "…" && homeModel.thinking)
      let end = Date().addingTimeInterval(3)
      while thinking > 0 && Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
      precondition(thinking == 0 && !homeModel.thinking && chatLog.lines.last?.fromMeme == true)
      precondition(chatLog.lines.last?.text == bubbleView.line)
    }
    quiet = false
    let savedBefore = reminders.items.count
    ask("please make me drink water every hour",
      BrainAnswer(action: .addReminder, reminder: "remind me every 60 minutes to drink water", reply: "Sure!"))
    precondition(reminders.items.count == savedBefore + 1 && bubbleView.line == "Got it. Every 1 hr: drink water.")
    reminders.remove(reminders.items.last!.id)
    ask("what should I do next?",
      BrainAnswer(action: .addReminder, reminder: "remind me every 45 minutes to stretch", reply: "Maybe a quick walk."))
    precondition(reminders.items.count == savedBefore && bubbleView.line == "Maybe a quick walk.")
    ask("what did we do today?", BrainAnswer(action: .none, reply: "We did 25 minutes of focus. Proud of us."))
    precondition(bubbleView.line == "We did 25 minutes of focus. Proud of us.")
    ask("hello there", BrainAnswer(action: .none, reply: "Okay, I’ve set a reminder for you."))
    precondition(bubbleView.line != "Okay, I’ve set a reminder for you." && reminders.items.count == savedBefore)
    ask("I'm so tired", BrainAnswer(action: .pauseFocus, reply: "Rest your paws a minute."))
    precondition(!focus.active && bubbleView.line == "Rest your paws a minute.")
    ask("I'm stressed about my deadline", BrainAnswer(action: .startFocus, reply: "Breathe. I’m right here."))
    precondition(!focus.active && bubbleView.line == "Breathe. I’m right here.")
    ask("good night!", BrainAnswer(action: .beQuiet, reply: "Good night. Sleep well."))
    precondition(!quiet && bubbleView.line == "Good night. Sleep well.")
    precondition(parseReminder("remind me to drink water every hour")?.minutes == 60)
    precondition(parseReminder("remind me every half hour to stretch")?.minutes == 30)
    brain = ScriptBrain { _ in BrainAnswer(action: .none, reply: "I’ve got the full list.") }
    reply("what reminders do I have?")
    precondition(thinking == 0 && (bubbleView.line.hasPrefix("You have ") || bubbleView.line.hasPrefix("No reminders yet")))
    precondition(BrainRules.claimsAction("Tossing the ball across the nebula. Gravity is a glitch."))
    ask("what's your name?", BrainAnswer(action: .none, reply: "Just a cat, but I’m here."))
    precondition(bubbleView.line == "I’m \(homeModel.active.name). Just a cat, but I’m here.")
    let earlier = chatLog.lines.last(where: \.fromMeme)!.text
    ask("anything new?", BrainAnswer(action: .none, reply: earlier))
    precondition(chatLog.lines.last?.text != earlier || persona.shrug.contains(earlier))
    ask("tell me a joke", BrainAnswer(action: .playBall, reply: "Why did the cat sit on the laptop? To keep an eye on the mouse."))
    precondition(bubbleView.line.hasPrefix("Why did the cat"))
    ask("I'm so tired", BrainAnswer(action: .nap, reply: "Rest a minute. I’ll keep watch."))
    precondition(bubbleView.line == "Rest a minute. I’ll keep watch.")
    ask("let’s focus for 50 minutes", BrainAnswer(action: .startFocus, focusMinutes: 50, reply: "Go!"))
    precondition(focus.running && focus.length == 50)
    ask("I’m done, end it", BrainAnswer(action: .stopFocus, reply: "Stopped."))
    precondition(!focus.active)
    focus.setLength(25)
    ask("tell me something", nil)
    precondition(persona.shrug.contains(bubbleView.line))
    // A model that's switched off, or missing, leaves the scripted chat untouched.
    prefs.smartChat = false
    reply("stop focus")
    precondition(bubbleView.line == "No focus session running.")
    prefs.smartChat = true
    // Dreams: the model's version replaces the template only if it keeps the numbers.
    let fakeDreamer = ScriptBrain { _ in throw BrainTimeout() }
    brain = fakeDreamer
    let dreamDay = Journal.key(daysAgo: 1)
    for (text, kept) in [
      ("I dreamed we finished 50 minutes of focus and took 3 eye breaks on a raft of yarn.", true),
      ("I dreamed we finished 40 minutes of focus and took 3 eye breaks on a raft of yarn.", false),
    ] {
      diary.forget()
      fakeDreamer.dreams = { _ in text }
      noticeDay(idle: 0)
      let template = diary.unread!.text
      RunLoop.main.run(until: Date().addingTimeInterval(0.3))
      precondition(diary.unread!.text == (kept ? text : template))
    }
    diary.forget()
    brain = nil
    report.append("On-device chat guardrails, fallback and model dreams passed.")

    homeWindow?.setContentSize(NSSize(width: 940, height: 660))
    for place in Place.allCases {
      homeModel.place = place
      RunLoop.main.run(until: Date().addingTimeInterval(0.35))
      snapshot("home-" + place.rawValue, homeWindow!.contentView!)
    }
    renders.removeAll()
    let restored = EyeBreaks(defaults: UserDefaults(suiteName: Companion.testDomain)!)
    precondition(!restored.enabled && restored.minutes == 1)
    let restoredCare = Reminders(defaults: UserDefaults(suiteName: Companion.testDomain)!)
    precondition(restoredCare.items.map(\.id) == [water.id])
    let restoredJournal = Journal(defaults: UserDefaults(suiteName: Companion.testDomain)!)
    precondition(restoredJournal.count(.cares) == 2 && restoredJournal.count(.treats) == 6)
    UserDefaults.standard.removePersistentDomain(forName: Companion.testDomain)
    report.append("Everything persisted across a fresh load.")
    print(report.joined(separator: "\n"))
    NSApp.terminate(nil)
  }
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let companion = Companion()
app.delegate = companion
app.run()
