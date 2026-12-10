// Copyright © 2025 Brad Howes. All rights reserved.

import AudioToolbox
import Foundation

/**
 Value formatters for a knob when it needs to show the current setting. This is a bit convoluted in order to support
 the case where we want different units depending on the value being formatted, such as `frequency` or `seconds`.
 */
public struct KnobValueFormatter: Equatable, Sendable {

  struct Formatter: Equatable {
    let formatter: FloatingPointFormatStyle<Double>
    let suffix: String

    /**
     Create new formatter that shows a max number of significant digits

     - parameter significantDigits: number of significant digits to show
     - parameter suffix: the suffix to append to the formatted value
     - parameter locale: the locale to use when formatting
     */
    init(significantDigits: ClosedRange<Int>, suffix: String, locale: Locale) {
      self.formatter = .init(locale: locale).precision(.significantDigits(significantDigits))
      self.suffix = suffix
    }

    private init(formatter: FloatingPointFormatStyle<Double>, suffix: String) {
      self.formatter = formatter
      self.suffix = suffix
    }

    /**
     Obtain a copy of this formatter that uses the given locale.

     - parameter locale: the locale to use when formatting
     - returns: new ``Formatter``
     */
    func locale(_ locale: Locale) -> Self {
      .init(formatter: formatter.locale(locale), suffix: suffix)
    }

    /**
     Format a floating-point value into a string representation.

     - parameter value: the value to format
     - parameter withSuffix: the units suffix to append
     - returns: the formatted value
     */
    func format(_ value: Double, withSuffix: Bool = true) -> String {
      self.formatter.format(value) + (withSuffix ? suffix : "")
    }
  }

  /// The type of an optional function that will be called to perform formatting with a collection of `Formatter` instances.
  typealias Proc = @Sendable (Array<Formatter>, Bool, Double) -> String

  /// The collection of defined `Formatter` instances
  let formatters: [Formatter]
  /// Function to call when asked for a formatted value from `forDisplay` method.
  let proc: Proc
  /// The locale used when formatting values for display and editing.
  public let locale: Locale

  /**
   Create new formatter using the given spec:

   - parameter significantDigits the min and max significant digits that will be accepted as valid input.
   - parameter suffixes the collection of suffixes that will be accepted on valid input. When generating values for display,
   the default output will always use the first suffix if present. A custom `Proc` can do otherwise based on value.
   - parameter locale the current locale to use for formatting and parsing.
   - parameter Proc optional function to call to do perform formatting of values.
   */
  init(
    _ significantDigits: [ClosedRange<Int>] = [1...3],
    suffixes: [String] = [""],
    locale: Locale = .autoupdatingCurrent,
    proc: Proc? = nil
  ) {
    let formatters: [Formatter] = zip(significantDigits, suffixes).map {
      .init(significantDigits: $0.0, suffix: $0.1, locale: locale)
    }
    self.formatters = formatters
    self.locale = locale
    if let proc {
      self.proc = proc
    } else {
      self.proc = { formatters, withSuffix, value in
        formatters[0].format(value, withSuffix: withSuffix)
      }
    }
  }

  private init(formatters: [Formatter], proc: @escaping Proc, locale: Locale) {
    self.formatters = formatters
    self.proc = proc
    self.locale = locale
  }

  /**
   Obtain a copy of this formatter that uses the given locale for formatting values. By default, formatters use
   `Locale.autoupdatingCurrent`. Specifying a fixed locale is useful in tests so that formatted values do not depend
   on the region setting of the device running them.

   - parameter locale: the locale to use
   - returns: new ``KnobValueFormatter``
   */
  public func locale(_ locale: Locale) -> Self {
    .init(formatters: formatters.map { $0.locale(locale) }, proc: proc, locale: locale)
  }

  /**
   Format a value into a string representation for displaying in view.

   - parameter value: the value to convert
   - returns: the textual representation
   */
  public func forDisplay(_ value: Double) -> String { proc(formatters, true, value) }

  /**
   Format a value into a string representation for editing in text field. Show more digits and omit any suffix.

   - parameter value: the value to convert
   - returns: the textual representation
   */
  public func forEditing(_ value: Double) -> String {
    FloatingPointFormatStyle<Double>(locale: locale)
      .grouping(.never)
      .precision(.significantDigits(1...6))
      .format(value)
  }

  /**
   Parse text from the value editor into a value. The text must use the decimal separator of the formatter's locale.
   Note that this does not use `FloatingPointParseStrategy` because it silently stops at an unexpected character
   (for instance, "1.5" in a "fr_FR" locale parses as 1.0) whereas `Double(_:)` rejects the whole text.

   - parameter text: the text to parse
   - returns: the parsed value or nil if the text is not a valid number
   */
  public func parse(_ text: String) -> Double? {
    let separator = locale.formatStyleDecimalSeparator
    return Double(separator == "." ? text : text.replacingOccurrences(of: separator, with: "."))
  }

  /**
   Createa a general-purpose value formatter.

   - parameter significantDigits: number of significant digits
   - parameter suffix: the units suffix to append to the formatted value
   - returns: new ``KnobValueFormatter``
   */
  public static func general(_ significantDigits: ClosedRange<Int> = 1...2, suffix: String = "") -> Self {
    Self([significantDigits], suffixes: [suffix])
  }
  /**
   Formatter for percentages

   - parameter significantDigits: the number of digits to the right of the decimal point
   - returns: new ``KnobValueFormatter``
   */
  public static func percentage(_ significantDigits: ClosedRange<Int> = 1...3) -> Self {
    Self([significantDigits], suffixes: ["%"])
  }

  /**
   Formatter for time durations in seconds.

   - parameter significantDigits: the number of digits to the right of the decimal point
   - parameter suffix: the text to append to the formatted value
   - returns: new ``KnobValueFormatter``
   */
  public static func duration(_ significantDigits: ClosedRange<Int> = 1...3, suffix: String = "s") -> Self {
    Self([significantDigits], suffixes: [suffix])
  }

  /**
   Formatter for time durations in milliseconods or seconds depending on value being formatted.

   - parameter millisecondsSigDigits: the number of digits to the right of the decimal point for milliseconds values
   - parameter secondsSigDigits: the number of digits to the right of the decimal point for seconds values
   - returns: new ``KnobValueFormatter``
   */
  public static func seconds(
    millisecondsSigDigits: ClosedRange<Int> = 1...3,
    secondsSigDigits: ClosedRange<Int> = 1...3
  ) -> Self {
    Self(
      [
        millisecondsSigDigits,
        secondsSigDigits
      ],
      suffixes: ["ms", "s"]
    ) { formatters, withSuffix, value in
      value < 0.1 ?
      formatters[0].format(value * 1000.0, withSuffix: withSuffix) :
      formatters[1].format(value, withSuffix: withSuffix)
    }
  }

  /**
   Formatter for frequencies in Herz or kiloherz depending on the value being formatted.

   - parameter herzSigDigits: the number of digits to the right of the decimal point if value < 1000
   - parameter kiloSigDigits: the number of digits to the right of the decimal point if value >= 1000
   - returns: new ``KnobValueFormatter``
   */
  public static func frequency(herzSigDigits: ClosedRange<Int> = 1...2, kiloSigDigits: ClosedRange<Int> = 1...3) -> Self {
    Self(
      [
        herzSigDigits,
        kiloSigDigits
      ],
      suffixes: [" Hz", "kHz"]
    ) { formatters, withSuffix, value in
      value < 1000.0 ?
      formatters[0].format(value, withSuffix: withSuffix) :
      formatters[1].format(value / 1000.0, withSuffix: withSuffix)
    }
  }

  /**
   Equality comparison between two formatters.

   - parameter lhs: the first formatter to compare
   - parameter rhs: the second formatter to compare
   - returns: `true` if the instances are the same
   */
  public static func == (lhs: KnobValueFormatter, rhs: KnobValueFormatter) -> Bool {
    lhs.formatters == rhs.formatters
  }
}

extension KnobValueFormatter {

  /**
   Obtain a formatter for a given `AudioUnitParameterUnit` value.

   - parameter unit: the `AudioUnitParameterUnit` to use
   - returns: the corresponding formatter
   */
  public static func `for`(_ unit: AudioUnitParameterUnit) -> Self {
    switch unit {
    case .percent: return .percentage()
    case .seconds: return .seconds()
    case .phase, .degrees: return .general(suffix: "°")
    case .rate: return .general(suffix: "x")
    case .hertz: return .frequency()
    case .cents, .absoluteCents: return .general(suffix: " cents")
    case .decibels: return .general(suffix: " dB")
    case .BPM: return .general(suffix: " BPM")
    case .milliseconds: return .duration(suffix: "ms")
    default: return .general()
    }
  }
}
