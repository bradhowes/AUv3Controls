import SwiftUI
import Testing

@testable import AUv3Controls

struct NumericValueEditingTests {

  @Test
  func validateWithNilValueEditorInfo() {
    var error = ""
    #expect(NumericValueEditing.validate(
      valueEditorInfo: nil,
      oldValue: "",
      newValue: "123.45",
      error: &error
    ) == "123.45" )
  }

  @Test
  func validateWIthInvalidCharacter() async throws {
    let vei = ValueEditorInfo.init(
      value: "0.0",
      minimumValue: -10.0,
      maximumValue:  10.0,
      formatter: .general(),
      decimalAllowed: .allowed,
      signAllowed: .allowed,
      locale: .testing
    )
    var error = ""
    #expect(NumericValueEditing.validate(
      valueEditorInfo: vei,
      oldValue: "0.0",
      newValue: "0.0a",
      error: &error
    ) == "0.0" )
  }

  @Test
  func validateWIthTooSmallValue() async throws {
    let vei = ValueEditorInfo.init(
      value: "0.0",
      minimumValue: -10.0,
      maximumValue:  10.0,
      formatter: .general(),
      decimalAllowed: .allowed,
      signAllowed: .allowed,
      locale: .testing
    )
    var error = ""
    #expect(NumericValueEditing.validate(
      valueEditorInfo: vei,
      oldValue: "0.0",
      newValue: "-11",
      error: &error
    ) == "-11" )
    #expect(error == "Too small")
  }

  @Test
  func validateWIthTooLargeValue() async throws {
    let vei = ValueEditorInfo.init(
      value: "0.0",
      minimumValue: -10.0,
      maximumValue:  10.0,
      formatter: .general(),
      decimalAllowed: .allowed,
      signAllowed: .allowed,
      locale: .testing
    )
    var error = ""
    #expect(NumericValueEditing.validate(
      valueEditorInfo: vei,
      oldValue: "0.0",
      newValue: "11",
      error: &error
    ) == "11" )
    #expect(error == "Too large")
  }

  @Test
  func validateWIthValidValue() async throws {
    let vei = ValueEditorInfo.init(
      value: "0.0",
      minimumValue: -10.0,
      maximumValue:  10.0,
      formatter: .general(),
      decimalAllowed: .allowed,
      signAllowed: .allowed,
      locale: .testing
    )
    var error = ""
    #expect(NumericValueEditing.validate(
      valueEditorInfo: vei,
      oldValue: "0.0",
      newValue: "0.01",
      error: &error
    ) == "0.01" )
    #expect(error == "")
  }
}
