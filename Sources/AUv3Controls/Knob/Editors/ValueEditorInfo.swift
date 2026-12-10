import Sharing
import SwiftUI

/**
 Shared state that defines the KnobFeature value that is currently being edited. This is stored in an in-memory
 shared key `Shared(.valueEditorInfo)`. When a KnobFeature wants to present a value editor, it should set this
 shared key to a `ValueEditorInfo` instance that identifies the KnobFeature and the current value it holds. When
 the editing is done, the editor will set the `action` state to `.dismissed` along with the new value to use if
 the change was accepted by the user. The KnobFeature is then responsible for updating its state with the new
 value (if any) and for setting the `Shared(.valueEditorInfo)` value to nil.
 */
public struct ValueEditorInfo: Equatable, Sendable {

  /// Flag indicating that decimal point can be entered
  public enum DecimalFlag: Equatable, Sendable {
    case allowed
    case none
  }

  /// Flag indicating that a sign can be entered at start of value
  public enum SignFlag: Equatable, Sendable {
    case allowed
    case none
  }

  /// The current formatted value
  public let value: String
  /// The minimum value allowed
  public let minimumValue: Double
  /// The formatted minimum value for this parameter (only for display purposes)
  public let formattedMinimumValue: String
  /// The maximum value allowed
  public let maximumValue: Double
  /// The formatted maximum value for this parameter (only for display purposes)
  public let formattedMaximumValue: String
  public let formatter: KnobValueFormatter
  /// Flag indicating if decimal separator is allowed
  public let decimalAllowed: DecimalFlag
  /// Flag indicating if value can start with a sign indicator (+ or -)
  public let signAllowed: SignFlag

  private let decimalSeparator: String
  private let validCharacters: String

  /**
   Construct new instance that indicats the value to edit and what values can be entered in the editor.

   - parameter value the current value of the parameter as text
   - parameter decimalAllowed flag indicating if a decimal value can be entered
   - parameter signAllowed flag indicating if a "+" or "-" character can be entered as the first character of the value
   - parameter locale the locale that determines the decimal separator
   */
  public init(
    value: String,
    minimumValue: Double,
    maximumValue: Double,
    formatter: KnobValueFormatter,
    decimalAllowed: DecimalFlag,
    signAllowed: SignFlag,
    locale: Locale = .autoupdatingCurrent
  ) {
    self.value = value
    self.minimumValue = minimumValue
    self.formattedMinimumValue = "\(minimumValue)"
    self.maximumValue = maximumValue
    self.formattedMaximumValue = "\(maximumValue)"
    self.formatter = formatter
    self.decimalAllowed = decimalAllowed
    self.signAllowed = signAllowed
    self.decimalSeparator = decimalAllowed == .allowed ? locale.formatStyleDecimalSeparator : ""
    self.validCharacters = "0123456789" + decimalSeparator
  }

  /**
   Determine if the given text contains valid characters for a new value.

   - parameter text the string to check
   - returns:`true` if valid to accept the change
   */
  public func changeIsValid(_ text: String) -> Bool {
    var text = text
    if signAllowed == .allowed {
      // Only allowed as first character. Remove so it passes final test. If not allowed, the final test will fail if they
      // are present.
      if text.first == "-" || text.first == "+" {
        text = String(text.dropFirst())
      }
    }
    if decimalAllowed == .allowed && !decimalSeparator.isEmpty {
      // One decimalSeparator will lead to two components.
      if text.components(separatedBy: decimalSeparator).count > 2 {
        return false
      }
    }
    return text.allSatisfy { validCharacters.contains($0) }
  }

  public enum ValidationResult {
    case none
    case tooSmall
    case tooLarge
  }

  public func validated(_ text: String) -> ValidationResult {
    guard let value = formatter.parse(text) else {
      return .none
    }
    if value < minimumValue {
      return .tooSmall
    } else if value > maximumValue {
      return .tooLarge
    } else {
      return .none
    }
  }
}

extension Locale {

  /**
   The decimal separator that `FloatingPointFormatStyle` uses for this locale. This can differ from `decimalSeparator`,
   which honors any custom number-format symbols set in the system preferences while the format style does not (for
   instance, a region of France with "." chosen as the decimal separator). Editing must use the same separator as the
   formatted values given to it.
   */
  var formatStyleDecimalSeparator: String {
    let formatted = FloatingPointFormatStyle<Double>(locale: self).grouping(.never).format(0.5)
    let separator = formatted.filter { !$0.isNumber }
    return separator.isEmpty ? "." : separator
  }
}
