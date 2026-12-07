import SwiftUI
import Testing

@testable import AUv3Controls

struct ThemeTests {

  @Test func initialization() {
    var theme = Theme()
    #expect(theme.knob.indicatorLength == 16.0)

    theme.knob.indicatorLength = 12.34
    #expect(theme.knob.indicatorLength == 12.34)

    theme.knob.startAngle = .degrees(90)
    #expect(abs(theme.knob.endAngleNormalized - 0.888888) <= 0.00001)

    theme.knob.endAngle = .degrees(-34)
    #expect(abs(theme.knob.endAngleNormalized - 0.9055555555555556) <= 0.00001)

    #expect(theme.knob.spanRadians == -2.1642082724729685)
    #expect(theme.knob.endTrim(for: 0.0) == 0.25)
  }

  @Test func defaults() {
    let theme = Theme()
    #expect(theme.knob.titleGap == -8.0)
    #expect(Theme.Knob.defaultShowValueDuration == theme.knob.showValueDuration)
    #expect(Theme.Knob.defaultValueChangeDebounce == theme.knob.valueChangeDebounce)
  }

  @Test func indicatorLengthClamping() {
    // Clamped to half of the default 10.0 stroke width
    #expect(Theme(knob: .init(indicatorLength: 2.0)).knob.indicatorLength == 5.0)

    var theme = Theme()
    theme.knob.indicatorLength = 3.0
    #expect(theme.knob.indicatorLength == 5.0)

    theme.knob.indicatorLength = 8.0
    #expect(theme.knob.indicatorLength == 8.0)

    // Widening the stroke after setting the length must still clamp
    theme.knob.valueStrokeStyle = StrokeStyle(lineWidth: 20.0)
    #expect(theme.knob.indicatorLength == 10.0)

    // Narrowing it again restores the requested length
    theme.knob.valueStrokeStyle = StrokeStyle(lineWidth: 4.0)
    #expect(theme.knob.indicatorLength == 8.0)
  }

  @Test func indicatorRotation() {
    var theme = Theme()
    // Default 40°-320° track matches the original hard-coded `-50 + norm * 280` rotation
    #expect(abs(theme.knob.indicatorRotation(for: 0.0).degrees + 50.0) <= 0.00001)
    #expect(abs(theme.knob.indicatorRotation(for: 0.5).degrees - 90.0) <= 0.00001)
    #expect(abs(theme.knob.indicatorRotation(for: 1.0).degrees - 230.0) <= 0.00001)

    theme.knob.startAngle = .degrees(90)
    theme.knob.endAngle = .degrees(270)
    #expect(abs(theme.knob.indicatorRotation(for: 0.0).degrees - 0.0) <= 0.00001)
    #expect(abs(theme.knob.indicatorRotation(for: 0.5).degrees - 90.0) <= 0.00001)
    #expect(abs(theme.knob.indicatorRotation(for: 1.0).degrees - 180.0) <= 0.00001)
  }

  @Test func adaptiveColors() {
    // Adaptive colors must not break Theme equality
    #expect(Theme() == Theme())

    let theme = Theme()
    var env = EnvironmentValues()
    env.colorScheme = .light
    let light = theme.colors.controlBackground.resolve(in: env)
    env.colorScheme = .dark
    let dark = theme.colors.controlBackground.resolve(in: env)
    #expect(light != dark)
  }

  @Test func validatesBehaviorStates() {
    var theme = Theme(knob: .init(labelBehavior: .swapWithValue, valueBehavior: .alwaysShow))
    #expect(theme.knob.valueBehavior == .showWhenChanging)

    theme.knob.labelBehavior = .showInKnob
    theme.knob.valueBehavior = .alwaysShow
    #expect(theme.knob.valueBehavior == .alwaysShow)

    theme.knob.labelBehavior = .swapWithValue
    #expect(theme.knob.valueBehavior == .showWhenChanging)

    theme.knob.valueBehavior = .alwaysShow
    #expect(theme.knob.valueBehavior == .showWhenChanging)
  }
}
