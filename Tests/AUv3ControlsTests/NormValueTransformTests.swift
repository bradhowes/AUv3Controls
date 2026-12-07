import SwiftUI
import Testing

@testable import AUv3Controls

struct NormValueTransformTests {

  let linear = NormValueTransform(minimumValue: 0.0, maximumValue: 4.0, logScale: false)
  let log = NormValueTransform(minimumValue: 0.0, maximumValue: 4.0, logScale: true)

  @Test(arguments: [(0.0, 0.0), (0.2, 0.05), (2.0, 0.5), (4.0, 1.0)])
  func valueToNormTransformLinear(value: Double, norm: Double) {
    #expect(abs(linear.valueToNorm(value) - norm) <= 0.0001)
  }

  @Test(arguments: [(0.0, 0.0), (2.0, 0.7403626894942439), (4.0, 1.0)])
  func valueToNormTransformLog(value: Double, norm: Double) {
    #expect(abs(log.valueToNorm(value) - norm) <= 0.0001)
  }

  @Test(arguments: [(0.0, 0.0), (0.5, 2.0), (1.0, 4.0)])
  func normToValueTransformLinear(norm: Double, value: Double) {
    #expect(abs(linear.normToValue(norm) - value) <= 0.0001)
  }

  @Test(arguments: [(0.0, 0.0), (0.5, 0.9610122934081686), (1.0, 4.0)])
  func normToValueTransformLog(norm: Double, value: Double) {
    #expect(abs(log.normToValue(norm) - value) <= 0.0001)
  }
}
