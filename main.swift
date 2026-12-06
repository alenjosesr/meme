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
    CommandLine.arguments.contains("--smoke-test")
    ? UserDefaults(suiteName: Companion.testDomain)! : UserDefaults.standard
  lazy var routine = EyeBreaks(defaults: store)
  lazy var reminders = Reminders(defaults: store)
  lazy var journal = Journal(defaults: store)
  lazy var prefs = Prefs(defaults: store)
  let focus = FocusSession()
  lazy var chatLog = ChatLog(kind:homeModel.active)
  let homeModel = HomeModel()
  var activeCare: UUID?
  let reminderView = Bubble()
  lazy var reminder = Overlay(size: NSSize(width: 285, height: 80), view: reminderView)
  var lastRoutineSample = 0.0
  var routineSleeping = false
  var homeWindow: NSWindow?
  let portrait = PetPortrait()
  func syncPortrait() {
    let activity: String
    switch (routine.phase, napping, ball != nil, state) {
    case (.asking, _, _, _): activity = "Offering an eye break"
    case (.resting, _, _, _): activity = "Taking a break with you"
    case _ where showingCare: activity = "Reminding you of something"
    case _ where focus.running: activity = "Guarding your focus"
    case (_, true, _, _): activity = homeModel.active.vehicle ? "Taking a pit stop":"Curled up for a nap"
    case (_, _, true, _): activity = "Playing fetch"
    case (_, _, _, "running-left"), (_, _, _, "running-right"): activity = homeModel.active.travelActivity
    case (_, _, _, "signature"): activity = homeModel.active.signature
    case (_, _, _, "waving"): activity = "Waving hello"
    case (_, _, _, "review"): activity = "Inspecting your work"
    default: activity = "Keeping you company"
    }
    portrait.update(
      frame: petView.picture ?? art["idle"]?.first, activity: activity, sleeping: napping)
  }
  @objc func showHome() { showHome(nil) }
  func showHome(_ place: Place?) {
    if let place { homeModel.place = place }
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
        endFocus: { [weak self] in self?.endFocus() })
      let root = HomeView(
        model: homeModel, focus: focus, portrait: portrait, routine: routine,
        reminders: reminders, journal: journal, prefs: prefs, chat: chatLog, landscape: room,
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
    add(go, "Companion", #selector(showCompanionPage), "1")
    add(go, "Chat", #selector(showChat), "2")
    add(go, "Focus", #selector(showFocus), "3")
    add(go, "Reminders", #selector(showReminders), "4")
    add(go, "Settings", #selector(showSettings), "5")
    let pet = submenu("Pet")
    add(pet, "Perform Signature Move", #selector(performTrick), "t")
    add(pet, "Toss a Ball", #selector(toss), "b")
    add(pet, "Give a Treat", #selector(treat), "t", [.command, .shift])
    add(pet, "Come Here", #selector(come), "j")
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
    let asking = eye ? routine.phase == .asking : true
    var text: String
    if eye {
      text = asking ? "Rest your eyes for 20 seconds?" : "Look into the distance · \(routine.seconds)s"
    } else {
      text = activeCare.flatMap(reminders.item)?.title ?? ""
    }
    let titles = eye ? ["Start", "Snooze 5 min", "Skip"] : ["Done", "Later"]
    for (i, b) in reminderButtons.enumerated() {
      b.isHidden = i >= titles.count
      if i < titles.count && b.title != titles[i] {
        b.title = titles[i]
        b.setAccessibilityLabel(titles[i] + (eye ? " eye break" : " reminder"))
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
  var held: Bool { quiet || (focus.running && prefs.holdDuringFocus) }
  var scale: CGFloat { prefs.scale }
  func applyPrefs() {
    for panel in [pet, toy, bubble, reminder] {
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
    ballView.setAccessibilityLabel("Throwable ball")
    petView.pressed = { [weak self] p in self?.startDrag(p, ball: false) }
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
    if CommandLine.arguments.contains("--settings") { showSettings() }
    if CommandLine.arguments.contains("--collection") { showHome(.collection) }
  }
  func choose(_ kind:CompanionKind) {
    guard homeModel.active != kind else {return}
    do { try loadArt(kind) } catch { NSAlert(error:error).runModal();return }
    store.set(kind.rawValue,forKey:"activeCompanion")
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
    for (pose, indices) in sequences {
      states[pose] = try indices.map { i in
        let name = kind.illustration(pose, i)
        if let frame = cache[name] { return frame }
        guard let url = Bundle.main.url(forResource:name, withExtension:"png", subdirectory:"Art"),
          let data = try? Data(contentsOf:url), let image = NSImage(data:data),
          let mask = NSBitmapImageRep(data:data), mask.pixelsWide == 192, mask.pixelsHigh == 208 else {
          throw NSError(domain:"meme", code:1, userInfo:[NSLocalizedDescriptionKey:"Invalid illustration " + name])
        }
        let frame = (image,mask)
        cache[name] = frame
        return frame
      }
    }
    states["signature"] = states["jumping"]
    let pictures=states.mapValues { $0.map { $0.0 } }, hitMasks=states.mapValues { $0.map { $0.1 } }
    art=pictures;masks=hitMasks;homeModel.active=kind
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
    menu.addItem(.separator())
    item("Come here", #selector(come), false, "hand.wave")
    item(homeModel.active.signature, #selector(performTrick), false, "sparkles")
    item("Toss a ball", #selector(toss), false, "tennisball")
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
  @objc func toggleQuiet() { quiet.toggle() }
  @objc func toggleVoice() { spoken.toggle() }
  @objc func toggleFocus() { if focus.active { endFocus() } else { startFocus() } }
  func startFocus() {
    guard !focus.active else { return }
    focus.start()
    napping = false
    route = []
    clearBall()
    act("review", 2)
    say("Focus time. I’ll guard the keyboard.")
  }
  func endFocus() {
    guard focus.active else { return }
    let done = Int((Double(focus.length * 60) - focus.left) / 60)
    focus.stop()
    if done > 0 { journal.record(.focusMinutes, done, joy: 2) }
    say(done > 0 ? "\(done) minutes still counts." : "Maybe later, then.")
  }
  func focusFinished(_ minutes: Int) {
    journal.record(.focusMinutes, minutes, joy: 6)
    napping = false
    act("jumping", 1.6)
    say(pick(["\(minutes) minutes of focus. I’m impressed. Mildly.", "Done! Stretch break?", "Focus complete. Snack time."]))
  }
  @objc func treat() {
    napping = false
    if journal.count(.treats) >= 6 {
      act("failed", 1.4)
      say(homeModel.active.vehicle ? "Tank’s full. See you tomorrow." : "I’m stuffed. Ask me tomorrow.")
      return
    }
    journal.record(.treats, joy: 9)
    route = []
    act("jumping", 1)
    say(homeModel.active.vehicle ? "Topped up. Ready to roll!" : pick(["Crunchy. Acceptable.", "A treat? For me? Correct.", "Nom."]))
  }
  @objc func togglePin() {
    if pinned == nil {
      let i = world.nearest(location)
      pinned = screenID(NSScreen.screens[i])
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
    napping = true
    route = []
    clearBall()
    pose("idle")
    say(homeModel.active.vehicle ? "Parked for a little while." : "Nap time. I earned this.")
  }
  func say(_ line: String) {
    bubbleView.line = line
    bubbleUntil = now + max(3.2, Double(line.count) * 0.095)
    let textWidth = (line as NSString).size(withAttributes: [
      .font: NSFont.systemFont(ofSize: 14, weight: .semibold)
    ]).width
    bubble.setContentSize(NSSize(width: ceil(textWidth) + 24, height: 38))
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
  func plan(_ target: CGPoint) { route = world.route(from: location, to: target) ?? [] }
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
        plan(d.resting(location.x))
        actionUntil = 0
      } else {
        journal.cheer(1)
        showChat()
      }
    }
    dragging = false
    draggingBall = false
  }
  func reply(_ input: String) {
    chatLog.add(fromMeme: false, input)
    journal.record(.chats, joy: 1)
    let words = Set(input.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init))
    func has(_ terms: String...) -> Bool { terms.contains { words.contains($0) } }
    if let note = parseReminder(input) {
      reminders.add(note)
      act("waving", 1.5)
      let what = note.title.prefix(1).lowercased() + note.title.dropFirst()
      say(
        note.fireDate != nil
          ? "Okay. In \(note.minutes) min: \(what)." : "Got it. Every \(note.minutes) min: \(what).")
    } else if has("remind", "reminder", "reminders") {
      act("review", 2)
      say("Try “remind me to stretch every 30 minutes”.")
    } else if has("refuel", "fuel", "treat", "tuna", "food", "hungry", "snack", "fish") {
      treat()
    } else if has("focus", "pomodoro", "concentrate") {
      if focus.active {
        say("Already focusing. \(focus.clock) to go.")
      } else {
        startFocus()
      }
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
      say(pick(["Stretch with me?", "Need a break? I vote yes.", "Rest those paws, human."]))
    } else if has("work", "help", "code", "coding") {
      napping = false
      act("running", 4)
      say(pick(["You got this!", "I’ll supervise the keyboard.", "On it. Ish."]))
    } else if has("sad", "stressed", "rough", "upset") {
      act("waiting", 3)
      say("I can sit with you for a bit.")
    } else if has("good", "thanks", "love", "cute") {
      act("waving", 2)
      say(pick(["Slow blink. That means love.", "I accept payment in tuna."]))
    } else if has("joke", "funny", "sarcastic") {
      act("review", 3)
      say(
        pick([
          "I work in purr review.", "My deadline is lunch.", "A meeting? Could’ve been a meow.",
        ]))
    } else {
      act("review", 2)
      say(
        pick([
          "I’ll allow it.", "Tell me more. I’m all ears.", "Strong point. Needs more tuna.",
          "Hmm. A two-paw problem.",
        ]))
    }
    chatLog.add(fromMeme: true, bubbleView.line,kind:homeModel.active)
  }
  var maneuverOrigin = CGPoint.zero
  let maneuverDuration = 2.8
  @objc func performTrick() {
    guard !focus.running, !showingEye, !showingCare, !dragging, !world.displays.isEmpty else {return}
    clearBall(); napping = false; route = []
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
    if !quiet && Int.random(in:0..<4) == 0 {
      performTrick()
      return
    }
    let current = world.nearest(location)
    let choices = eligible()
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
      if !quiet { say(pick(["Gravity? Rude.", "Calculated.", "Parkour!", "I meant to do that."])) }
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
      let title = focus.active ? " " + focus.clock : ""
      if status.button?.title != title { status.button?.title = title }
    }
    if let id = activeCare, reminders.item(id)?.enabled != true { activeCare = nil }
    if activeCare == nil && !showingEye && !routineSleeping && !dragging,
      let due = reminders.nextDue()
    {
      activeCare = due.id
      napping = false
      route = []
      act("waving", 1.2)
      if spoken && !quiet {
        voice.stopSpeaking(at: .immediate)
        voice.speak(AVSpeechUtterance(string: due.title))
      }
    }
    let showingReminder = showingEye || showingCare
    if showingReminder && time >= actionUntil {
      pose(routine.phase == .asking || showingCare ? "waiting" : "idle")
    }
    if state == "signature" && !dragging && !showingReminder && !napping && !focus.running {
      location = maneuverPoint((time-stateSince)/maneuverDuration)
    }
    if ball != nil && !showingReminder { chase(dt) }
    if !showingReminder && !dragging && !napping && time >= actionUntil {
      if route.isEmpty && ball == nil && time >= nextMove && !focus.running { roam() }
      if let target = route.first {
        let dx = target.x - location.x
        let dy = target.y - location.y
        let length = hypot(dx, dy)
        let step = (ball != nil ? 250.0 : cruiseSpeed) * dt
        if length <= step {
          location = target
          route.removeFirst()
          if route.isEmpty { nextMove = max(nextMove, time + 4) }
        } else {
          location.x += dx / length * step
          location.y += dy / length * step
        }
        pose(!homeModel.active.vehicle && abs(dy) > abs(dx) * 1.4 ? "jumping" : (dx < 0 ? "running-left" : "running-right"))
      } else if time >= actionUntil {
        pose("idle")
      }
    }
    if !showingReminder && time >= nextRemark && !quiet && !napping && !dragging && ball == nil
      && !focus.running
    {
      let lines = [
        "Need a break?", "You got this!", "I’ll allow it.", "My shift ends at snack time.",
        "Another tab? Ambitious.", "I’m helping emotionally.",
      ]
      say(pick(lines))
      if route.isEmpty && time >= actionUntil { performTrick() }
      nextRemark = time + Double.random(in: prefs.remarkGap)
    }
    var key = state
    var index =
      Int(max(0, time - stateSince) / (state == "signature" ? maneuverDuration/Double(art[key]?.count ?? 1) : (napping ? 0.48 : (state == "idle" ? 0.28 : 0.135))))
      % (art[key]?.count ?? 1)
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
  func smoke() {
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
    for kind in CompanionKind.allCases {
      choose(kind)
      precondition(homeModel.active == kind && CompanionKind.saved(in:store) == kind && kind.thumbnail != nil)
      for state in ["idle","running-left","running-right","jumping","waiting","waving","running","failed","review"] {
        precondition(art[state]?.isEmpty == false && masks[state]?.count == art[state]?.count)
      }
      performTrick()
      precondition(state == "signature" && art[state]?.count == 5)
      let midpoint = maneuverPoint(0.37)
      precondition(world.containing(midpoint) != nil)
      tick()
      precondition(petView.picture != nil && portrait.frame === petView.picture)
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
    report.append("Custom reminders: active-time counting, hold, later, done, one-time notes and chat parsing passed.")

    // Focus, treats, mood and settings.
    reply("let's focus")
    precondition(focus.running && status.button?.title != nil)
    focus.tick(Date().addingTimeInterval(25 * 60 + 1))
    precondition(!focus.active && journal.count(.focusMinutes) == 25)
    for _ in 0..<7 { treat() }
    precondition(journal.count(.treats) == 6 && journal.happiness > 70)
    prefs.size = .large
    precondition(abs(pet.frame.width - round(116 * 1.3)) < 1)
    prefs.size = .medium
    precondition(abs(pet.frame.width - 116) < 1)
    report.append("Focus session, treats, happiness and pet size passed.")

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
