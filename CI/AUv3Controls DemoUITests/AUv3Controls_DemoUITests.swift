// Copyright © 2026 Brad Howes. All rights reserved.

import SnapshotTesting
import SwiftUI
import XCTest

extension XCTestCase {
  func app(_ launchArguments: [String] = ["UITEST"], launchHelp: Bool = true) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = launchArguments
    app.launch()
    app.activate()
    return app
  }

  func delay(for timeInterval: TimeInterval) {
    let delayExpectation = XCTestExpectation()
    delayExpectation.isInverted = true
    wait(for: [delayExpectation], timeout: timeInterval)
  }

  var snapshot: Snapshotting<UIImage, UIImage> { .image(precision: 0.9, perceptualPrecision: 0.9) }
}

final class AUv3Controls_DemoUITests: XCTestCase {

  override func setUp() {
    continueAfterFailure = false
    XCUIDevice.shared.appearance = .dark
    XCUIDevice.shared.orientation = .portrait
  }

  @MainActor
  func testShowValueEditor() throws {
    let app = super.app()
    app.activate()
    app/*@START_MENU_TOKEN@*/.otherElements["Frequency"]/*[[".otherElements.otherElements[\"Frequency\"]",".otherElements[\"Frequency\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.firstMatch.doubleTap()
    delay(for: 2.0)
    let image = app.windows.firstMatch.screenshot().image
    withSnapshotTesting(record: .failed) {
      assertSnapshot(of: image.sansStatusBar, as: snapshot)
    }
  }

  @MainActor
  func testChangeValueWithEditor() throws {
    let app = super.app()
    app.activate()
    app/*@START_MENU_TOKEN@*/.otherElements["Frequency"]/*[[".otherElements.otherElements[\"Frequency\"]",".otherElements[\"Frequency\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.firstMatch.doubleTap()
    app/*@START_MENU_TOKEN@*/.textFields["New Value"]/*[[".otherElements",".textFields[\"New value for Frequency\"]",".textFields[\"New Value\"]",".textFields"],[[[-1,2],[-1,1],[-1,3],[-1,0,1]],[[-1,2],[-1,1]]],[0]]@END_MENU_TOKEN@*/.firstMatch.typeText("18000")
    app/*@START_MENU_TOKEN@*/.buttons["OK"]/*[[".otherElements.buttons[\"OK\"]",".buttons[\"OK\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.firstMatch.tap()

    XCTAssertEqual(app/*@START_MENU_TOKEN@*/.otherElements["Frequency"]/*[[".otherElements.otherElements[\"Frequency\"]",".otherElements[\"Frequency\"]"],[[[-1,1],[-1,0]]],[0]]@END_MENU_TOKEN@*/.firstMatch.value as! String, "18kHz")

    let image1 = app.windows.firstMatch.screenshot().image
    withSnapshotTesting(record: .failed) {
      assertSnapshot(of: image1.sansStatusBar, as: snapshot)
    }

    delay(for: 1.0)

    let image2 = app.windows.firstMatch.screenshot().image
    withSnapshotTesting(record: .failed) {
      assertSnapshot(of: image2.sansStatusBar, as: snapshot)
    }
  }
}

// Source - https://stackoverflow.com/a/48110726
// Posted by Mark Leonard, modified by community. See post 'Timeline' for change history
// Retrieved 2026-06-02, License - CC BY-SA 4.0

public extension UIImage {
  func croppedImage(inRect rect: CGRect) -> UIImage {
    let rad: (Double) -> CGFloat = { deg in
      return CGFloat(deg / 180.0 * .pi)
    }
    var rectTransform: CGAffineTransform
    switch imageOrientation {
    case .left:
      let rotation = CGAffineTransform(rotationAngle: rad(90))
      rectTransform = rotation.translatedBy(x: 0, y: -size.height)
    case .right:
      let rotation = CGAffineTransform(rotationAngle: rad(-90))
      rectTransform = rotation.translatedBy(x: -size.width, y: 0)
    case .down:
      let rotation = CGAffineTransform(rotationAngle: rad(-180))
      rectTransform = rotation.translatedBy(x: -size.width, y: -size.height)
    default:
      rectTransform = .identity
    }
    rectTransform = rectTransform.scaledBy(x: scale, y: scale)
    let transformedRect = rect.applying(rectTransform)
    let imageRef = cgImage!.cropping(to: transformedRect)!
    let result = UIImage(cgImage: imageRef, scale: scale, orientation: imageOrientation)
    return result
  }

  var sansStatusBar: UIImage {
    let height: CGFloat = 32.0
    return croppedImage(inRect: .init(x: 0, y: height, width: self.size.width, height: self.size.height - height))
  }
}
