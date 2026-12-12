// Copyright © 2025 Brad Howes. All rights reserved.

import SwiftUI

/**
 A custom toggle style that shows an image and the label. Pretty much taken from comment block for ToggleStyle but
 with theme additions.
 */
public struct CheckedToggleStyle: ToggleStyle {

  @Environment(\.auv3ControlsTheme) private var theme

  public func makeBody(configuration: Configuration) -> some View {
    Button {
      configuration.isOn.toggle()
    } label: {
      HStack(spacing: 4) {
        Image(systemName: configuration.isOn ? theme.toggle.onIndicatorSystemName : theme.toggle.offIndicatorSystemName)
          .font(theme.toggle.indicatorFont)
          .foregroundStyle(theme.colors.controlForeground)
          // Decorative only -- the on/off state is reported via the accessibility value below.
          .accessibilityHidden(true)
          .animation(.smooth, value: configuration.isOn)
        configuration.label
          .font(theme.fonts.label)
          .fontWeight(theme.fonts.labelWeight)
          .foregroundStyle(theme.colors.text)
          .animation(.smooth, value: configuration.isOn)
      }
    }
    .buttonStyle(.borderless)
    // The style renders a Button, so explicitly report toggle semantics and the current state to assistive technologies.
    .accessibilityAddTraits(.isToggle)
    .accessibilityValue(configuration.isOn ? "On" : "Off")
  }
}

extension ToggleStyle where Self == CheckedToggleStyle {
  /// Toggle style that shows a themed indicator image before the label. Uses the `auv3ControlsTheme` environment value.
  static public var checked: CheckedToggleStyle { .init() }
}
