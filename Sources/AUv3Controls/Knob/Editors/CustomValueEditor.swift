#if os(iOS)

import ComposableArchitecture
import CustomAlert
import SwiftUI

/**
 Presents a custom SwiftUI alert-like modal view with a TextField to edit the value of a KnobFeature.
 */
struct CustomValueEditor: ViewModifier {
  private let theme: Theme
  private let title: String
  private let store: StoreOf<KnobFeature>
  @State private var text: String = ""

  private var alertConfig: CustomAlertConfiguration {
    var config: CustomAlertConfiguration
    if #available(iOS 26, *) {
      config = .liquidGlass
    } else {
      config = .classic
    }
    config = config.alert { $0.titleColor(.gray) }
    if theme.disableAnimations {
      config = config.animateTransition(false)
      config = config.transition(.identity)
    }
    return config
  }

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
      .customAlert(
        Text(title)
          .font(.headline)
          .foregroundStyle(theme.colors.text),
        isPresented: Binding(get: { store.valueEditorInfo != nil }, set: { _ in }),
        content: {
          EditorContent(
            theme: theme,
            store: store,
            text: $text
          )
        },
        actions: {
          MultiButton {
            Button {
              store.send(.editorDismissed(text))
            } label: {
              Text("OK")
                .fontWeight(.bold)
                .foregroundStyle(theme.colors.text)
            }
            Button(role: .cancel) {
              store.send(.editorDismissed(nil))
            } label: {
              Text("Cancel")
            }
          }
        }
      )
      .configureCustomAlert(alertConfig)
      .onChange(of: store.valueEditorInfo) { _, newValue in
        if let newValue {
          text = newValue.value
        }
      }
  }
}

/**
 Custom view that contains the TextField -- necessary to get field focusing to work properly.

 The alert is hosted in its own window, so changes to state held by `CustomValueEditor` are not guaranteed to cause
 this view to update (this is the case when running inside an AUv3 extension). The text being edited is therefore held
 */
struct EditorContent: View {
  private let theme: Theme
  private let store: StoreOf<KnobFeature>
  @Binding private var text: String
  @State private var error: String = ""
  @State private var selection: TextSelection? = nil
  @State private var hasSelectedInitialValue: Bool = false
  @FocusState private var isFocused: Bool
  private var minimumValue: String { store.valueEditorInfo?.formattedMinimumValue ?? "" }
  private var maximumValue: String { store.valueEditorInfo?.formattedMaximumValue ?? "" }

  init(
    theme: Theme,
    store: StoreOf<KnobFeature>,
    text: Binding<String>
  ) {
    self.theme = theme
    self.store = store
    self._text = text
  }

  var body: some View {
    HStack {
      Text("Min: \(minimumValue)")
      Spacer()
      Text(error)
        .foregroundStyle(Color.red)
        .fontWeight(.bold)
        // Errors are announced when they change (see below), so skip the empty placeholder when navigating.
        .accessibilityHidden(error.isEmpty)
      Spacer()
      Text("Max: \(maximumValue)")
    }
    .font(.callout)
    TextField("New Value", text: $text, selection: $selection)
      .clearButton(text: $text, offset: 8)
      .focused($isFocused)
      .valueEditorAccessibility(
        displayName: store.displayName,
        minimumValue: minimumValue,
        maximumValue: maximumValue,
        error: error
      )
      .numericValueEditing(store: store, value: $text, error: $error)
      .font(.body)
      .foregroundColor(theme.colors.text)
      .padding(4)
      .background {
        RoundedRectangle(cornerRadius: 8)
          .fill(Color(uiColor: .systemBackground))
      }
      .onSubmit {
        store.send(.editorDismissed(text))
      }
      .onAppear {
        isFocused = true
      }
      .onChange(of: isFocused) { _, focused in
        guard focused, !hasSelectedInitialValue else { return }
        hasSelectedInitialValue = true
        selection = TextSelection(range: text.startIndex..<text.endIndex)
      }
  }
}

#endif

