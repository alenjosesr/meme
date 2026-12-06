import AppKit

struct Display {
  let bounds: CGRect
  let usable: CGRect
  var floor: CGFloat { usable.minY + 4 }
  func resting(_ x: CGFloat) -> CGPoint {
    let inset = min(56, usable.width / 2)
    return CGPoint(x: min(max(x, usable.minX + inset), usable.maxX - inset), y: floor)
  }
}

func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

struct World {
  var displays: [Display]
  func containing(_ point: CGPoint) -> Int? {
    displays.indices.first { displays[$0].bounds.contains(point) }
  }
  func nearest(_ p: CGPoint) -> Int {
    containing(p) ?? displays.indices.min { i, j in
      func gap(_ r: CGRect) -> CGFloat {
        hypot(max(r.minX - p.x, 0, p.x - r.maxX), max(r.minY - p.y, 0, p.y - r.maxY))
      }
      return gap(displays[i].bounds) < gap(displays[j].bounds)
    } ?? 0
  }
  // Use only shared edges. A line between display centers can cut across empty desktop space.
  func crossing(_ i: Int, _ j: Int) -> CGPoint? {
    let a = displays[i].bounds
    let b = displays[j].bounds
    let bottom = max(a.minY, b.minY)
    let top = min(a.maxY, b.maxY)
    if top - bottom > 1 && (abs(a.maxX - b.minX) < 1 || abs(b.maxX - a.minX) < 1) {
      return CGPoint(x: a.midX < b.midX ? a.maxX : b.maxX, y: min(top - 1, bottom + 20))
    }
    let left = max(a.minX, b.minX)
    let right = min(a.maxX, b.maxX)
    if right - left > 1 && (abs(a.maxY - b.minY) < 1 || abs(b.maxY - a.minY) < 1) {
      return CGPoint(x: (left + right) / 2, y: a.midY < b.midY ? a.maxY : b.maxY)
    }
    return nil
  }
  func route(from start: CGPoint, to end: CGPoint) -> [CGPoint]? {
    let first = nearest(start)
    let last = nearest(end)
    if first == last { return [end] }
    var queue = [first]
    var parent = [first: first]
    var cursor = 0
    while cursor < queue.count {
      let i = queue[cursor]
      cursor += 1
      for j in displays.indices where parent[j] == nil && crossing(i, j) != nil {
        parent[j] = i
        queue.append(j)
      }
    }
    guard parent[last] != nil else { return nil }
    var reverse = [end]
    var j = last
    while j != first {
      let i = parent[j]!
      reverse.append(crossing(i, j)!)
      j = i
    }
    return reverse.reversed()
  }
}

struct RollingBall {
  var p: CGPoint
  var v: CGVector
  static let radius: CGFloat = 13
  mutating func step(_ dt: CGFloat, in world: World) {
    let d = world.displays[world.nearest(p)]
    let r = Self.radius
    v.dy -= 690 * dt
    var next = CGPoint(x: p.x + v.dx * dt, y: p.y + v.dy * dt)
    func exitAvailable(_ x: CGFloat, _ y: CGFloat) -> Bool {
      world.containing(CGPoint(x: x, y: y)).map { world.displays[$0].bounds != d.bounds } ?? false
    }
    if next.x < d.bounds.minX + r && !exitAvailable(d.bounds.minX - 1, next.y) {
      next.x = d.bounds.minX + r
      v.dx = abs(v.dx) * 0.72
    } else if next.x > d.bounds.maxX - r && !exitAvailable(d.bounds.maxX + 1, next.y) {
      next.x = d.bounds.maxX - r
      v.dx = -abs(v.dx) * 0.72
    }
    if next.y <= d.floor + r && !exitAvailable(next.x, d.bounds.minY - 1) {
      next.y = d.floor + r
      v.dy = abs(v.dy) * 0.54
      if v.dy < 24 { v.dy = 0 }
      v.dx *= pow(0.22, dt)
      if abs(v.dx) < 3 { v.dx = 0 }
    } else if next.y > d.bounds.maxY - r && !exitAvailable(next.x, d.bounds.maxY + 1) {
      next.y = d.bounds.maxY - r
      v.dy = -abs(v.dy) * 0.7
    }
    p = next
  }
}

func checkWorld() {
  func display(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> Display {
    let r = CGRect(x: x, y: y, width: w, height: h)
    return Display(bounds: r, usable: r)
  }
  let w = World(displays: [
    display(-800, 0, 800, 600), display(0, 0, 900, 700), display(150, 700, 700, 500),
  ])
  let path = w.route(from: CGPoint(x: -600, y: 4), to: CGPoint(x: 500, y: 704))
  precondition(path?.count == 3 && path?[0].x == 0 && path?[1].y == 700)
  var ball = RollingBall(p: CGPoint(x: -12, y: 120), v: CGVector(dx: 400, dy: 0))
  for _ in 0..<30 { ball.step(1 / 60, in: w) }
  precondition(w.containing(ball.p) == 1)
  let single = World(displays: [display(0, 0, 800, 600)])
  for _ in 0..<1000 { ball.step(1 / 60, in: single) }
  precondition(abs(ball.p.y - 17) < 1 && abs(ball.v.dx) < 1)
}
