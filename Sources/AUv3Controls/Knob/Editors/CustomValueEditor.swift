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
  @Binding private var editedValue: String

  private var alertConfig: CustomAlertConfiguration {
    var config: CustomAlertConfiguration
    if #available(iOS 26, *) {
      config = .liquidGlass
    } else {
      config = .classic
    }
    config = config.alert { $0.titleColor(.gray) }
    return config
  }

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
      .customAlert(
        {
          Text(title)
            .font(.headline)
            .foregroundStyle(theme.colors.text)
        }(),
        isPresented: Binding(
          get: { store.valueEditorInfo != nil },
          set: { _ in }
        ),
        content: {
          // NOTE: this can be called multiple times
          if let valueEditorInfo = store.valueEditorInfo {
            let _ = print("customAlert - \(String(describing: store.valueEditorInfo))")
            EditorContent(
              text: $editedValue,
              valueEditorInfo: valueEditorInfo,
              theme: theme,
              dismissAction: { accepted in
                if accepted {
                  store.send(.editorDismissed(editedValue))
                } else {
                  store.send(.editorDismissed(nil))
                }
              }
            )
          }
        },
        actions: {
          MultiButton {
            Button {
              store.send(.editorDismissed(editedValue))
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
  }

  private func dismiss(accepted: Bool) {
    // Communicate the change to the knob -- the knob is responsible for setting the shared value to nil.
    // $valueEditorInfo.withLock { $0?.action = .dismissed(accepted ? editBuffer.text : nil) }
  }
}

/**
 Holds the text being edited so that it is available to the OK button in the alert actions. This is deliberately a
 plain (non-observable) reference type: changes made while typing must not cause `CustomValueEditor` to update, since
 that rebuilds the alert content and disrupts the TextField while the user is typing.
 */
@MainActor
final class EditBuffer {
  var text: String = ""
}

/**
 Custom view that contains the TextField -- necessary to get field focusing to work properly.

 The alert is hosted in its own window, so changes to state held by `CustomValueEditor` are not guaranteed to cause
 this view to update (this is the case when running inside an AUv3 extension). The text being edited is therefore held
 here, set to the current value when the view appears, and copied to `editBuffer` as it changes.
 */
struct EditorContent: View {
  private let valueEditorInfo: ValueEditorInfo
  private let theme: Theme
  private let dismissAction: ((Bool) -> Void)?
  @Binding private var text: String
  @FocusState private var isFocused
  @State private var error: String

  init(
    text: Binding<String>,
    valueEditorInfo: ValueEditorInfo,
    theme: Theme,
    dismissAction: ((Bool) -> Void)?
  ) {
    self._text = text
    self.valueEditorInfo = valueEditorInfo
    self.theme = theme
    self.dismissAction = dismissAction
    self.error = ""
  }

  var body: some View {
    HStack {
      Text("Min: \(valueEditorInfo.formattedMinimumValue)")
      Spacer()
      Text(error)
        .foregroundStyle(Color.red)
        .fontWeight(.bold)
      Spacer()
      Text("Max: \(valueEditorInfo.formattedMaximumValue)")
    }
    .font(.callout)
    TextField("New Value", text: $text)
      .clearButton(text: $text, offset: 8)
      .focused($isFocused)
      .numericValueEditing(value: $text, error: $error, valueEditorInfo: valueEditorInfo)
      // .font(.body)
      .foregroundColor(theme.colors.text)
      .padding(4)
      .background {
        RoundedRectangle(cornerRadius: 8)
          .fill(Color(uiColor: .systemBackground))
      }
      .onSubmit { dismissAction?(true) }
      .onAppear {
        // text = valueEditorInfo.value
        isFocused = true
        text = valueEditorInfo.value
      }
  }
}

#endif

