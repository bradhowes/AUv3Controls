import SwiftUI
import XCTest

@testable import AUv3Controls

final class ThemeTests: XCTestCase {

  func testInit() {
    var theme = Theme()
    XCTAssertEqual(16.0, theme.controlIndicatorLength)

    theme.controlIndicatorLength = 12.34
    XCTAssertEqual(12.34, theme.controlIndicatorLength)

    theme.controlIndicatorStartAngle = .degrees(90)
    XCTAssertEqual(0.888888, theme.controlIndicatorEndAngleNormalized, accuracy: 0.00001)

    theme.controlIndicatorEndAngle = .degrees(-34)
    XCTAssertEqual(0.9055555555555556, theme.controlIndicatorEndAngleNormalized, accuracy: 0.00001)

    XCTAssertEqual(-2.1642082724729685, theme.controlIndicatorStartEndSpanRadians)
    XCTAssertEqual(0.25, theme.endTrim(for: 0.0))
  }

  func testDefaults() {
    let theme = Theme()
    XCTAssertEqual(-8.0, theme.controlTitleGap)
    XCTAssertEqual(Theme.defaultControlShowValueDuration, theme.controlShowValueDuration)
    XCTAssertEqual(Theme.defaultControlValueChangeDebounce, theme.controlValueChangeDebounce)
  }

  func testIndicatorLengthClamping() {
    // Clamped to half of the default 10.0 stroke width
    XCTAssertEqual(5.0, Theme(controlIndicatorLength: 2.0).controlIndicatorLength)

    var theme = Theme()
    theme.controlIndicatorLength = 3.0
    XCTAssertEqual(5.0, theme.controlIndicatorLength)

    theme.controlIndicatorLength = 8.0
    XCTAssertEqual(8.0, theme.controlIndicatorLength)

    // Widening the stroke after setting the length must still clamp
    theme.controlValueStrokeStyle = StrokeStyle(lineWidth: 20.0)
    XCTAssertEqual(10.0, theme.controlIndicatorLength)

    // Narrowing it again restores the requested length
    theme.controlValueStrokeStyle = StrokeStyle(lineWidth: 4.0)
    XCTAssertEqual(8.0, theme.controlIndicatorLength)
  }

  func testIndicatorRotation() {
    var theme = Theme()
    // Default 40°-320° track matches the original hard-coded `-50 + norm * 280` rotation
    XCTAssertEqual(-50.0, theme.indicatorRotation(for: 0.0).degrees, accuracy: 0.00001)
    XCTAssertEqual(90.0, theme.indicatorRotation(for: 0.5).degrees, accuracy: 0.00001)
    XCTAssertEqual(230.0, theme.indicatorRotation(for: 1.0).degrees, accuracy: 0.00001)

    theme.controlIndicatorStartAngle = .degrees(90)
    theme.controlIndicatorEndAngle = .degrees(270)
    XCTAssertEqual(0.0, theme.indicatorRotation(for: 0.0).degrees, accuracy: 0.00001)
    XCTAssertEqual(90.0, theme.indicatorRotation(for: 0.5).degrees, accuracy: 0.00001)
    XCTAssertEqual(180.0, theme.indicatorRotation(for: 1.0).degrees, accuracy: 0.00001)
  }

  func testAdaptiveColors() {
    // Adaptive colors must not break Theme equality
    XCTAssertEqual(Theme(), Theme())

    let theme = Theme()
    var env = EnvironmentValues()
    env.colorScheme = .light
    let light = theme.controlBackgroundColor.resolve(in: env)
    env.colorScheme = .dark
    let dark = theme.controlBackgroundColor.resolve(in: env)
    XCTAssertNotEqual(light, dark)
  }

  func testValidatesBehaviorStates() {
    var theme = Theme(knobLabelBehavior: .swapWithValue, knobValueBehavior: .alwaysShow)
    XCTAssertEqual(theme.knobValueBehavior, .showWhenChanging)

    theme.knobLabelBehavior = .showInKnob
    theme.knobValueBehavior = .alwaysShow
    XCTAssertEqual(theme.knobValueBehavior, .alwaysShow)

    theme.knobLabelBehavior = .swapWithValue
    XCTAssertEqual(theme.knobValueBehavior, .showWhenChanging)

    theme.knobValueBehavior = .alwaysShow
    XCTAssertEqual(theme.knobValueBehavior, .showWhenChanging)
  }
}
