import AVFoundation
import Testing

@testable import AUv3Controls

struct AUParameterTests {

  @Test func range() {
    let parameter = AUParameterTree.createFloat(withIdentifier: "foo", name: "Foo", address: 123, range: -3...13)
    #expect(parameter.range.lowerBound == -3)
    #expect(parameter.range.upperBound == 13)
  }

  @Test(arguments: [
    (AUValue(-1.0), false),
    (AUValue(0.0), false),
    (AUValue(0.4), false),
    (AUValue(0.49), false),
    (AUValue(0.5), true),
    (AUValue(1.0), true),
    (AUValue(1e5), true)
  ])
  func valueAsBool(value: AUValue, expected: Bool) {
    #expect(value.asBool == expected)
  }

  @Test func boolAsValue() {
    #expect(false.asValue == 0.0)
    #expect(true.asValue == 1.0)
  }
}
