import Sharing
import SwiftUI

/**
 Modifier for TextField views that provides for value filtering. If a change to the TextField value fails to pass the filter,
 the old value is restored. Also picks a reasonable keyboard type to apply.
 */
public struct NumericValueEditing: ViewModifier {

  @Binding private var value: String
  @Binding private var error: String

  private let valueEditorInfo: ValueEditorInfo
#if os(iOS)
  private let keyboardType: UIKeyboardType
#endif

  public init(value: Binding<String>, error: Binding<String>, valueEditorInfo: ValueEditorInfo) {
    self._value = value
    self._error = error
    self.valueEditorInfo = valueEditorInfo

#if os(iOS)
    self.keyboardType = switch (valueEditorInfo.decimalAllowed, valueEditorInfo.signAllowed) {
    case (.none, .none): .numberPad
    case (.allowed, .none): .decimalPad
    default: .numbersAndPunctuation
    }
#endif
  }

  public func body(content: Content) -> some View {
    content
#if os(iOS)
      .keyboardType(keyboardType)
#endif
      .onChange(of: value) { oldValue, newValue in
        if !valueEditorInfo.changeIsValid(newValue) {
          value = oldValue
        } else {
          error = switch valueEditorInfo.validated(newValue) {
          case .none: ""
          case .tooSmall: "Too small"
          case .tooLarge: "Too large"
          }
        }
      }
  }
}

extension View {
  public func numericValueEditing(
    value: Binding<String>,
    error: Binding<String>,
    valueEditorInfo: ValueEditorInfo
  ) -> some View {
    modifier(NumericValueEditing(value: value, error: error, valueEditorInfo: valueEditorInfo))
  }
}
