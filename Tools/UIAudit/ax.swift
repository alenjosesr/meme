import AppKit
import ApplicationServices
// MEME_ID picks the copy to drive (default: the installed one).
// ax menu <menu> <item> | ax windows | ax size W H | ax pos X Y | ax dump | ax set <text> | ax press <label>   (meme's titled window)
setbuf(stdout, nil)
let args = CommandLine.arguments
guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: ProcessInfo.processInfo.environment["MEME_ID"] ?? "local.memecat.desktop").first else { print("not running"); exit(1) }
let root = AXUIElementCreateApplication(app.processIdentifier)
func attr(_ e: AXUIElement, _ a: String) -> AnyObject? { var v: AnyObject?; AXUIElementCopyAttributeValue(e, a as CFString, &v); return v }
func str(_ e: AXUIElement, _ a: String) -> String { (attr(e, a) as? String) ?? "" }
func kids(_ e: AXUIElement) -> [AXUIElement] { (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }
func frame(_ e: AXUIElement) -> CGRect {
  var p = CGPoint.zero, s = CGSize.zero
  if let v = attr(e, kAXPositionAttribute), CFGetTypeID(v) == AXValueGetTypeID() { AXValueGetValue(v as! AXValue, .cgPoint, &p) }
  if let v = attr(e, kAXSizeAttribute), CFGetTypeID(v) == AXValueGetTypeID() { AXValueGetValue(v as! AXValue, .cgSize, &s) }
  return CGRect(origin: p, size: s)
}
if args.count > 2, args[1] == "menu" {
  // Presses a menu-bar item by its titles, e.g. "Go" "Focus", without opening the menu.
  var level = [attr(root, kAXMenuBarAttribute) as! AXUIElement]
  var hit: AXUIElement?
  for title in args.dropFirst(2) {
    hit = level.flatMap(kids).flatMap { str($0, kAXRoleAttribute) == "AXMenu" ? kids($0) : [$0] }.first { str($0, kAXTitleAttribute) == title }
    guard let h = hit else { print("no menu item \(title)"); exit(1) }
    level = [h]
  }
  exit(AXUIElementPerformAction(hit!, kAXPressAction as CFString) == .success ? 0 : 1)
}
let windows = (attr(root, kAXWindowsAttribute) as? [AXUIElement]) ?? []
guard let win = windows.first(where: { !str($0, kAXTitleAttribute).isEmpty }) else { print("no window"); exit(1) }
var all: [(AXUIElement, Int)] = []
func walk(_ e: AXUIElement, _ d: Int) { all.append((e, d)); if d < 40 { for k in kids(e) { walk(k, d + 1) } } }
walk(win, 0)
switch args.count > 1 ? args[1] : "dump" {
case "set":
  if let f = all.first(where: { str($0.0, kAXRoleAttribute) == "AXTextField" })?.0 {
    AXUIElementSetAttributeValue(f, kAXValueAttribute as CFString, args[2] as CFString); print("set")
  } else { print("no field") }
case "scroll":
  if let b = all.first(where: { str($0.0, kAXRoleAttribute) == "AXScrollBar" && str($0.0, kAXOrientationAttribute) == "AXVerticalOrientation" })?.0 {
    AXUIElementSetAttributeValue(b, kAXValueAttribute as CFString, NSNumber(value: Double(args[2])!)); print("scrolled")
  } else { print("no scroll bar") }
case "press":
  let label = args[2]
  if let b = all.first(where: { let r = str($0.0, kAXRoleAttribute); return (r == "AXButton" || r == "AXCheckBox" || r == "AXRadioButton" || r == "AXMenuButton" || r == "AXPopUpButton" || r == "AXMenuItem") && (str($0.0, kAXDescriptionAttribute) == label || str($0.0, kAXTitleAttribute) == label) })?.0 {
    print(AXUIElementPerformAction(b, kAXPressAction as CFString) == .success ? "pressed" : "failed")
  } else { print("no button \(label)") }
case "size":
  var v = CGSize(width: Double(args[2])!, height: Double(args[3])!)
  AXUIElementSetAttributeValue(win, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &v)!)
case "pos":
  var v = CGPoint(x: Double(args[2])!, y: Double(args[3])!)
  AXUIElementSetAttributeValue(win, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &v)!)
case "windows":
  // id, width, height, layer of every window of this copy of meme that's on screen
  let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
  for w in list where (w[kCGWindowOwnerPID as String] as? pid_t) == app.processIdentifier {
    let b = w[kCGWindowBounds as String] as! [String: Any]
    print(w[kCGWindowNumber as String]!, b["Width"]!, b["Height"]!, w[kCGWindowLayer as String]!)
  }
default:
  print("window:", str(win, kAXTitleAttribute))
  for (e, d) in all {
    let r = str(e, kAXRoleAttribute)
    if (r == "AXGroup" || r == "AXSplitGroup" || r == "AXScrollArea" || r == "AXUnknown" || r == "AXLayoutArea") && str(e, kAXDescriptionAttribute).isEmpty { continue }
    let val = attr(e, kAXValueAttribute).map { "\($0)" } ?? ""
    let f = frame(e)
    print(String(repeating: " ", count: min(d, 20)), r, "|", str(e, kAXDescriptionAttribute), "|", str(e, kAXTitleAttribute), "|", val.prefix(60), "|", [f.minX, f.minY, f.width, f.height].allSatisfy(\.isFinite) ? "\(Int(f.minX)) \(Int(f.minY)) \(Int(f.width)) \(Int(f.height))" : "NON-FINITE FRAME \(f)")
  }
}
