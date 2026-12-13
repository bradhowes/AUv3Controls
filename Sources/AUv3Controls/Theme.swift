// Copyright © 2025, 2026 Brad Howes. All rights reserved.

import AudioUnit
import SwiftUI

/**
 Shared attributes for controls that represents some theme of an app/view. Attributes are grouped by what they affect:

 - ``colors`` -- colors for all controls and the value editor
 - ``fonts`` -- fonts for the text shown by knobs and toggles
 - ``knob`` -- geometry, interaction, and timing of knob controls
 - ``toggle`` -- appearance of toggle controls
 */
public struct Theme: Sendable, Equatable {

  /// The bundle to use for color assets.
  public let bundle: Bundle?
  /// The prefix to use when building names for the color assets.
  public let prefix: String
  /// Disable animations (testing only)
  public var disableAnimations: Bool = false
  /// The colors to use for the controls and the value editor
  public var colors: Colors
  /// The fonts to use for the text components of the controls
  public var fonts: Fonts
  /// The attributes of knob controls
  public var knob: Knob
  /// The attributes of toggle controls
  public var toggle: Toggle

  /**
   Initialize instance. Default colors come from color assets in `bundle` if found, otherwise from built-in defaults
   that adapt to the light/dark appearance of the views that display them.

   - parameter prefix: a string to prepend to predefined asset names
   - parameter bundle: the Bundle to use for color assets
   - parameter fonts: the fonts to use for the text components of the controls
   - parameter knob: the attributes of knob controls
   - parameter toggle: the attributes of toggle controls
   - parameter disableAnimations: true to disable animations (testing only)
   */
  public init(
    prefix: String = "",
    bundle: Bundle? = nil,
    fonts: Fonts = .init(),
    knob: Knob = .init(),
    toggle: Toggle = .init(),
    disableAnimations: Bool = false
  ) {
    self.bundle = bundle
    self.prefix = prefix
    self.disableAnimations = disableAnimations
    self.fonts = fonts
    self.knob = knob
    self.toggle = toggle
    // Placeholder so that `taggedColor` can be called below
    self.colors = .init(
      controlBackground: .clear,
      controlForeground: .clear,
      text: .clear,
      editorBackground: .clear,
      editorCancelButton: .clear,
      editorOKButton: .clear
    )

    let text = taggedColor(.text, default: Color.orange.mix(with: Color.black, by: 0.15))
    self.colors = .init(
      controlBackground: taggedColor(
        .controlBackground,
        defaults: [
          Color.gray.mix(with: Color.white, by: 0.5),
          Color.black.mix(with: Color.white, by: 0.2)
        ]
      ),
      controlForeground: taggedColor(.controlForeground, default: Color.orange),
      text: text,
      editorBackground: taggedColor(.editorBackground, defaults: Color.gray.lighterDarker(by: 0.70)),
      editorCancelButton: taggedColor(.editorCancelButton, default: .primary),
      editorOKButton: taggedColor(.editorOKButton, default: text)
    )
  }
}

// MARK: - Colors

extension Theme {

  /// Colors used by the controls and the value editor.
  public struct Colors: Sendable, Equatable {
    /// The background color to use when drawing a control (the knob track)
    public var controlBackground: Color
    /// The foreground color to use when drawing a control (the knob progress track and toggle indicator)
    public var controlForeground: Color
    /// The color of any text components of a control
    public var text: Color
    /// The background color to use for the value editor box
    public var editorBackground: Color
    /// The color to use for the Cancel button in the editor box
    public var editorCancelButton: Color
    /// The color to use for the OK button in the editor box
    public var editorOKButton: Color

    public init(
      controlBackground: Color,
      controlForeground: Color,
      text: Color,
      editorBackground: Color,
      editorCancelButton: Color,
      editorOKButton: Color
    ) {
      self.controlBackground = controlBackground
      self.controlForeground = controlForeground
      self.text = text
      self.editorBackground = editorBackground
      self.editorCancelButton = editorCancelButton
      self.editorOKButton = editorOKButton
    }

    /// Obtain the color for the given tag.
    public func color(for tag: ColorTag) -> Color {
      switch tag {
      case .controlBackground: return controlBackground
      case .controlForeground: return controlForeground
      case .editorBackground: return editorBackground
      case .editorCancelButton: return editorCancelButton
      case .editorOKButton: return editorOKButton
      case .text: return text
      }
    }
  }

  /// Identifiers for the theme colors. The raw values are used to build the names of color assets.
  public enum ColorTag: String {
    case controlBackground
    case controlForeground
    case editorBackground
    case editorCancelButton
    case editorOKButton
    case text
  }

  /**
   Obtain a color asset for the given tag, or the given default if the asset is not found.

   - parameter tag: the tag of the color to look for
   - parameter default: the color to use when the asset is not found
   */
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
}

// MARK: - Fonts

extension Theme {

  /// Fonts used by the text components of knobs and toggles.
  public struct Fonts: Sendable, Equatable {
    /// The font to use for control labels (knob title and toggle label)
    public var label: Font
    /// The font weight to use for control labels
    public var labelWeight: Font.Weight
    /// The font to use for knob values
    public var value: Font
    /// The font weight to use for knob values
    public var valueWeight: Font.Weight

    public init(
      label: Font = .headline,
      labelWeight: Font.Weight = .semibold,
      value: Font = .callout,
      valueWeight: Font.Weight = .regular
    ) {
      self.label = label
      self.labelWeight = labelWeight
      self.value = value
      self.valueWeight = valueWeight
    }
  }
}

// MARK: - Knob

extension Theme {

  /// Attributes of knob controls.
  public struct Knob: Sendable, Equatable {

    /// Default value for `showValueDuration`
    public static let defaultShowValueDuration = 1250
    /// Default value for `valueChangeDebounce`
    public static let defaultValueChangeDebounce = 10

    /**
     Options for how the Knob label appears along with the value.
     */
    public enum LabelBehavior: Sendable, Equatable {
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
    public enum ValueBehavior: Sendable, Equatable {
      /// Always show the value even when it is not changing.
      case alwaysShow // NOTE: cannot be used with LabelBehavior.swapWithValue
      /// Only show the value when it has changed.
      case showWhenChanging
    }

    /// The knob label behavior to use.
    public var labelBehavior: LabelBehavior { didSet { validateBehaviors() } }
    /// The knob value behavior to use. Forced to `.showWhenChanging` when `labelBehavior` is `.swapWithValue`.
    public var valueBehavior: ValueBehavior { didSet { validateBehaviors() } }
    /// How long to show the value in the knob's label in milliseconds
    public var showValueDuration: Int
    /// How long in milliseconds to wait for AUParameter value changes to settle before updating a knob
    public var valueChangeDebounce: Int
    /**
     How much travel is needed to change the knob from `minimumValue` to `maximumValue`.
     By default this is 2x the `controlSize` value. Setting it to 4 will require 4x the `controlSize` distance
     to go from `minimumValue` to `maximumValue`, thus making it more sensitive in general.
     */
    public var touchSensitivity: Double
    /**
     Percentage of `controlDiameter` where a touch/mouse event will perform maximum value change. This defines a
     vertical region in the middle of the view. Events outside of this region will have finer sensitivity and control
     over value changes.
     */
    public var maxChangeRegionWidthPercentage: Double
    /// Stroke style to use when drawing the knob track (background)
    public var trackStrokeStyle: StrokeStyle
    /// Stroke style to use when drawing the knob value indicator (foreground)
    public var valueStrokeStyle: StrokeStyle
    /// The line width of the value stroke style
    public var valueStrokeLineWidth: Double { valueStrokeStyle.lineWidth }
    /// Half of the line width of the value stroke style
    public var valueStrokeLineWidthHalf: Double { valueStrokeLineWidth / 2 }
    /// The vertical spacing between the knob and the title below it. Negative values move the title up into the
    /// space below the open end of the knob's track.
    public var titleGap: Double
    /// The length of the indicator at the end of the progress track. Currently, all indicators point towards the center
    /// of the track, and negative values are disregarded. The value is never less than `valueStrokeLineWidthHalf` so
    /// that there are no visual artifacts at the turn of the indicator. The clamping happens when the value is read,
    /// so it stays correct if `valueStrokeStyle` changes after this is set.
    public var indicatorLength: Double {
      get { max(requestedIndicatorLength, valueStrokeLineWidthHalf) }
      set { requestedIndicatorLength = newValue }
    }
    /// The indicator length as given by the user, before clamping.
    private var requestedIndicatorLength: Double
    /// Starting angle for the knob track
    public var startAngle: Angle { didSet { startAngleNormalized = startAngle.normalized } }
    /// Normalized starting angle value for the knob track
    private(set) public var startAngleNormalized: Double
    /// Ending angle for the knob track
    public var endAngle: Angle { didSet { endAngleNormalized = endAngle.normalized } }
    /// Normalized ending angle for the knob track
    private(set) public var endAngleNormalized: Double
    /// The span of the knob track in radians
    public var spanRadians: Double { endAngle.radians - startAngle.radians }

    /**
     Initialize instance.

     - parameter labelBehavior: how the knob label appears along with the value
     - parameter valueBehavior: when the knob value appears
     - parameter showValueDuration: how long to show the value in milliseconds
     - parameter valueChangeDebounce: how long to wait for AUParameter value changes to settle in milliseconds
     - parameter touchSensitivity: multiples of control height necessary to change the value from `minimumValue` to
     `maximumValue`
     - parameter maxChangeRegionWidthPercentage: fraction of control width that will operate with max `touchSensitivity`
     - parameter trackStrokeStyle: the stroke style to use when drawing the background track of a knob
     - parameter valueStrokeStyle: the stroke style to use when drawing the value track of a knob
     - parameter titleGap: vertical spacing between the knob and the title (negative values overlap)
     - parameter indicatorLength: the length of the indicator line
     - parameter startAngle: the start angle of the knob track
     - parameter endAngle: the end angle of the knob track
     */
    public init(
      labelBehavior: LabelBehavior = .swapWithValue,
      valueBehavior: ValueBehavior = .showWhenChanging,
      showValueDuration: Int = Self.defaultShowValueDuration,
      valueChangeDebounce: Int = Self.defaultValueChangeDebounce,
      touchSensitivity: Double = 2.0,
      maxChangeRegionWidthPercentage: Double = 0.1,
      trackStrokeStyle: StrokeStyle = .init(lineWidth: 10.0, lineCap: .round),
      valueStrokeStyle: StrokeStyle = .init(lineWidth: 10.0, lineCap: .round),
      titleGap: Double = -8.0,
      indicatorLength: Double = 16.0,
      startAngle: Angle = Angle(degrees: 40.0),
      endAngle: Angle = Angle(degrees: 320.0)
    ) {
      self.labelBehavior = labelBehavior
      self.valueBehavior = valueBehavior
      self.showValueDuration = showValueDuration
      self.valueChangeDebounce = valueChangeDebounce
      self.touchSensitivity = touchSensitivity
      self.maxChangeRegionWidthPercentage = maxChangeRegionWidthPercentage
      self.trackStrokeStyle = trackStrokeStyle
      self.valueStrokeStyle = valueStrokeStyle
      self.titleGap = titleGap
      self.requestedIndicatorLength = indicatorLength
      self.startAngle = startAngle
      self.startAngleNormalized = startAngle.normalized
      self.endAngle = endAngle
      self.endAngleNormalized = endAngle.normalized
      // Property observers do not fire during init
      validateBehaviors()
    }

    /// Obtain the normalized end of the progress track for the given knob value.
    public func endTrim(for norm: Double) -> Double {
      Angle(radians: norm * spanRadians + startAngle.radians).normalized
    }

    /**
     Obtain the rotation to apply to the knob's value indicator so that it sits at the end of the progress track.

     Track angles are measured clockwise from the bottom of the knob, while the indicator path is drawn at the left
     edge of the knob (90° from the bottom), hence the 90° adjustment.

     - parameter norm: the normalized value of the knob (0.0 - 1.0)
     - returns: the rotation to apply to the indicator path
     */
    public func indicatorRotation(for norm: Double) -> Angle {
      Angle(radians: norm * spanRadians + startAngle.radians) - .degrees(90)
    }

    private mutating func validateBehaviors() {
      if labelBehavior == .swapWithValue && valueBehavior == .alwaysShow {
        valueBehavior = .showWhenChanging
      }
    }
  }
}

// MARK: - Toggle

extension Theme {

  /// Attributes of toggle controls.
  public struct Toggle: Sendable, Equatable {
    /// The SF Symbol to use for the indicator when the value is `true`
    public var onIndicatorSystemName: String
    /// The SF Symbol to use for the indicator when the value is `false`
    public var offIndicatorSystemName: String
    /// The font to use for the indicator image
    public var indicatorFont: Font

    public init(
      onIndicatorSystemName: String = "circle.inset.filled",
      offIndicatorSystemName: String = "circle",
      indicatorFont: Font = .callout
    ) {
      self.onIndicatorSystemName = onIndicatorSystemName
      self.offIndicatorSystemName = offIndicatorSystemName
      self.indicatorFont = indicatorFont
    }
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
  let colors = Theme().colors
  VStack {
    ZStack {
      VStack {
        Text("controlBackground")
          .foregroundStyle(colors.controlBackground)
        Text("controlForeground")
          .foregroundStyle(colors.controlForeground)
        Text("text")
          .foregroundStyle(colors.text)
        Text("editorBackground")
          .foregroundStyle(colors.editorBackground)
        Text("editorCancelButton")
          .foregroundStyle(colors.editorCancelButton)
          .background(colors.editorBackground)
        Text("editorOKButton")
          .foregroundStyle(colors.editorOKButton)
          .background(colors.editorBackground)
      }
    }
  }
}

#endif // DEBUG
