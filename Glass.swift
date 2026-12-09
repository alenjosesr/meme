import AppKit
import SwiftUI

// 2.1: Liquid Glass. My Companion looks out through meme's window seat: the painting fills
// the window and every panel floats over it as glass. On macOS 26 these helpers use the
// system's Liquid Glass; on macOS 13–15 they fall back to a frosted material with a lit edge.

extension View {
  /// A glass panel in a rounded rectangle.
  func glass(cornerRadius: CGFloat = 20, tint: Color? = nil, interactive: Bool = false) -> some View {
    glass(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), tint: tint, interactive: interactive)
  }

  /// A glass panel in any shape.
  @ViewBuilder
  func glass<S: Shape>(in shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
    if #available(macOS 26.0, *) {
      glassEffect(Glass.regular.tint(tint).interactive(interactive), in: shape)
    } else {
      background(tint.map { AnyShapeStyle($0.opacity(0.22)) } ?? AnyShapeStyle(Color.clear), in: shape)
        .background(.ultraThinMaterial, in: shape)
        .overlay(
          shape.stroke(
            LinearGradient(
              colors: [.white.opacity(0.65), .white.opacity(0.12)], startPoint: .top, endPoint: .bottom),
            lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
    }
  }

  /// Clear glass that bends the scene behind it, for the focus timer's lens.
  @ViewBuilder
  func lens() -> some View {
    if #available(macOS 26.0, *) {
      glassEffect(.clear, in: Circle())
    } else {
      background(.thinMaterial.opacity(0.75), in: Circle())
        .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.22), radius: 24, y: 12)
    }
  }

  /// Lets a Form's own background go so the window seat shows through.
  func seeThrough() -> some View { scrollContentBackground(.hidden) }
}

/// Groups glass so neighbouring pieces blend together as they move (macOS 26).
struct GlassGroup<Content: View>: View {
  var spacing: CGFloat = 6
  @ViewBuilder var content: Content
  var body: some View {
    if #available(macOS 26.0, *) {
      GlassEffectContainer(spacing: spacing) { content }
    } else {
      content
    }
  }
}

/// The window seat, blurred, behind every page. In Dark Mode it's evening outside.
struct Backdrop: View {
  let landscape: NSImage
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    Color.clear
      .overlay {
        Image(nsImage: landscape).resizable().scaledToFill()
          .blur(radius: 38, opaque: true)
          .saturation(1.25)
          .brightness(scheme == .dark ? -0.34 : 0.02)
      }
      .clipped()
      .ignoresSafeArea()
      .accessibilityHidden(true)
      .extendsUnderSidebar()
  }
}

/// The same painting, sharp, for the scene at the top of a page. `alignment` picks which part shows.
struct Scenery: View {
  let landscape: NSImage
  var alignment: Alignment = .bottom
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    GeometryReader { g in
      Image(nsImage: landscape).resizable().scaledToFill()
        .frame(width: g.size.width, height: g.size.height, alignment: alignment)
        .clipped()
        .brightness(scheme == .dark ? -0.22 : 0)
    }
    .accessibilityHidden(true)
  }
}

/// A speech bubble from the companion.
struct SpeechBubble: View {
  let text: String
  var body: some View {
    Text(text)
      .font(.system(.body, design: .rounded).weight(.semibold))
      .fixedSize(horizontal: false, vertical: true)
      .padding(.horizontal, 15).padding(.vertical, 10)
      .glass(cornerRadius: 18)
  }
}

extension View {
  /// On macOS 26 the backdrop mirrors itself under the floating sidebar.
  @ViewBuilder
  fileprivate func extendsUnderSidebar() -> some View {
    if #available(macOS 26.0, *) { backgroundExtensionEffect() } else { self }
  }
}
