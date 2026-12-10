// Copyright © 2025 Brad Howes. All rights reserved.

import ComposableArchitecture
import SwiftUI

extension View {

  @ViewBuilder
  public func knobValueEditor(
    theme: Theme,
    title: String,
    store: StoreOf<KnobFeature>,
    editedValue: Binding<String>
  ) -> some View {
#if os(macOS)
    modifier(NativeValueEditor(theme: theme, title: title, store: store, editedValue: editedValue))
#endif
#if os(iOS)
    modifier(CustomValueEditor(theme: theme, title: title, store: store, editedValue: editedValue))
#endif
  }
}
