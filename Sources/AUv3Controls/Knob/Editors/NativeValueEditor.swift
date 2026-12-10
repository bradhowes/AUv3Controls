#if os(macOS)

import Combine
import ComposableArchitecture
import Sharing
import SwiftUI

/**
 Presents a native SwiftUI alert with a TextField to edit the value of a KnobFeature.
 */
struct NativeValueEditor: ViewModifier {
  private let theme: Theme
  private let title: String
  private let store: StoreOf<KnobFeature>
  @Binding private var editedValue: String
  @State private var error: String = ""
  @FocusState private var focusState: Bool

  init(
    theme: Theme,
    title: String,
    store: StoreOf<KnobFeature>,
    editedValue: Binding<String>
  ) {
    self.theme = theme
    self.title = title
    self.store = store
    self._editedValue = editedValue
  }

  func body(content: Content) -> some View {
    content
      .sheet(isPresented: Binding(
        get: { store.valueEditorInfo != nil },
        set: { _ in }
      )) {
        VStack(spacing: 16) {
          if let valueEditorInfo = store.valueEditorInfo {
            Text(title)
              .foregroundStyle(theme.colors.text)
            TextField("New Value", text: $editedValue)
              .focused($focusState)
              .numericValueEditing(value: $editedValue, error: $error, valueEditorInfo: valueEditorInfo)
              .font(.body)
              .onSubmit { dismiss(accepted: true) }
            HStack(spacing: 32) {
              Button {
                dismiss(accepted: true)
              } label: {
                Text("OK")
              }
              .themedButton(theme, tag: .editorOKButtonColor)
              Button(role: .cancel) {
                dismiss(accepted: false)
              } label: {
                Text("Cancel")
              }
              .themedButton(theme, tag: .editorCancelButtonColor)
            }
          }
        }
        .padding(16)
        .frame(maxWidth: 200)
        .onAppear {
          focusState = true
        }
      }
  }

  private func dismiss(accepted: Bool) {
    store.send(.editorDismissed(accepted ? editedValue : nil))
  }
}

// Derived from https://stackoverflow.com/a/58423631/629836

extension View {
  func themedButton(_ theme: Theme, tag: Theme.ColorTag) -> some View {
    self.buttonStyle(ThemedButtonStyle(theme: theme, tag: tag))
  }
}

struct ThemedButtonStyle: ButtonStyle {
  let theme: Theme
  let tag: Theme.ColorTag
  let backgroundColor: Color = .white.mix(with: .black, by: 0.7)
  let pressedColor: Color = .white.mix(with: .black, by: 0.5)

  func makeBody(configuration: Self.Configuration) -> some View {
    configuration.label
      .font(.headline)
      .padding(10)
      .foregroundColor(theme.colors.color(for: tag))
      .background(configuration.isPressed ? pressedColor : backgroundColor)
      .cornerRadius(5)
  }
}

#endif
