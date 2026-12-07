import SwiftUI
import Testing

@testable import AUv3Controls

struct ColorTests {

  @Test func skipping() {
    #expect(Color(red: 0.5333, green: 0.5333, blue: 0.5333).description == Color(hex:" #888")?.description)
    #expect(Color(red: 0.5333, green: 0.5333, blue: 0.5333).description == Color(hex:"  0x888")?.description)
  }

  @Test func fromHex3() {
    #expect(Color(red: 0.0, green: 0.0, blue: 0.0).description == Color(hex:"000")?.description)
    #expect(Color(red: 0.5333, green: 0.5333, blue: 0.5333).description == Color(hex:"888")?.description)
    #expect(Color(red: 1.0, green: 1.0, blue: 1.0) == Color(hex:"FFF"))
    #expect(Color(red: 1.0, green: 0.0, blue: 0.0) == Color(hex:"F00"))
    #expect(Color(red: 0.0, green: 1.0, blue: 0.0) == Color(hex:"0F0"))
    #expect(Color(red: 0.0, green: 0.0, blue: 1.0) == Color(hex:"00F"))
  }

  @Test func fromHex6() {
    #expect(Color(red: 0.0, green: 0.0, blue: 0.0).description == Color(hex:"000000")?.description)
    #expect(Color(red: 0.5333, green: 0.5333, blue: 0.5333).description == Color(hex:"888888")?.description)
    #expect(Color(red: 1.0, green: 1.0, blue: 1.0) == Color(hex:"FFFFFF"))
    #expect(Color(red: 1.0, green: 0.0, blue: 0.0) == Color(hex:"FF0000"))
    #expect(Color(red: 0.0, green: 1.0, blue: 0.0) == Color(hex:"00FF00"))
    #expect(Color(red: 0.0, green: 0.0, blue: 1.0) == Color(hex:"0000FF"))
  }

  @Test func fromHex8() {
    #expect(Color(red: 0.0, green: 0.0, blue: 0.0, opacity: 0).description == Color(hex:"00000000")?.description)
    #expect(Color(red: 0.5333, green: 0.5333, blue: 0.5333).description == Color(hex:"FF888888")?.description)
    #expect(Color(red: 1.0, green: 1.0, blue: 1.0) == Color(hex:"FFFFFFFF"))
    #expect(Color(red: 0.0, green: 0.0, blue: 0.0, opacity: 1.0) == Color(hex:"FF000000"))
    #expect(Color(red: 0.0, green: 1.0, blue: 0.0) == Color(hex:"FF00FF00"))
    #expect(Color(red: 0.0, green: 0.0, blue: 1.0) == Color(hex:"FF0000FF"))
    #expect(Color(red: 0.0, green: 0.0, blue: 0.0, opacity: 0.5).description == Color(hex:"80000000")?.description)
    #expect(Color(red: 0.0, green: 1.0, blue: 0.0, opacity: 0.5).description == Color(hex:"8000FF00")?.description)
    #expect(Color(red: 0.0, green: 0.0, blue: 1.0, opacity: 0.5).description == Color(hex:"800000FF")?.description)
  }

  @Test(arguments: ["", " ", " 0"])
  func invalidParse(hex: String) {
    #expect(Color(hex: hex) == nil)
  }
}
