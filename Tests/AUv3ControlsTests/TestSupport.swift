import Foundation
import SnapshotTesting
import SwiftUI
import Testing

@testable import AUv3Controls

extension Locale {
  /// Fixed locale for tests so that formatted values do not depend on the region setting of the test device.
  static let testing = Locale(identifier: "en_US_POSIX")
}

public struct __SnapshotTestViewWrapper<Content: View>: View {
  let size: CGSize
  let content: Content

  public init(size: CGSize, @ViewBuilder _ content: () -> Content) {
    self.size = size
    self.content = content()
  }

  public var body: some View {
    Group {
      content
    }
    .frame(width: size.width, height: size.height)
    .background(Color.black)
    .environment(\.colorScheme, .dark)
  }
}

@inlinable
func makeUniqueSnapshotName(_ funcName: String) -> String {
  let platform: String
#if os(macOS)
  platform = "macOS"
#else
  platform = "iOS"
#endif
  return funcName + "-" + platform
}

#if os(macOS)

extension NSView {

  /**
   Render the view into an image with a fixed pixel scale.

   The view is temporarily installed as the content of an offscreen window so that SwiftUI hosting views perform
   layout and drawing. Rendering into an explicitly-sized bitmap keeps the output independent of the backing scale
   factor of the host machine (Retina laptop vs. CI runner).

   - parameter size: the size of the view in points
   - parameter scale: the number of pixels per point in the resulting image
   - parameter appearance: the AppKit appearance to apply while rendering
   - returns: rendered image
   */
  @MainActor
  func renderedImage(size: CGSize, scale: CGFloat = 2.0, appearance: NSAppearance.Name = .darkAqua) -> NSImage {
    let window = NSWindow(
      contentRect: CGRect(origin: .zero, size: size),
      styleMask: [.borderless],
      backing: .buffered,
      defer: false
    )
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: appearance)
    window.contentView = self
    defer { window.contentView = nil }

    frame = CGRect(origin: .zero, size: size)
    layoutSubtreeIfNeeded()
    displayIfNeeded()

    guard let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil,
      pixelsWide: Int((size.width * scale).rounded()),
      pixelsHigh: Int((size.height * scale).rounded()),
      bitsPerSample: 8,
      samplesPerPixel: 4,
      hasAlpha: true,
      isPlanar: false,
      colorSpaceName: .deviceRGB,
      bytesPerRow: 0,
      bitsPerPixel: 0
    ) else {
      fatalError("failed to allocate bitmap for size \(size) at scale \(scale)")
    }

    // Setting the point size of the rep makes AppKit draw at `scale` pixels per point.
    rep.size = size
    cacheDisplay(in: bounds, to: rep)

    let image = NSImage(size: size)
    image.addRepresentation(rep)
    return image
  }
}

extension Snapshotting where Value == NSView, Format == NSImage {

  /**
   Snapshot strategy that renders an `NSView` at a fixed size and pixel scale.

   - parameter size: the size of the view in points
   - parameter scale: the number of pixels per point in the resulting image
   - parameter precision: the percentage of pixels that must match
   - parameter perceptualPrecision: the percentage a pixel must match the reference pixel to be considered a match
   */
  static func fixedScaleImage(
    size: CGSize,
    scale: CGFloat = 2.0,
    precision: Float = 1.0,
    perceptualPrecision: Float = 0.98
  ) -> Snapshotting {
    SimplySnapshotting.image(precision: precision, perceptualPrecision: perceptualPrecision).pullback { view in
      // `verifySnapshot` runs synchronously on the calling test, which is main-actor isolated.
      MainActor.assumeIsolated {
        view.renderedImage(size: size, scale: scale)
      }
    }
  }
}

#endif

/**
 Compare a rendering of the given view against its reference image, recording a test issue when they differ.

 Reference images are stored under `__Snapshots__/<test file name>/` and are named after the calling test function.
 */
@MainActor
func assertSnapshot<V: SwiftUI.View>(
  matching: V,
  size: CGSize = CGSize(width: 220, height: 220),
  fileID: String = #fileID,
  filePath: StaticString = #filePath,
  testName: String = #function,
  line: UInt = #line,
  column: UInt = #column
) {
  let uniqueTestName = makeUniqueSnapshotName(testName)
  let isOnGithub = ProcessInfo.processInfo.environment["XCTestBundlePath"]?.contains("/Users/runner/work") ?? false

  let view = __SnapshotTestViewWrapper(size: size) {
    matching
  }

#if os(iOS)
  let result = SnapshotTesting.verifySnapshot(
    of: view,
    as: .image(
      drawHierarchyInKeyWindow: false,
      layout: .fixed(width: size.width, height: size.height)
    ),
    named: uniqueTestName,
    file: filePath,
    testName: testName,
    line: line
  )
#elseif os(macOS)
  let result = SnapshotTesting.verifySnapshot(
    of: NSHostingView(rootView: view) as NSView,
    as: .fixedScaleImage(size: size),
    named: uniqueTestName,
    file: filePath,
    testName: testName,
    line: line
  )
#endif

  if let result {
    print("uniqueTestName:", uniqueTestName)
    print("file:", filePath)
    if isOnGithub {
      print("***", result)
    } else {
      Issue.record(
        Comment(rawValue: result),
        sourceLocation: SourceLocation(
          fileID: fileID,
          filePath: "\(filePath)",
          line: Int(line),
          column: Int(column)
        )
      )
    }
  }
}
