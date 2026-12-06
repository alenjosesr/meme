// Regenerate the bundled transparent motion strips on a Mac with Metal.
// Run from the project directory: xcrun swift Tools/RenderCompanions.swift
import AppKit
import Metal
import SceneKit

typealias F = CGFloat
typealias V = SCNVector3
let all = [
  "meme", "corgi", "rabbit", "fox", "groot", "ironman", "spiderman", "car", "formula", "plane",
  "ship", "spaceship", "satellite",
]
let ink = 0x252d3d
let ivory = 0xffe5b3
let teal = 0x248c98
let gold = 0xffbc44
let red = 0xc73e37
let blue = 0x285885
func color(_ c: Int) -> NSColor {
  NSColor(
    srgbRed: F((c >> 16) & 255) / 255, green: F((c >> 8) & 255) / 255, blue: F(c & 255) / 255,
    alpha: 1)
}

final class Toy {
  let root = SCNNode()
  var parts = [String: SCNNode]()
  let kind: String
  init(_ kind: String) {
    self.kind = kind
    switch kind {
    case "meme", "corgi", "rabbit", "fox": animal()
    case "groot", "ironman", "spiderman": hero()
    default: vehicle()
    }
  }
  @discardableResult func node(
    _ p: V, _ geo: SCNGeometry?, _ tint: Int, _ parent: SCNNode? = nil, _ name: String = ""
  ) -> SCNNode {
    let n = SCNNode(geometry: geo)
    n.position = p
    if let g = geo {
      let mat = SCNMaterial()
      mat.diffuse.contents = color(tint)
      mat.specular.contents = NSColor(white: 0.27, alpha: 1)
      mat.shininess = 0.35
      mat.lightingModel = .blinn
      g.materials = [mat]
    }
    (parent ?? root).addChildNode(n)
    if !name.isEmpty {
      n.name = name
      parts[name] = n
    }
    return n
  }
  func pivot(_ name: String, _ p: V, _ parent: SCNNode? = nil) -> SCNNode {
    node(p, nil, 0, parent, name)
  }
  @discardableResult func egg(_ p: V, _ s: V, _ c: Int, _ parent: SCNNode? = nil) -> SCNNode {
    let g = SCNSphere(radius: 1)
    g.segmentCount = 28
    let n = node(p, g, c, parent)
    n.scale = s
    return n
  }
  @discardableResult func box(_ p: V, _ s: V, _ c: Int, _ parent: SCNNode? = nil, _ bevel: F = 0.06)
    -> SCNNode
  {
    node(
      p,
      SCNBox(
        width: s.x, height: s.y, length: s.z, chamferRadius: min(bevel, min(s.x, min(s.y, s.z)) / 2)
      ), c, parent)
  }
  @discardableResult func cone(_ p: V, _ radius: F, _ h: F, _ c: Int, _ parent: SCNNode? = nil)
    -> SCNNode
  {
    node(p, SCNCone(topRadius: 0, bottomRadius: radius, height: h), c, parent)
  }
  func rod(_ a: V, _ b: V, _ radius: F, _ c: Int, _ parent: SCNNode? = nil) {
    let d = V(b.x - a.x, b.y - a.y, b.z - a.z)
    let len = sqrt(d.x * d.x + d.y * d.y + d.z * d.z)
    let n = node(
      V((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2),
      SCNCylinder(radius: radius, height: len), c, parent)
    n.rotation = SCNVector4(d.z, 0, -d.x, acos(max(-1, min(1, d.y / len))))
  }
  func animal() {
    let rabbit = kind == "rabbit"
    let fox = kind == "fox"
    let cat = kind == "meme"
    let fur = rabbit ? 0xb7a99f : fox ? 0xca5d30 : cat ? 0xe6a256 : 0xd89842
    egg(V(-0.15, 0.77, 0), V(0.78, 0.48, 0.45), fur)
    let h = pivot("head", V(0.43, 1.25, 0))
    h.eulerAngles.y = 0.46
    egg(V(0, 0, 0), V(0.53, 0.51, 0.47), fur, h)
    for i in [-1, 1] {
      let side = F(i)
      let e = pivot("ear\(i)", V(side * 0.30, 0.33, 0), h)
      if rabbit {
        egg(V(0, 0.26, 0), V(0.14, 0.40, 0.12), fur, e)
        egg(V(0, 0.27, 0.087), V(0.082, 0.30, 0.048), 0xe3a99b, e)
      } else {
        cone(V(0, 0.15, 0), 0.20, 0.45, fur, e).scale.z = 0.66
        cone(V(0, 0.16, 0.084), 0.115, 0.27, fox ? ink : 0xdc9b82, e).scale.z = 0.40
      }
      let x = side * 0.215
      egg(V(x, 0.055, 0.405), V(0.09, 0.115, 0.058), ink, h)
      egg(V(x - 0.022, 0.091, 0.455), V(0.025, 0.028, 0.012), 0xffffff, h)
      egg(V(side * 0.105, -0.115, 0.421), V(0.16, 0.115, 0.115), ivory, h)
      if cat {
        for j in 0..<2 {
          egg(V(side * (0.10 + F(j) * 0.12), 0.32, 0.297), V(0.034, 0.10, 0.05), 0x8c562f, h)
        }
      }
    }
    egg(V(0, -0.058, 0.536), V(0.074, 0.051, 0.047), cat || rabbit ? 0xab736b : ink, h)
    if kind == "corgi" { egg(V(0.37, 1, 0), V(0.44, 0.13, 0.41), teal) }
    for i in 0..<4 {
      let leg = pivot("leg\(i)", V(i < 2 ? 0.30 : -0.60, 0.60, i % 2 == 0 ? 0.26 : -0.26))
      egg(V(0, -0.19, 0), V(0.16, 0.25, 0.145), fur, leg)
      egg(V(0.048, -0.41, 0), V(0.18, 0.10, 0.15), fox ? ink : ivory, leg)
    }
    let tail = pivot("tail", V(-0.77, 0.83, 0))
    if rabbit || kind == "corgi" {
      egg(V(-0.10, 0.10, 0), V(0.2, 0.18, 0.18), ivory, tail)
    } else {
      let width: F = fox ? 0.24 : 0.14
      egg(V(-0.22, 0.24, 0), V(width, 0.45, width), fur, tail).eulerAngles.z = 0.55
      egg(V(-0.38, 0.53, 0), V(width * 0.75, 0.22, width * 0.75), fox ? ivory : 0x8c562f, tail)
        .eulerAngles.z = 0.38
    }
  }
  func hero() {
    let tree = kind == "groot"
    let iron = kind == "ironman"
    let base = tree ? 0xa47549 : red
    let trim = tree ? 0x805633 : iron ? 0xe5ae54 : blue
    egg(V(0, 0.88, 0), V(0.37, 0.44, 0.24), base)
    let h = pivot("head", V(0, 1.53, 0))
    egg(V(0, 0, 0), V(0.50, 0.48, 0.42), base, h)
    if iron {
      box(V(0, 0.015, 0.31), V(0.71, 0.57, 0.21), trim, h, 0.105)
      for s: F in [-1, 1] {
        box(V(s * 0.17, 0.07, 0.426), V(0.24, 0.047, 0.025), 0xb6ffff, h).eulerAngles.z = s * 0.16
      }
      egg(V(0, 0.99, 0.235), V(0.10, 0.10, 0.05), 0x9afaff)
    } else {
      for s: F in [-1, 1] {
        egg(V(s * 0.20, 0.025, 0.36), V(tree ? 0.083 : 0.158, tree ? 0.106 : 0.106, 0.05), ink, h)
          .eulerAngles.z = s * 0.45
        egg(
          V(s * 0.20, tree ? 0.06 : 0.025, 0.406),
          V(tree ? 0.027 : 0.125, tree ? 0.027 : 0.079, 0.017), 0xfff6df, h
        ).eulerAngles.z = s * 0.45
      }
      if tree {
        for i in -2...2 {
          let x = F(i) * 0.156
          let hgt = 0.30 + 0.07 * cos(F(i) * 2)
          cone(V(x, 0.36 + hgt / 3, 0), 0.13, hgt, base, h).eulerAngles.z = -x * 0.45
          rod(V(x, 0.29, 0.28), V(x * 0.8, 0.12, 0.38), 0.016, trim, h)
        }
        egg(V(-0.34, 0.57, 0.02), V(0.16, 0.058, 0.075), 0x80ae49, h).eulerAngles.z = -0.5
      } else {
        for y: F in [-0.18, 0.18, 0.30] {
          rod(V(-0.16, y, 0.37), V(0, y - 0.04, 0.43), 0.012, ink, h)
          rod(V(0, y - 0.04, 0.43), V(0.16, y, 0.37), 0.012, ink, h)
        }
        egg(V(0, 0.99, 0.238), V(0.04, 0.075, 0.018), ink)
        for s: F in [-1, 1] {
          for i in 0..<3 {
            rod(V(s * 0.035, 0.99, 0.24), V(s * 0.125, 0.93 + F(i) * 0.06, 0.23), 0.012, ink)
          }
        }
      }
    }
    for (i, s) in [-1.0, 1.0].enumerated() {
      let side = F(s)
      let a = pivot("arm\(i)", V(side * 0.30, 1.08, 0))
      egg(V(side * 0.09, -0.15, 0), V(0.126, 0.22, 0.13), trim, a)
      egg(V(side * 0.12, -0.37, 0.04), V(0.15, 0.16, 0.14), base, a)
      if iron {
        let exhaust = pivot("repulsor" + String(i), V(side * 0.12, -0.49, 0.04), a)
        cone(V(0, -0.12, 0), 0.083, 0.31, 0x7aeeff, exhaust).eulerAngles.z = F.pi
      }
      if kind == "spiderman" && i == 1 {
        let strand = pivot("silk", V(side * 0.12, -0.42, 0.04), a)
        rod(V(0, 0, 0), V(0.12, -0.57, 0), 0.012, 0xe1e5ef, strand)
      }
      let l = pivot("leg\(i)", V(side * 0.17, 0.57, 0))
      egg(V(0, -0.18, 0), V(0.14, 0.24, 0.14), trim, l)
      egg(V(0, -0.42, 0.055), V(0.145, 0.13, 0.19), base, l)
    }
  }
  func vehicle() {
    switch kind {
    case "car", "formula":
      let f = kind == "formula"
      let c = f ? 0xf28b29 : red
      egg(V(0, 0.47, 0), V(1.05, 0.26, 0.43), c)
      box(V(-0.14, 0.63, 0), V(0.85, 0.30, 0.62), c)
      egg(V(-0.12, 0.78, 0), V(0.28, 0.20, 0.255), f ? ink : 0x63b6bf)
      if f {
        box(V(0.91, 0.31, 0), V(0.26, 0.065, 1.13), ink)
        box(V(-0.84, 0.82, 0), V(0.34, 0.09, 1.03), c)
        for z: F in [-0.25, 0.25] { box(V(-0.82, 0.65, z), V(0.07, 0.34, 0.06), ink) }
      } else {
        box(V(0.87, 0.45, 0), V(0.22, 0.16, 0.73), ivory)
        for z: F in [-0.29, 0.29] { egg(V(0.91, 0.52, z), V(0.06, 0.085, 0.09), 0xffdb89) }
      }
      for i in 0..<4 {
        let side: F = i % 2 == 0 ? 1 : -1
        let w = pivot("wheel\(i)", V(i < 2 ? 0.65 : -0.66, 0.30, side * 0.46))
        egg(V(0, 0, 0), V(0.27, 0.27, 0.15), ink, w)
        egg(V(0, 0, side * 0.117), V(0.17, 0.17, 0.055), f ? 0x575f68 : ivory, w)
        for j in 0..<3 {
          box(V(0, 0, side * 0.172), V(0.026, 0.252, 0.014), f ? gold : 0x9f5049, w).eulerAngles.z =
            F(j) * F.pi / 3
        }
      }
    case "plane", "spaceship":
      let plane = kind == "plane"
      let c = plane ? gold : ivory
      egg(V(0, 0.81, 0), V(1.03, 0.29, 0.29), c)
      egg(V(0.13, 1.03, 0), V(0.40, 0.19, 0.21), plane ? 0x4e9da9 : 0xc27a32)
      for s: F in [-1, 1] {
        let wing = box(V(-0.03, 0.78, s * 0.50), V(0.45, 0.085, 0.89), plane ? gold : teal)
        wing.eulerAngles.y = s * (plane ? 0.11 : 0.58)
        egg(V(-0.74, 0.85, s * 0.24), V(0.23, 0.05, 0.28), plane ? blue : teal)
        if plane {
          egg(V(0.30, 0.48, s * 0.26), V(0.12, 0.12, 0.07), ink)
        } else {
          egg(V(-0.54, 0.77, s * 0.55), V(0.40, 0.135, 0.135), teal)
          let jet = pivot("jet\(s)", V(-0.91, 0.77, s * 0.55))
          egg(V(-0.12, 0, 0), V(0.21, 0.083, 0.083), 0x65ecfa, jet)
        }
      }
      egg(V(-0.75, 1.03, 0), V(0.19, 0.29, 0.063), plane ? blue : teal)
      if plane {
        let p = pivot("prop", V(0.99, 0.80, 0))
        egg(V(0, 0, 0), V(0.046, 0.51, 0.06), ink, p)
        egg(V(0.065, 0, 0), V(0.10, 0.105, 0.10), red, p)
      }
    case "ship":
      egg(V(0, 0.46, 0), V(1.07, 0.37, 0.48), teal)
      egg(V(0, 0.66, 0), V(1.05, 0.13, 0.48), 0xb86c3b)
      box(V(-0.06, 0.93, 0), V(0.73, 0.50, 0.56), ivory)
      box(V(-0.06, 1.20, 0), V(0.86, 0.09, 0.65), teal)
      for z: F in [-0.289, 0.289] {
        for x: F in [-0.29, -0.05, 0.19] { box(V(x, 1.00, z), V(0.15, 0.15, 0.025), blue) }
      }
      node(V(-0.52, 1.28, 0), SCNCylinder(radius: 0.13, height: 0.48), red)
      node(V(-0.52, 1.53, 0), SCNCylinder(radius: 0.15, height: 0.10), ink)
      rod(V(0.40, 0.74, 0), V(0.40, 1.71, 0), 0.027, gold)
      let flag = pivot("flag", V(0.4, 1.65, 0))
      box(V(-0.145, 0, 0), V(0.29, 0.14, 0.02), red, flag)
      for x: F in [-0.65, 0.03, 0.64] { egg(V(x, 0.52, 0.42), V(0.09, 0.105, 0.045), ink) }
    default:
      box(V(0, 1.02, 0), V(0.65, 0.7, 0.66), gold)
      let dish = pivot("dish", V(0, 1.36, 0))
      egg(V(0.08, 0.19, 0), V(0.36, 0.10, 0.36), ivory, dish).eulerAngles.z = -0.55
      rod(V(0.08, 0.15, 0), V(0.26, 0.45, 0), 0.024, ink, dish)
      egg(V(0.26, 0.45, 0), V(0.06, 0.06, 0.06), gold, dish)
      for s: F in [-1, 1] {
        rod(V(0, 1.0, 0), V(s * 0.65, 1.0, 0), 0.05, ivory)
        let panel = pivot("panel\(s)", V(s * 0.87, 1.0, 0))
        box(V(0, 0, 0), V(0.82, 0.54, 0.07), blue, panel)
        for i in -2...2 { box(V(F(i) * 0.154, 0, 0.042), V(0.017, 0.5, 0.01), 0x88acbc, panel) }
        box(V(0, 0, 0.043), V(0.79, 0.019, 0.01), 0x88acbc, panel)
      }
    }
  }
  func pose(_ mode: String, _ t: F) {
    let a = t * 2 * F.pi
    let s = sin(a)
    let c = cos(a)
    let lift = (1 - c) / 2
    let trick = mode == "trick"
    let idle = mode == "idle"
    let strength: F = idle ? 0.18 : 1
    root.eulerAngles = V(0, 0, 0)
    root.position = V(0, 0, 0)
    root.scale = V(1, 1, 1)
    func turn(_ name: String, _ x: F = 0, _ y: F = 0, _ z: F = 0) {
      parts[name]?.eulerAngles = V(x, y, z)
    }
    switch kind {
    case "meme", "corgi", "rabbit", "fox":
      let rabbit = kind == "rabbit"
      let fox = kind == "fox"
      for i in 0..<4 {
        let sign: F = (i == 0 || i == 3) ? 1 : -1
        turn("leg\(i)", 0, 0, (rabbit ? (i < 2 ? -1 : 1) : sign) * s * 0.52 * strength)
      }
      turn("head", 0.08 * c, 0.45 + 0.21 * s, -0.08 * s)
      turn("tail", 0, (kind == "corgi" ? 0.95 : 0.4) * sin(2 * a), 0.16 * c)
      turn("ear-1", 0, 0, (rabbit ? 0.23 : 0.08) * s)
      turn("ear1", 0, 0, -0.12 * s)
      if kind == "meme" {
        root.position.y = trick ? 0.53 * lift : 0.04 * abs(s) * strength
        root.eulerAngles.z = (trick ? 0.33 : 0.04) * s
      }
      if kind == "corgi" {
        root.eulerAngles.y = trick ? a : 0.11 * s
        root.position.y = 0.08 * abs(s) * strength
      }
      if rabbit {
        root.position.y = (trick ? 0.42 : 0.19) * abs(s) * strength
        root.eulerAngles.z = 0.18 * s * strength
      }
      if fox {
        root.scale.y = 1 - (trick ? 0.26 : 0.07) * lift
        root.eulerAngles.y = (trick ? 0.95 : 0.18) * s
      }
      if mode == "look" { turn("head", -0.36 * c, 0.45 + 0.56 * s) }
    case "groot", "ironman", "spiderman":
      for i in 0..<2 {
        let sign: F = i == 0 ? -1 : 1
        var arm = sign * (0.22 + 0.15 * s)
        var leg = sign * 0.3 * s * strength
        if kind == "groot" {
          arm = sign * (0.4 + (trick ? 1.35 : 0.38) * lift)
          root.eulerAngles.z = 0.22 * s * strength
        }
        if kind == "ironman" {
          arm = sign * (0.36 + 0.35 * lift)
          leg *= 0.5
          root.eulerAngles.x = (trick ? 0.74 : 0.16) * lift
          root.position.y = (trick ? 0.37 : 0.095) * lift
        }
        if kind == "spiderman" {
          arm = sign * (i == 0 ? 0.5 : 2.52) * strength
          root.eulerAngles.z = (trick ? 0.59 : 0.34) * s * strength
          leg += sign * 0.37 * lift
        }
        turn("arm\(i)", sign * s * 0.24, 0, arm)
        turn("leg\(i)", leg, 0, sign * 0.13 * lift)
      }
      turn("head", 0.09 * c, 0.28 * s)
      parts["silk"]?.isHidden = !trick
      for i in 0..<2 { parts["repulsor" + String(i)]?.scale.y = 0.4 + (trick ? 2.4 : 0.6) * lift }
    case "car", "formula":
      for i in 0..<4 { turn("wheel\(i)", 0, i < 2 ? 0.18 * s : 0, idle ? 0 : -a * 2) }
      root.eulerAngles.y = (trick ? (kind == "car" ? 0.95 : 2.65) : 0.13) * s * strength
      root.eulerAngles.x = (kind == "car" ? 0.14 : 0.07) * s * strength
    case "plane":
      turn("prop", 3 * a)
      root.eulerAngles = V(trick ? a : 0.28 * s * strength, 0.22 * s, 0.14 * s)
    case "spaceship":
      root.eulerAngles = V((trick ? 0.91 : 0.35) * s, 0.37 * s, (trick ? 0.56 : 0.12) * s)
      let size: F = 1 + (trick ? 0.22 : 0.07) * s
      root.scale = V(size, size, size)
      for key in ["jet-1.0", "jet1.0"] { parts[key]?.scale.x = 0.85 + (trick ? 1.55 : 0.55) * lift }
    case "ship":
      root.eulerAngles = V((trick ? 0.42 : 0.16) * s, 0.18 * s, (trick ? 0.24 : 0.09) * c)
      root.position.y = 0.11 * lift
      turn("flag", 0, 0.51 * sin(2 * a))
    default:
      root.eulerAngles = V(0.12 * c, trick ? a : 0.32 * s, 0.15 * s)
      turn("dish", 0.12 * c, 1.5 * s)
      for key in ["panel-1.0", "panel1.0"] { turn(key, 0.55 * c) }
    }
    // Rotate about the hull, not the ground under the wing.
    if kind == "plane" || kind == "spaceship" {
      let middle = root.convertPosition(V(0, 0.81, 0), to: nil)
      root.position = V(-middle.x, 0.81 - middle.y, -middle.z)
    }
  }
}

let folder = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(
  "Art")
let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice()!, options: nil)
let scene = SCNScene()
let camera = SCNNode()
camera.camera = SCNCamera()
camera.camera!.usesOrthographicProjection = true
camera.camera!.orthographicScale = 1.65
camera.position = V(3, 3, 8)
camera.look(at: V(0, 1, 0))
scene.rootNode.addChildNode(camera)
func light(_ type: SCNLight.LightType, _ power: F, _ pos: V) {
  let n = SCNNode()
  n.light = SCNLight()
  n.light!.type = type
  n.light!.intensity = power
  n.position = pos
  n.look(at: V(0, 1, 0))
  scene.rootNode.addChildNode(n)
}
light(.ambient, 460, V(0, 4, 0))
light(.directional, 850, V(-3, 6, 5))
light(.directional, 350, V(4, 4, -4))
renderer.scene = scene
renderer.pointOfView = camera
let w = 192
let h = 208
func save(_ cg: CGImage, _ name: String) throws {
  try NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!.write(
    to: folder.appendingPathComponent(name + ".png"))
}
for kind in (CommandLine.arguments.count > 1 ? Array(CommandLine.arguments.dropFirst()) : all) {
  camera.camera!.orthographicScale =
    ["spaceship": 2.15, "spiderman": 2.0, "rabbit": 1.83, "meme": 1.85][kind] ?? 1.65
  let toy = Toy(kind)
  scene.rootNode.addChildNode(toy.root)
  for (mode, count) in [("idle", 8), ("travel", 16), ("trick", 24), ("look", 16)]
  where mode != "look" || kind == "meme" {
    let ctx = CGContext(
      data: nil, width: w * count, height: h, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    for i in 0..<count {
      try autoreleasepool {
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0
        toy.pose(mode, F(i) / F(count))
        SCNTransaction.commit()
        SCNTransaction.flush()
        let snap = renderer.snapshot(
          atTime: 0, with: CGSize(width: w, height: h), antialiasingMode: .multisampling4X)
        let frame = snap.cgImage(forProposedRect: nil, context: nil, hints: nil)!
        ctx.draw(frame, in: CGRect(x: i * w, y: 0, width: w, height: h))
        if i == 0 && mode == "idle" { try save(frame, "toy3d-" + kind + "-portrait") }
      }
    }
    try save(ctx.makeImage()!, "toy3d-" + kind + "-" + mode)
  }
  toy.root.removeFromParentNode()
}
