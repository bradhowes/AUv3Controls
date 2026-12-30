// Copyright © 2025 Brad Howes. All rights reserved.

import AudioUnit
import Foundation

/**
 Provides transormations between normalized value and an AUParameter range.
 */
public struct NormValueTransform: Equatable {
  public let minimumValue: Double
  public let maximumValue: Double
  public let logScale: Bool

  /**
   Create transform using settings from given `AUParameter`.

   - parameter parameter the parameter to work with
   */
  public init(parameter: AUParameter) {
    self.minimumValue = Double(parameter.minValue)
    self.maximumValue = Double(parameter.maxValue)
    self.logScale = parameter.flags.contains(.flag_DisplayLogarithmic)
  }

  /**
   Create transform using the given values.

   - parameter minimumValue the smallest value to use
   - parameter maximumValue the largest value to use
   - parameter logScale true if the transform should represent a log scale
   */
  public init(minimumValue: Double, maximumValue: Double, logScale: Bool) {
    self.minimumValue = minimumValue
    self.maximumValue = maximumValue
    self.logScale = logScale
  }

  /**
   Convert a normalized value into one in the parameter space.

   - parameter norm: normalized value
   - returns parameter value
   */
  public func normToValue(_ norm: Double) -> Double {
    (logScale ? (pow(10, norm) - 1) / 9.0 : norm) * (maximumValue - minimumValue) + minimumValue
  }

  /**
   Convert a parameter value into a normalized one [0.0-1.0]

   - parameter value: parameter value
   - returns normalized value
   */
  public func valueToNorm(_ value: Double) -> Double {
    let norm = (value.clamped(to: minimumValue...maximumValue) - minimumValue) / (maximumValue - minimumValue)
    return logScale ? log10(norm * 9 + 1) : norm
  }
}
