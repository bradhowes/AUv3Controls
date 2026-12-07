import SwiftUI
import Testing

@testable import AUv3Controls

struct AngleTests {

  @Test(arguments: [
    (-360.0, 0.0),
    (-180.0, 0.5),
    (0.0, 0.0),
    (180.0, 0.5),
    (360.0 - 1e-12, 1.0),
    (720.0 - 1e-12, 1.0)
  ])
  func normalize(degrees: Double, expected: Double) {
    #expect(abs(Angle(degrees: degrees).normalized - expected) <= 1e-6)
  }
}
