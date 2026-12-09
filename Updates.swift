import Foundation

// 2.1.1: once a day, ask GitHub which version is newest, and tell you when there's a new one.
// The request carries no cookies and nothing about you; GitHub sees an ordinary visit.

/// A published release that's newer than this copy of meme.
struct AvailableUpdate: Equatable {
  let version: String
  let page: URL
}

final class UpdateChecker: ObservableObject {
  static let feed = URL(string: "https://api.github.com/repos/alenjosesr/meme/releases/latest")!
  /// Only this repository's own release pages are ever opened.
  static let pagePrefix = "https://github.com/alenjosesr/meme/releases/"
  static let interval: TimeInterval = 24 * 3600

  /// The newest release, when it's newer than this copy. Cleared by "Not now" for that version.
  @Published private(set) var available: AvailableUpdate?
  /// A short line for Settings, e.g. "Checked today: you're up to date."
  @Published private(set) var status = ""
  @Published private(set) var checking = false

  let current: String
  private let defaults: UserDefaults
  /// How the release is fetched; swapped in tests so they never touch the network.
  var fetch: (URL) async throws -> Data = { url in
    var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
    request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
    request.setValue("meme-update-check", forHTTPHeaderField: "User-Agent")
    request.httpShouldHandleCookies = false
    let (data, response) = try await URLSession(configuration: .ephemeral).data(for: request)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
    return data
  }

  init(defaults: UserDefaults, current: String) {
    self.defaults = defaults
    self.current = current
    refresh()
  }

  var lastCheck: Date? { defaults.object(forKey: "update.lastCheck") as? Date }
  var due: Bool { lastCheck.map { Date().timeIntervalSince($0) >= Self.interval } ?? true }

  /// Asks GitHub when a day has passed since the last check, or right away when `force` is set.
  @MainActor
  func check(force: Bool = false) async {
    guard force || due, !checking else { return }
    checking = true
    defer { checking = false }
    do {
      let release = try Self.parse(await fetch(Self.feed))
      defaults.set(Date(), forKey: "update.lastCheck")
      defaults.set(release?.version, forKey: "update.latest")
      defaults.set(release?.page.absoluteString, forKey: "update.page")
      refresh()
    } catch {
      status = "Couldn’t reach GitHub. meme will try again tomorrow."
      // Try again in a day, not every second.
      defaults.set(Date(), forKey: "update.lastCheck")
    }
  }

  /// Reads `tag_name` and `html_url` from GitHub's answer. Nil for anything unexpected.
  static func parse(_ data: Data) throws -> AvailableUpdate? {
    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      let tag = json["tag_name"] as? String, let link = json["html_url"] as? String,
      json["draft"] as? Bool != true, json["prerelease"] as? Bool != true
    else { return nil }
    let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    guard version.split(separator: ".").allSatisfy({ Int($0) != nil }),
      link.hasPrefix(pagePrefix), let page = URL(string: link)
    else { return nil }
    return AvailableUpdate(version: version, page: page)
  }

  /// True when `a` is a later version than `b`: "2.2" > "2.1.1", "2.10" > "2.9", "2.1.0" == "2.1".
  static func isNewer(_ a: String, than b: String) -> Bool {
    let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
    for i in 0..<max(x.count, y.count) {
      let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
      if l != r { return l > r }
    }
    return false
  }

  /// Rebuilds `available` and `status` from what was saved, so a found update survives relaunching.
  func refresh() {
    let latest = defaults.string(forKey: "update.latest")
    let page = defaults.string(forKey: "update.page").flatMap(URL.init(string:))
    if let latest, let page, Self.isNewer(latest, than: current) {
      available = defaults.string(forKey: "update.dismissed") == latest ? nil : AvailableUpdate(version: latest, page: page)
      status = "meme \(latest) is available."
    } else {
      available = nil
      status = lastCheck == nil ? "" : "You’re up to date."
    }
  }
  /// The newest version found, even after "Not now", for the paw menu.
  var newest: AvailableUpdate? {
    guard let latest = defaults.string(forKey: "update.latest"),
      let page = defaults.string(forKey: "update.page").flatMap(URL.init(string:)),
      Self.isNewer(latest, than: current)
    else { return nil }
    return AvailableUpdate(version: latest, page: page)
  }

  /// "Not now": hide the banner until a newer version than this one comes out.
  func dismiss() {
    guard let v = available?.version else { return }
    defaults.set(v, forKey: "update.dismissed")
    refresh()
  }
  /// Whether the companion has already announced this version on the desktop.
  var needsAnnouncing: Bool {
    guard let v = newest?.version else { return false }
    return defaults.string(forKey: "update.announced") != v
  }
  func markAnnounced() { defaults.set(newest?.version, forKey: "update.announced") }
  /// Forgets everything about updates, e.g. when the check is turned off.
  func forget() {
    for key in ["update.lastCheck", "update.latest", "update.page", "update.dismissed", "update.announced"] {
      defaults.removeObject(forKey: key)
    }
    refresh()
    status = ""
  }
}

extension CompanionKind {
  /// How each companion says a new version is out. `%@` is the version.
  var updateLine: String {
    switch self {
    case .meme: return "Psst. meme %@ is out. I didn’t ask for it, but I look great in it."
    case .corgi: return "New meme %@! New version! Can we get it? Can we?"
    case .rabbit: return "There’s a new meme %@ waiting, whenever you’re ready."
    case .fox: return "Sniffed out something new: meme %@. Want it?"
    case .groot: return "I am Groot. (meme %@ has sprouted.)"
    case .ironman: return "Upgrade available: meme %@. Even I’d install it."
    case .spiderman: return "My spider-sense says meme %@ just dropped!"
    case .car: return "Fresh tune-up in the garage: meme %@."
    case .plane: return "New flight plan just landed. meme %@ is ready!"
    case .ship: return "New cargo at the dock, captain: meme %@."
    case .formula: return "Pit stop! meme %@ has fresh tyres."
    case .spaceship: return "Mission control reports meme %@ is ready for launch."
    case .satellite: return "Incoming transmission: meme %@ is available."
    }
  }
}
