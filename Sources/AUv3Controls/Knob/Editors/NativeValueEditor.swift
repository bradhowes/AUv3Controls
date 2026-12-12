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
  @State private var text: String = ""

  init(
    theme: Theme,
    title: String,
    store: StoreOf<KnobFeature>,
  ) {
    self.theme = theme
    self.title = title
    self.store = store
  }

  func body(content: Content) -> some View {
    content
      .sheet(isPresented: Binding(
        get: { store.valueEditorInfo != nil },
        set: { _ in }
      )) {
        if let valueEditorInfo = store.valueEditorInfo {
          EditorContent(
            theme: theme,
            store: store,
            title: title,
            text: $text,
            valueEditorInfo: valueEditorInfo,
            dismissAction: { accepted in
              store.send(.editorDismissed(accepted ? text : nil))
            }
          )
          .padding(16)
          .frame(maxWidth: 300)
        }
      }
  }

  private func dismiss(accepted: Bool) {
    store.send(.editorDismissed(accepted ? text : nil))
  }
}

struct EditorContent: View {
  private let theme: Theme
  private let store: StoreOf<KnobFeature>
  private let title: String
  private let valueEditorInfo: ValueEditorInfo
  private let dismissAction: ((Bool) -> Void)?

  @Binding private var text: String
  @FocusState private var isFocused
  @State private var error: String = ""
  @State private var selection: TextSelection?
  @State private var hasSelectedInitialValue = false

  init(
    theme: Theme,
    store: StoreOf<KnobFeature>,
    title: String,
    text: Binding<String>,
    valueEditorInfo: ValueEditorInfo,
    dismissAction: ((Bool) -> Void)?
  ) {
    self.theme = theme
    self.store = store
    self.title = title
    self._text = text
    self.valueEditorInfo = valueEditorInfo
    self.dismissAction = dismissAction
  }

  var body: some View {
    VStack(spacing: 16) {
      Text(title)
        .foregroundStyle(theme.colors.text)
      TextField("New Value", text: $text, selection: $selection)
        .focused($isFocused)
        .valueEditorAccessibility(
          displayName: store.displayName,
          minimumValue: valueEditorInfo.formattedMinimumValue,
          maximumValue: valueEditorInfo.formattedMaximumValue,
          error: error
        )
        .font(.body)
        .numericValueEditing(store: store, value: $text, error: $error)
        .foregroundStyle(theme.colors.text)
        .padding(4)
        .onSubmit { dismissAction?(true) }
        // The focused field editor consumes the first Escape press, so handle it here to dismiss immediately.
        .onKeyPress(.escape) {
          dismissAction?(false)
          return .handled
        }
      HStack {
        Text("Min: \(valueEditorInfo.formattedMinimumValue)")
        Spacer()
        Text(error)
          .foregroundStyle(Color.red)
          .fontWeight(.bold)
          // Errors are announced when they change, so skip the empty placeholder when navigating.
          .accessibilityHidden(error.isEmpty)
        Spacer()
        Text("Max: \(valueEditorInfo.formattedMaximumValue)")
      }
      .font(.callout)
      HStack(spacing: 32) {
        Button {
          dismissAction?(true)
        } label: {
          Text("OK")
        }
        .themedButton(theme, tag: .text)
        Button(role: .cancel) {
          dismissAction?(false)
        } label: {
          Text("Cancel")
        }
        .themedButton(theme, tag: .editorCancelButton)
        .keyboardShortcut(.cancelAction)
      }
    }
    .onAppear {
      text = valueEditorInfo.value
      isFocused = true
    }
    .onChange(of: isFocused) { _, focused in
      guard focused, !hasSelectedInitialValue else { return }
      hasSelectedInitialValue = true
      selection = TextSelection(range: text.startIndex..<text.endIndex)
    }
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
