import SwiftUI
import XCTest

@testable import AUv3Controls

final class ThemeTests: XCTestCase {

  func testInit() {
    var theme = Theme()
    XCTAssertEqual(16.0, theme.knob.indicatorLength)

    theme.knob.indicatorLength = 12.34
    XCTAssertEqual(12.34, theme.knob.indicatorLength)

    theme.knob.startAngle = .degrees(90)
    XCTAssertEqual(0.888888, theme.knob.endAngleNormalized, accuracy: 0.00001)

    theme.knob.endAngle = .degrees(-34)
    XCTAssertEqual(0.9055555555555556, theme.knob.endAngleNormalized, accuracy: 0.00001)

    XCTAssertEqual(-2.1642082724729685, theme.knob.spanRadians)
    XCTAssertEqual(0.25, theme.knob.endTrim(for: 0.0))
  }

  func testDefaults() {
    let theme = Theme()
    XCTAssertEqual(-8.0, theme.knob.titleGap)
    XCTAssertEqual(Theme.Knob.defaultShowValueDuration, theme.knob.showValueDuration)
    XCTAssertEqual(Theme.Knob.defaultValueChangeDebounce, theme.knob.valueChangeDebounce)
  }

  func testIndicatorLengthClamping() {
    // Clamped to half of the default 10.0 stroke width
    XCTAssertEqual(5.0, Theme(knob: .init(indicatorLength: 2.0)).knob.indicatorLength)

    var theme = Theme()
    theme.knob.indicatorLength = 3.0
    XCTAssertEqual(5.0, theme.knob.indicatorLength)

    theme.knob.indicatorLength = 8.0
    XCTAssertEqual(8.0, theme.knob.indicatorLength)

    // Widening the stroke after setting the length must still clamp
    theme.knob.valueStrokeStyle = StrokeStyle(lineWidth: 20.0)
    XCTAssertEqual(10.0, theme.knob.indicatorLength)

    // Narrowing it again restores the requested length
    theme.knob.valueStrokeStyle = StrokeStyle(lineWidth: 4.0)
    XCTAssertEqual(8.0, theme.knob.indicatorLength)
  }

  func testIndicatorRotation() {
    var theme = Theme()
    // Default 40°-320° track matches the original hard-coded `-50 + norm * 280` rotation
    XCTAssertEqual(-50.0, theme.knob.indicatorRotation(for: 0.0).degrees, accuracy: 0.00001)
    XCTAssertEqual(90.0, theme.knob.indicatorRotation(for: 0.5).degrees, accuracy: 0.00001)
    XCTAssertEqual(230.0, theme.knob.indicatorRotation(for: 1.0).degrees, accuracy: 0.00001)

    theme.knob.startAngle = .degrees(90)
    theme.knob.endAngle = .degrees(270)
    XCTAssertEqual(0.0, theme.knob.indicatorRotation(for: 0.0).degrees, accuracy: 0.00001)
    XCTAssertEqual(90.0, theme.knob.indicatorRotation(for: 0.5).degrees, accuracy: 0.00001)
    XCTAssertEqual(180.0, theme.knob.indicatorRotation(for: 1.0).degrees, accuracy: 0.00001)
  }

  func testAdaptiveColors() {
    // Adaptive colors must not break Theme equality
    XCTAssertEqual(Theme(), Theme())

    let theme = Theme()
    var env = EnvironmentValues()
    env.colorScheme = .light
    let light = theme.colors.controlBackground.resolve(in: env)
    env.colorScheme = .dark
    let dark = theme.colors.controlBackground.resolve(in: env)
    XCTAssertNotEqual(light, dark)
  }

  func testValidatesBehaviorStates() {
    var theme = Theme(knob: .init(labelBehavior: .swapWithValue, valueBehavior: .alwaysShow))
    XCTAssertEqual(theme.knob.valueBehavior, .showWhenChanging)

    theme.knob.labelBehavior = .showInKnob
    theme.knob.valueBehavior = .alwaysShow
    XCTAssertEqual(theme.knob.valueBehavior, .alwaysShow)

    theme.knob.labelBehavior = .swapWithValue
    XCTAssertEqual(theme.knob.valueBehavior, .showWhenChanging)

    theme.knob.valueBehavior = .alwaysShow
    XCTAssertEqual(theme.knob.valueBehavior, .showWhenChanging)
  }
}
