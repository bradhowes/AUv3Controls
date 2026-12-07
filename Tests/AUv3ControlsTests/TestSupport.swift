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
  platform = "iOS"
  return funcName + "-" + platform
}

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

#if os(iOS)

  let view = __SnapshotTestViewWrapper(size: size) {
    matching
  }

  if let result = SnapshotTesting.verifySnapshot(
    of: view,
    as: .image(
      drawHierarchyInKeyWindow: false,
      layout: .fixed(width: size.width, height: size.height)
    ),
    named: uniqueTestName,
    file: filePath,
    testName: testName,
    line: line
  ) {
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
#endif
}
