import AUv3Controls
import SwiftUI

@main
struct AUv3Controls_DemoApp: App {
  let disableAnimations: Bool

  init() {
    let arguments = ProcessInfo.processInfo.arguments
    // UI tests disable animations for deterministic snapshots, unless "ANIMATIONS" asks to keep them.
    if arguments.contains("UITEST") && !arguments.contains("ANIMATIONS") {
#if canImport(UIKit)
      UIView.setAnimationsEnabled(false)
#endif
      self.disableAnimations = true
    } else {
      self.disableAnimations = false
    }
  }

  var body: some Scene {
    WindowGroup {
      TabView {
        DualityView(disableAnimations: disableAnimations)
          .padding()
          .tabItem {
            Label("Duality", systemImage: "1.circle")
          }
          .tag(1)
        EnvelopeViews(disableAnimations: disableAnimations)
          .padding()
          .tabItem {
            Label("Envelopes", systemImage: "1.circle")
          }
          .tag(2)
      }
    }
  }
}
