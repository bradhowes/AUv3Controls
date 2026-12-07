// Copyright © 2025, 2026 Brad Howes. All rights reserved.

import AudioUnit
import SwiftUI

/// Shared attributes for controls that represents some theme of an app/view.
public struct Theme: Sendable, Equatable {

  static let controlShowValueDuration = 1250
  static let controlValueChangeDebounce = 10
  /**
   Options for how the Knob label appears along with the value.
   */
  public enum KnobLabelBehavior: Sendable, Equatable {
    /// Show the label in the center of the knob
    case showInKnob
    /// Show the label when the value appears, but above the value text and in a smaller font
    case showWithValue
    /// Swap with the value when the value appears. Swaps back after a short delay.
    case swapWithValue
  }

  /**
   Options for how the Knob's value appears along with the value.
   */
  public enum KnobValueBehavior: Sendable, Equatable {
    /// Always show the value even when it is not changing.
    case alwaysShow // NOTE: cannot be used with KnobLabelBehavior.swapWithValue
    /// Only show the value when it has changed.
    case showWhenChanging
  }

  /// The bundle to use for color assets.
  public let bundle: Bundle?
  /// The prefix to use when building names for the color assets.
  public let prefix: String
  /// The width of the standard knob value editor. This is wide enough with the given font settings
  /// to show 20000.123456789
  public var controlEditorWidth: Double = 140
  /// How long to show the value in the knob's label in milliseconds
  public var controlShowValueDuration: Int = Self.controlShowValueDuration
  /// Duration of the animation when changing between value and title in control label
  public var controlValueChangeDebounce: Int = Self.controlValueChangeDebounce
  /**
   How much travel is needed to change the knob from `minimumValue` to `maximumValue`.
   By default this is 2x the `controlSize` value. Setting it to 4 will require 4x the `controlSize` distance
   to go from `minimumValue` to `maximumValue`, thus making it more sensitive in general.
   */
  public var touchSensitivity: Double
  /// The background color to use when drawing the control
  public var controlBackgroundColor: Color = .clear
  /// The foreground color to use when drawing the control
  public var controlForegroundColor: Color = .clear
  /// The color of any text components of the control
  public var textColor: Color = .clear
  /// The background color to use for the value editor box
  public var editorBackgroundColor: Color = .clear
  /// The color to use for the Cancel button in the editor box
  public var editorCancelButtonColor: Color = .clear
  /// The color to use for the OK button in the editor box
  public var editorOKButtonColor: Color = .clear
  /// The font to use for any text components of the control
  public var font: Font = .callout
  /// The knob label behavior to use.
  public var knobLabelBehavior: KnobLabelBehavior { didSet { validateBehaviors() } }
  /// The knob value behavior to use.
  public var knobValueBehavior: KnobValueBehavior { didSet { validateBehaviors() } }
  /// The font to use for Knob labels
  public var labelFont: Font = .headline
  /// The font weight to use for Knob labels
  public var labelWeight: Font.Weight = .semibold
  /// The font to use for Knob values.
  public var valueFont: Font = .callout
  /// The font weight to use for Knob values
  public var valueWeight: Font.Weight = .regular
  /// The indicator to use for a toggle control when the value is `true`
  public var toggleOnIndicatorSystemName: String = "circle.inset.filled"
  /// The indicator to use for a toggle control when the value is `false`
  public var toggleOffIndicatorSystemName: String = "circle"
  /// Stroke style to use when drawing the control track (backgound)
  public var controlTrackStrokeStyle: StrokeStyle
  /// Stroke style to use when drawiing the control value indicator (foreground)
  public var controlValueStrokeStyle: StrokeStyle
  /// The line width of the value stroke style
  public var controlValueStrokeLineWidth: Double { self.controlValueStrokeStyle.lineWidth }
  /// Half of the line width of the value stroke style
  public var controlValueStrokeLineWidthHalf: Double { controlValueStrokeLineWidth / 2 }
  /// The spacing to put between the knob control and the title below it
  public var controlTitleGap: Double
  /// The length of the indicator at the end of the progress track. Currently, all indicators point towards the center of the
  /// track, and negative values are disregarded. The value is never less than `controlValueStrokeLineWidthHalf` so that there
  /// are no visual artifacts at the turn of the indicator. The clamping happens when the value is read, so it stays correct
  /// if `controlValueStrokeStyle` changes after this is set.
  public var controlIndicatorLength: Double {
    get { max(requestedControlIndicatorLength, controlValueStrokeLineWidthHalf) }
    set { requestedControlIndicatorLength = newValue }
  }
  /// The indicator length as given by the user, before clamping.
  private var requestedControlIndicatorLength: Double
  /// Starting angle for the Knob track
  public var controlIndicatorStartAngle: Angle {
    didSet {
      controlIndicatorStartAngleNormalized = controlIndicatorStartAngle.normalized
    }
  }
  /// Normalized starting angle value for the knob track
  private(set) public var controlIndicatorStartAngleNormalized: Double
  /// Ending angle for the Knob track
  public var controlIndicatorEndAngle: Angle {
    didSet {
      self.controlIndicatorEndAngleNormalized = controlIndicatorEndAngle.normalized
    }
  }
  /// Normalized ending angle for the knob track
  private(set) public var controlIndicatorEndAngleNormalized: Double

  public var controlIndicatorStartEndSpanRadians: Double {
    controlIndicatorEndAngle.radians - controlIndicatorStartAngle.radians
  }

  // WIP

  public func controlForegroundGradient(radius: Double) -> RadialGradient {
    .init(
      gradient: Gradient(colors: [.black, controlForegroundColor, .white]),
      center: .center,
      startRadius: radius - controlValueStrokeLineWidth * 1.5,
      endRadius: radius + controlValueStrokeLineWidth / 2
    )
  }

  public func controlBackgroundGradient(radius: Double) -> RadialGradient {
    .init(
      gradient: Gradient(colors: [.white, controlBackgroundColor, .black]),
      center: .center,
      startRadius: radius - controlValueStrokeLineWidth * 1.5,
      endRadius: radius + controlValueStrokeLineWidth / 2
    )
  }

  /**
   Percentage of `controlDiameter` where a touch/mouse event will perform maximum value change. This defines a
   vertical region in the middle of the view. Events outside of this region will have finer sensitivity and control
   over value changes.
   */
  public let maxChangeRegionWidthPercentage: Double

  /**
   Initialize instance. Default colors adapt to the light/dark appearance of the views that display them.

   - parameter prefix a string to prepend to predefined asset names
   - parameter bundle the Bundle to use for assets
   - parameter controlTrackStrokeStyle the stroke style to use when drawing the background track of a knob
   - parameter controlValueStrokeStyle the stroke style to use when drawing the value track of a knob
   - parameter controlIndicatorLength the length of the indicator line
   - parameter controlTitleGap padding between the control arcs and the title
   - parameter controlIndicatorStartAngle the start angle of the control arc
   - parameter controlIndicatorEndAngle the end angle of the control arc
   - parameter font the font to use for the title and value displays
   - parameter touchSensitivity multiples of control height necessary to change the value from `minimumValue` to `maximumValue`
   - parameter maxChangeRegionWidthPercentage fraction of control width that will operate with max `touchSensitivity`
   */
  public init(
    prefix: String = "",
    bundle: Bundle? = nil,
    controlTrackStrokeStyle: StrokeStyle = .init(lineWidth: 10.0, lineCap: .round),
    controlValueStrokeStyle: StrokeStyle = .init(lineWidth: 10.0, lineCap: .round),
    controlIndicatorLength: Double = 16.0,
    controlTitleGap: Double = 12.0,
    controlIndicatorStartAngle: Angle = Angle(degrees: 40.0),
    controlIndicatorEndAngle: Angle = Angle(degrees: 320.0),
    font: Font = .callout,
    touchSensitivity: Double = 2.0,
    maxChangeRegionWidthPercentage: Double = 0.1,
    knobLabelBehavior: KnobLabelBehavior = .swapWithValue,
    knobValueBehavior: KnobValueBehavior = .showWhenChanging
  ) {
    self.bundle = bundle
    self.prefix = prefix
    self.controlTrackStrokeStyle = controlTrackStrokeStyle
    self.controlValueStrokeStyle = controlValueStrokeStyle
    self.requestedControlIndicatorLength = controlIndicatorLength
    self.controlTitleGap = controlTitleGap
    self.font = font
    self.touchSensitivity = touchSensitivity
    self.maxChangeRegionWidthPercentage = maxChangeRegionWidthPercentage

    self.knobLabelBehavior = knobLabelBehavior
    self.knobValueBehavior = knobValueBehavior

    self.controlIndicatorStartAngle = controlIndicatorStartAngle
    self.controlIndicatorEndAngle = controlIndicatorEndAngle
    self.controlIndicatorStartAngleNormalized = controlIndicatorStartAngle.normalized
    self.controlIndicatorEndAngleNormalized = controlIndicatorEndAngle.normalized

    validateBehaviors()

    self.controlBackgroundColor = taggedColor(
      .controlBackgroundColor,
      defaults: [
        Color.gray.mix(with: Color.white, by: 0.5),
        Color.black.mix(with: Color.white, by: 0.2)
      ]
    )
    self.controlForegroundColor = taggedColor(.controlForegroundColor, default: Color.orange)
    self.textColor = taggedColor(.textColor, default: Color.orange.mix(with: Color.black, by: 0.15))
    self.editorBackgroundColor = taggedColor(.editorBackgroundColor, defaults: Color.gray.lighterDarker(by: 0.70))
    self.editorCancelButtonColor = taggedColor(.editorCancelButtonColor, default: self.textColor)
    self.editorOKButtonColor = taggedColor(.editorOKButtonColor, default: self.textColor)
  }
}

extension Theme {

  public enum ColorTag: String {
    case controlBackgroundColor
    case controlForegroundColor
    case editorBackgroundColor
    case editorCancelButtonColor
    case editorOKButtonColor
    case textColor
  }

  public func taggedColor(_ tag: ColorTag, default: Color) -> Color {
    guard let bundle = bundle else { return `default` }
    return Color(named: colorAssetName(prefix: prefix, tag: tag), bundle: bundle) ?? `default`
  }

  /**
   Obtain a color asset for the given tag, or an adaptive color made from the given light and dark defaults.

   - parameter tag: the tag of the color to look for
   - parameter defaults: two colors to use when the asset is not found -- the first for light appearance, the second
   for dark appearance
   */
  public func taggedColor(_ tag: ColorTag, defaults: [Color]) -> Color {
    taggedColor(tag, default: Color(light: defaults[0], dark: defaults[1]))
  }

  private func colorAssetName(prefix: String, tag: ColorTag) -> String {
    return (prefix.isEmpty ? prefix : prefix + "_") + tag.rawValue
  }

  public func color(tag: ColorTag) -> Color {
    switch tag {
    case .controlBackgroundColor: return controlBackgroundColor
    case .controlForegroundColor: return controlForegroundColor
    case .editorBackgroundColor: return editorBackgroundColor
    case .editorCancelButtonColor: return editorCancelButtonColor
    case .editorOKButtonColor: return editorOKButtonColor
    case .textColor: return textColor
    }
  }

  private mutating func validateBehaviors() {
    if knobLabelBehavior == .swapWithValue && knobValueBehavior == .alwaysShow {
      knobValueBehavior = .showWhenChanging
    }
  }
}

extension Theme {

  public func endTrim(for norm: Double) -> Double {
    Angle(radians: norm * controlIndicatorStartEndSpanRadians + controlIndicatorStartAngle.radians).normalized
  }

  /**
   Obtain the rotation to apply to the knob's value indicator so that it sits at the end of the progress track.

   Track angles are measured clockwise from the bottom of the knob, while the indicator path is drawn at the left
   edge of the knob (90° from the bottom), hence the 90° adjustment.

   - parameter norm: the normalized value of the knob (0.0 - 1.0)
   - returns: the rotation to apply to the indicator path
   */
  public func indicatorRotation(for norm: Double) -> Angle {
    Angle(radians: norm * controlIndicatorStartEndSpanRadians + controlIndicatorStartAngle.radians) - .degrees(90)
  }
}

extension Color {
  func darkerLighter(by amount: Double) -> [Color] {
    [
      self.mix(with: .black, by: amount),
      self.mix(with: .white, by: amount)
    ]
  }
  func lighterDarker(by amount: Double) -> [Color] {
    [
      self.mix(with: .white, by: amount),
      self.mix(with: .black, by: amount)
    ]
  }
}

#if DEBUG

#Preview {
  let theme = Theme()
  VStack {
    ZStack {
      VStack {
        Text("controlBackgroundColor")
          .foregroundStyle(theme.controlBackgroundColor)
        Text("controlForegroundColor")
          .foregroundStyle(theme.controlForegroundColor)
        Text("textColor")
          .foregroundStyle(theme.textColor)
        Text("editorBackgroundColor")
          .foregroundStyle(theme.editorBackgroundColor)
        Text("editorCancelButtonColor")
          .foregroundStyle(theme.editorCancelButtonColor)
          .background(theme.editorBackgroundColor)
        Text("editorOKButtonColor")
          .foregroundStyle(theme.editorOKButtonColor)
          .background(theme.editorBackgroundColor)
      }
    }
  }
}

#endif // DEBUG
