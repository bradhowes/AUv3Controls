import AVFoundation
import Clocks
import ComposableArchitecture
import DependenciesTestSupport
import SnapshotTesting
import SwiftUI
import Testing

@testable import AUv3Controls

@Suite(.dependencies)
struct DemoPreviewTests {

  @MainActor
  @Test func dualityPreview() async throws {
    withDependencies { $0 = .live } operation: {
      let view = DualityViewPreview.previews
      withSnapshotTesting(record: .failed) {
        assertSnapshot(matching: view, size: CGSize(width: 400, height: 800))
      }
    }
  }

//  @MainActor
//  @Test func dualityPreviewWithEditor() async throws {
//    @Shared(.valueEditorInfo) var valueEditorInfo
//    $valueEditorInfo.withLock {
//      $0 = ValueEditorInfo(
//        id: 2,
//        displayName: "Frequency",
//        value: "1.23",
//        decimalAllowed: .allowed,
//        signAllowed: .allowed
//      )
//    }
//
//    withDependencies { $0 = .live } operation: {
//      let view = DualityViewPreview.previews
//      withSnapshotTesting(record: .failed) {
//        assertSnapshot(matching: view, size: CGSize(width: 400, height: 800))
//      }
//    }
//  }

  @MainActor
  @Test func envelopePreview() async throws {
    withDependencies { $0 = .live } operation: {
      let view = EnvelopeViewPreview.previews
      withSnapshotTesting(record: .failed) {
        assertSnapshot(matching: view, size: CGSize(width: 800, height: 400))
      }
    }
  }
}
