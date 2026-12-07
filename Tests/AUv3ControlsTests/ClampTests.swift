import SwiftUI
import Testing

@testable import AUv3Controls

struct ClampTests {

  let range: ClosedRange<Double> = -10...10

  @Test func closedRange() {
    #expect(range.clamp(value: -20.0) == -10.0)
    #expect(range.clamp(value: -8.0) == -8.0)
    #expect(range.clamp(value: 9.999) == 9.999)
    #expect(range.clamp(value: 10.00001) == 10.0)
  }

  @Test func binaryFloatingPoint() {
    #expect(-20.0.clamped(to: -10...10) == -10.0)
    #expect(-8.0.clamped(to: -10...10) == -8.0)
    #expect(9.999.clamped(to: -10...10) == 9.999)
    #expect(10.00001.clamped(to: -10...10) == 10.0)

    #expect(-20.clamped(to: -10...10) == -10.0)
    #expect(-8.clamped(to: -10...10) == -8.0)
    #expect(9.999.clamped(to: -10...10) == 9.999)
    #expect(10.00001.clamped(to: -10...10) == 10.0)

    #expect(range.clamp(value: -20.0) == -10.0)
    #expect(range.clamp(value: -8.0) == -8.0)
    #expect(range.clamp(value: 9.999) == 9.999)
    #expect(range.clamp(value: 10.00001) == 10.0)
  }

  @Test func normalize() {
    #expect((-10...10).normalize(value: -13) == 0.0)
    #expect((-10...10).normalize(value: 13) == 1.0)
    #expect((-10...10).normalize(value: 0.0) == 0.5)

    #expect((4...7).normalize(value: -13) == 0.0)
    #expect((4...7).normalize(value: 13) == 1.0)
    #expect((4...7).normalize(value: 5.5) == 0.5)
  }
}
