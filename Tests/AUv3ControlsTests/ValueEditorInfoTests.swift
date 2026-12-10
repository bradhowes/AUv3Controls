// Copyright © 2025 Brad Howes. All rights reserved.

import Sharing
import Testing
@testable import AUv3Controls

@Suite
struct ValueEditorInfoTests {

  @Test
  func isValidDecimalSign() {
    let vei = ValueEditorInfo(
      value: "0.0",
      minimumValue: 0.0,
      maximumValue: 100.0,
      formatter: KnobValueFormatter.general(),
      decimalAllowed: .allowed,
      signAllowed: .allowed,
      locale: .testing
    )
    #expect(vei.changeIsValid(""))
    #expect(vei.changeIsValid("+"))
    #expect(vei.changeIsValid("+1"))
    #expect(vei.changeIsValid("+10.0"))

    #expect(!vei.changeIsValid("a"))
    #expect(!vei.changeIsValid("+a"))
    #expect(!vei.changeIsValid("+1a"))
    #expect(!vei.changeIsValid("+10-"))
    #expect(!vei.changeIsValid("+10.0."))
    #expect(!vei.changeIsValid("+10.0.0"))
  }

  @Test
  func isValidNoDecimalSign() {
    let vei = ValueEditorInfo(
      value: "0.0",
      minimumValue: 0.0,
      maximumValue: 100.0,
      formatter: KnobValueFormatter.general(),
      decimalAllowed: .none,
      signAllowed: .allowed,
      locale: .testing
    )
    #expect(vei.changeIsValid(""))
    #expect(vei.changeIsValid("+"))
    #expect(vei.changeIsValid("+1"))
    #expect(vei.changeIsValid("+100"))

    #expect(!vei.changeIsValid("a"))
    #expect(!vei.changeIsValid("+a"))
    #expect(!vei.changeIsValid("+1a"))
    #expect(!vei.changeIsValid("+10."))
  }

  @Test
  func isValidNoDecimalNoSign() {
    let vei = ValueEditorInfo(
      value: "0.0",
      minimumValue: 0.0,
      maximumValue: 100.0,
      formatter: KnobValueFormatter.general(),
      decimalAllowed: .none,
      signAllowed: .none,
      locale: .testing
    )
    #expect(vei.changeIsValid(""))
    #expect(vei.changeIsValid("1"))
    #expect(vei.changeIsValid("12"))

    #expect(!vei.changeIsValid("+"))
    #expect(!vei.changeIsValid("+1"))
    #expect(!vei.changeIsValid("+100"))
    #expect(!vei.changeIsValid("-100"))

    #expect(!vei.changeIsValid("a"))
    #expect(!vei.changeIsValid("+a"))
    #expect(!vei.changeIsValid("+1a"))
    #expect(!vei.changeIsValid("10."))
  }
}
