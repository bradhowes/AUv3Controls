// Copyright © 2025, 2026 Brad Howes. All rights reserved.

import ComposableArchitecture
import SwiftUI

extension View {

  @ViewBuilder
  public func knobValueEditor(
    theme: Theme,
    title: String,
    store: StoreOf<KnobFeature>,
  ) -> some View {
#if os(macOS)
    modifier(NativeValueEditor(theme: theme, title: title, store: store))
#endif
#if os(iOS)
    modifier(CustomValueEditor(theme: theme, title: title, store: store))
#endif
  }
}
