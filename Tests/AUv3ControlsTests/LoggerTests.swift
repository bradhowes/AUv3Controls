import SwiftUI
import Testing
import os

@testable import AUv3Controls

struct LoggerTests {

  func canThrow() throws {}
  func canThrowAndReturn() throws -> String { "hello" }
  func plain() {}
  func plainAndReturn() -> String { "world" }

  @Test func logger() throws {
    let log: Logger = .init(category: "mother")

    try log.measure("block that throws") {
      try canThrow()
    }

    var value = try log.measure("block that throws and returns") {
      try canThrowAndReturn()
    }

    #expect(value == "hello")

    log.measure("block") {
      plain()
    }

    value = log.measure("block that returns") {
      plainAndReturn()
    }

    #expect(value == "world")
  }
}
