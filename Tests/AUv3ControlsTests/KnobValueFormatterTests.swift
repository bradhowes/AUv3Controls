// Copyright © 2025 Brad Howes. All rights reserved.

import Foundation
import Testing
@testable import AUv3Controls

@Suite
struct KnobValueFormatterTests {

  let french = Locale(identifier: "fr_FR")

  @Test
  func formatsWithLocale() {
    #expect(KnobValueFormatter.general(1...3).locale(.testing).forDisplay(12.5) == "12.5")
    #expect(KnobValueFormatter.general(1...3).locale(french).forDisplay(12.5) == "12,5")
    #expect(KnobValueFormatter.general().locale(.testing).forEditing(1.23) == "1.23")
    #expect(KnobValueFormatter.general().locale(french).forEditing(1.23) == "1,23")
  }

  @Test
  func localeKeepsSuffixes() {
    #expect(KnobValueFormatter.frequency().locale(french).forDisplay(1500.0) == "1,5kHz")
    #expect(KnobValueFormatter.seconds().locale(french).forDisplay(0.25) == "250ms")
  }

  @Test
  func parsesWithLocale() {
    let formatter = KnobValueFormatter.general().locale(.testing)
    #expect(formatter.parse("1.5") == 1.5)
    #expect(formatter.parse("-12.25") == -12.25)
    #expect(formatter.parse("+3") == 3.0)
    #expect(formatter.parse("1,5") == nil)
    #expect(formatter.parse("") == nil)
  }

  @Test
  func parsesWithCommaDecimalSeparator() {
    let formatter = KnobValueFormatter.general().locale(french)
    #expect(formatter.parse("1,5") == 1.5)
    #expect(formatter.parse("-12,25") == -12.25)
    #expect(formatter.parse("100") == 100.0)
    #expect(formatter.parse("1,5,0") == nil)
    #expect(formatter.parse("abc") == nil)
  }

  @Test
  func editingRoundTrip() {
    for locale in [Locale.testing, french] {
      let formatter = KnobValueFormatter.general().locale(locale)
      #expect(formatter.parse(formatter.forEditing(-12.345)) == -12.345)
    }
  }
}
