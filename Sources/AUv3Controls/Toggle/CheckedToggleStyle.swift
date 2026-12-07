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
        Image(systemName: configuration.isOn ? theme.toggleOnIndicatorSystemName : theme.toggleOffIndicatorSystemName)
          .font(theme.toggleIndicatorFont)
          .foregroundStyle(theme.controlForegroundColor)
          // Decorative only -- the Toggle already reports its on/off state to assistive technologies.
          .accessibilityHidden(true)
          .animation(.smooth, value: configuration.isOn)
        configuration.label
          .font(theme.labelFont)
          .fontWeight(theme.labelWeight)
          .foregroundStyle(theme.textColor)
          .animation(.smooth, value: configuration.isOn)
      }
    }
    .buttonStyle(.borderless)
  }
}

extension ToggleStyle where Self == CheckedToggleStyle {
  /// Toggle style that shows a themed indicator image before the label. Uses the `auv3ControlsTheme` environment value.
  static public var checked: CheckedToggleStyle { .init() }
}
