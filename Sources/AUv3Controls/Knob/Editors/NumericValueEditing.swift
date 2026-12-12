import ComposableArchitecture
import Sharing
import SwiftUI

/**
 Modifier for TextField views that provides for value filtering. If a change to the TextField value fails to pass the filter,
 the old value is restored. Also picks a reasonable keyboard type to apply.
 */
public struct NumericValueEditing: ViewModifier {
  private let store: StoreOf<KnobFeature>
  @Binding private var value: String
  @Binding private var error: String

  public init(store: StoreOf<KnobFeature>, value: Binding<String>, error: Binding<String>) {
    self.store = store
    self._value = value
    self._error = error
  }

  public func body(content: Content) -> some View {
    content
#if os(iOS)
      .keyboardType(.numbersAndPunctuation)
#endif
      .onChange(of: value) { oldValue, newValue in
        value = Self.validate(
          valueEditorInfo: store.valueEditorInfo,
          oldValue: oldValue,
          newValue: newValue,
          error: &error
        )
      }
  }

  static func validate(
    valueEditorInfo: ValueEditorInfo?,
    oldValue: String,
    newValue: String,
    error: inout String
  ) -> String {
    guard let valueEditorInfo else { return newValue }
    if !valueEditorInfo.changeIsValid(newValue) {
      return oldValue
    } else {
      error = switch valueEditorInfo.validated(newValue) {
      case .none: ""
      case .tooSmall: "Too small"
      case .tooLarge: "Too large"
      }
    }
    return newValue
  }
}

extension View {
  public func numericValueEditing(
    store: StoreOf<KnobFeature>,
    value: Binding<String>,
    error: Binding<String>
  ) -> some View {
    modifier(NumericValueEditing(store: store, value: value, error: error))
  }
}
