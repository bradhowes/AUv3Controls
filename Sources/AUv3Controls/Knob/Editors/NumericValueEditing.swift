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

  static nonisolated func validate(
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

/**
 Accessibility support for the value editor TextField. Gives the field a descriptive label and hint, moves VoiceOver
 focus to it when the editor appears so that a new value can be typed immediately, and announces validation errors as
 they occur. Submitting (Return) accepts the value, as does the editor's OK button.
 */
struct ValueEditorAccessibility: ViewModifier {
  let displayName: String
  let minimumValue: String
  let maximumValue: String
  let error: String
  @AccessibilityFocusState private var isAccessibilityFocused: Bool

  func body(content: Content) -> some View {
    content
      .accessibilityLabel("New value for \(displayName)")
      .accessibilityHint("Enter a value from \(minimumValue) to \(maximumValue), then press Return to accept.")
      .accessibilityFocused($isAccessibilityFocused)
      .task {
        // Give the presentation a moment to settle before moving VoiceOver focus into it.
        try? await Task.sleep(for: .milliseconds(250))
        isAccessibilityFocused = true
      }
      .onChange(of: error) { _, newValue in
        if !newValue.isEmpty {
          AccessibilityNotification.Announcement(newValue).post()
        }
      }
  }
}

extension View {
  func valueEditorAccessibility(
    displayName: String,
    minimumValue: String,
    maximumValue: String,
    error: String
  ) -> some View {
    modifier(ValueEditorAccessibility(
      displayName: displayName,
      minimumValue: minimumValue,
      maximumValue: maximumValue,
      error: error
    ))
  }

  public func numericValueEditing(
    store: StoreOf<KnobFeature>,
    value: Binding<String>,
    error: Binding<String>
  ) -> some View {
    modifier(NumericValueEditing(store: store, value: value, error: error))
  }
}
