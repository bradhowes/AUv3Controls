#if os(iOS)

import ComposableArchitecture
import CustomAlert
import SwiftUI

///**
// Presents a custom SwiftUI alert-like modal view with a TextField to edit the value of a KnobFeature.
// */
//struct CustomValueEditor: ViewModifier {
//  @Environment(\.auv3ControlsTheme) private var theme
//  @State private var valueEditorInfo: ValueEditorInfo?
//  @State private var editBuffer = EditBuffer()
//  @State private var isEditing: Bool
//  @State private var dismissAction: ((Bool) -> Void)? = nil
//
//  private var alertConfig: CustomAlertConfiguration {
//    var config: CustomAlertConfiguration
//    if #available(iOS 26, *) {
//      config = .liquidGlass
//    } else {
//      config = .classic
//    }
//    config = config.alert { $0.titleColor(.gray) }
//    return config.button { $0.tintColor(theme.colors.text) }
//  }
//
//  init(_ valueEditorInfo: ValueEditorInfo?) {
//    self.valueEditorInfo = valueEditorInfo
//    if let valueEditorInfo {
//      // isEditing = valueEditorInfo != nil
//      // editBuffer.text = valueEditorInfo.value
//      // print("CustomValueEditor: \(valueEditorInfo) \(isEditing)")
//      // dismissAction = { accepted in valueEditorInfo.action = .dismissed(accepted ? editBuffer.text : nil }
//    } else {
//      isEditing = false
//    }
//  }
//
//  func body(content: Content) -> some View {
//    content
//      // Track visibility so that only an on-screen editor responds. Multiple editors may exist at the same time
//      // (e.g. in different tabs of a TabView), and they all observe the same shared `valueEditorInfo` value.
////      .onAppear { isVisible = true }
////      .onDisappear { isVisible = false }
////      .onChange(of: valueEditorInfo) {
////        if isVisible, let valueEditorInfo {
////          isEditing = valueEditorInfo.action == .presented
////          editBuffer.text = valueEditorInfo.value
////          dismissAction = { accepted in self.dismiss(accepted: accepted) }
////        } else {
////          isEditing = false
////          dismissAction = nil
////        }
////      }
////      .customAlert(valueEditorInfo?.displayName ?? "???", isPresented: $isEditing) {
////        if let valueEditorInfo {
////          // Pass the theme explicitly since the alert may be hosted outside of this view's environment.
////          AlertContent(
////            editBuffer: editBuffer,
////            valueEditorInfo: valueEditorInfo,
////            theme: theme,
////            dismissAction: dismissAction
////          )
////        }
////      } actions: {
////        MultiButton {
////          Button {
////            dismissAction?(true)
////          } label: {
////            Text("OK")
////          }
////          Button(role: .cancel) {
////            dismissAction?(false)
////          } label: {
////            Text("Cancel")
////          }
////        }
////      }
////      .configureCustomAlert(alertConfig)
//  }
//
//  private func dismiss(accepted: Bool) {
//    // Communicate the change to the knob -- the knob is responsible for setting the shared value to nil.
//    // $valueEditorInfo.withLock { $0?.action = .dismissed(accepted ? editBuffer.text : nil) }
//  }
//}
//
///**
// Holds the text being edited so that it is available to the OK button in the alert actions. This is deliberately a
// plain (non-observable) reference type: changes made while typing must not cause `CustomValueEditor` to update, since
// that rebuilds the alert content and disrupts the TextField while the user is typing.
// */
//@MainActor
//final class EditBuffer {
//  var text: String = ""
//}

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
    self.text = valueEditorInfo.value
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
      }
  }
}

#endif

