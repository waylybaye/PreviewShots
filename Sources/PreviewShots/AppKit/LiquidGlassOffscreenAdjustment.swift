//
//  LiquidGlassOffscreenAdjustment.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(macOS)
import AppKit

/// Adjusts macOS 26 Liquid Glass so an offscreen `render(in:)` snapshot stays readable.
///
/// Glass samples the pixels beneath it in real time. Offscreen there is nothing to sample,
/// so it degrades into an opaque white highlight that covers the sidebar, in light and dark
/// alike. The only fix is to hide it and paint a card background instead.
/// `NSBlurryAlleywayView`, the shadow between the sidebar and the window edge, is hidden
/// too: it blends with the window through a `compositingFilter` and renders as solid black.
///
/// Window server captures must not use this: there the glass layer is what presents the
/// sidebar content (through its `CAPortalLayer`), so hiding it hides the content.
///
/// The view classes are private AppKit names with no public alternative. If they change,
/// the glass keeps its default look; nothing crashes.
@MainActor
enum LiquidGlassOffscreenAdjustment {
  /// Applies the adjustment under `view`.
  /// - Returns: A closure that restores everything it changed.
  static func apply(in view: NSView) -> () -> Void {
    var containers: [NSView] = []
    collectGlassContainers(view, into: &containers)
    guard !containers.isEmpty else {
      return {}
    }

    var hiddenLayers: [CALayer] = []
    collectAlleywayLayers(view, into: &hiddenLayers)
    hiddenLayers.append(contentsOf: containers.flatMap(glassOverlayLayers(in:)))

    // Only solid card containers get a background. The glass host that spans the whole
    // toolbar only loses its overlay; a background there would tint the entire title bar.
    let cardContainers = containers.filter { className(of: $0).contains("GlassEffectView") }
    let previouslyHidden = hiddenLayers.map(\.isHidden)
    hiddenLayers.forEach { $0.isHidden = true }

    let restyled: [(layer: CALayer, background: CGColor?, radius: CGFloat)] = cardContainers.compactMap { container in
      guard let layer = container.layer else {
        return nil
      }
      let original = (layer, layer.backgroundColor, layer.cornerRadius)
      container.effectiveAppearance.performAsCurrentDrawingAppearance {
        layer.backgroundColor = NSColor.controlBackgroundColor.cgColor
      }
      layer.cornerRadius = cornerRadius(forHeight: container.bounds.height)
      return original
    }

    // The snapshot renders the presentation layer tree; commit model changes first.
    CATransaction.flush()

    return {
      for (layer, wasHidden) in zip(hiddenLayers, previouslyHidden) {
        layer.isHidden = wasHidden
      }
      for (layer, background, radius) in restyled {
        layer.backgroundColor = background
        layer.cornerRadius = radius
      }
      CATransaction.flush()
    }
  }

  /// The system does not expose the real radius; these match what macOS 26 draws.
  /// Short controls such as toolbar search fields are capsules, large panels use 10 pt.
  private static func cornerRadius(forHeight height: CGFloat) -> CGFloat {
    height <= 44 ? height / 2 : 10
  }

  /// Glass containers share one structure: content plus an `_NSCoreHostingView` glass host
  /// on top. They are the sidebar card `NSContainerConcentricGlassEffectView`, toolbar
  /// controls `NSGlassEffectView`, and `NSGlassContainerView` behind the whole toolbar.
  private static func collectGlassContainers(_ view: NSView, into result: inout [NSView]) {
    let name = className(of: view)
    if name.contains("GlassEffectView") || name.contains("GlassContainerView") {
      // Keep descending: the toolbar host contains each control's own container.
      result.append(view)
    }
    for subview in view.subviews {
      collectGlassContainers(subview, into: &result)
    }
  }

  /// The glass host layered over a container's content.
  private static func glassOverlayLayers(in container: NSView) -> [CALayer] {
    container.subviews
      .filter { className(of: $0).contains("_NSCoreHostingView") }
      .compactMap(\.layer)
  }

  /// The shadow between the sidebar and the window edge.
  private static func collectAlleywayLayers(_ view: NSView, into result: inout [CALayer]) {
    if className(of: view).contains("NSBlurryAlleywayView") {
      if let layer = view.layer {
        result.append(layer)
      }
      return
    }
    for subview in view.subviews {
      collectAlleywayLayers(subview, into: &result)
    }
  }

  private static func className(of view: NSView) -> String {
    String(describing: type(of: view))
  }
}
#endif
