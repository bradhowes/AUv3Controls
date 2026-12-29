import AVFoundation
import Clocks
import ComposableArchitecture
import DependenciesTestSupport
import SnapshotTesting
import SwiftUI
import Testing

@testable import AUv3Controls

@MainActor
private final class Context {
  let param = AUParameterTree.createParameter(withIdentifier: "RELEASE", name: "Release", address: 1,
                                              min: 0.0, max: 100.0, unit: .generic, unitName: nil,
                                              valueStrings: nil, dependentParameters: nil)
  let clock = TestClock()
  let mainQueue = DispatchQueue.test
  let theme = Theme()

  lazy var test = TestStore(
    initialState: .init(
      displayName: param.displayName,
      formatter: KnobValueFormatter.general(1...4).locale(.testing),
      value: Double(param.value)
    )
  ) {
    TitleFeature()
  } withDependencies: {
    $0.continuousClock = clock
    $0.mainQueue = mainQueue.eraseToAnyScheduler()
  }

  lazy var live = Store(
    initialState: .init(
      displayName: param.displayName,
      formatter: KnobValueFormatter.general(1...4).locale(.testing),
      value: Double(param.value)
    )
  ) {
    TitleFeature()
  } withDependencies: {
    $0.continuousClock = ImmediateClock()
    $0.mainQueue = DispatchQueue.main.eraseToAnyScheduler()
  }

  init() {}
}

@Suite(.dependencies)
struct TitleFeatureTests {

  @MainActor
  @Test func initialization() {
    let ctx = Context()
    #expect(ctx.test.state.formattedValue == "")
  }

  @MainActor
  @Test func valueChanged() async {
    let ctx = Context()
    await ctx.test.send(.valueChanged(12.34, false)) { state in
      state.value = 12.34
      state.formattedValue = "12.34"
    }

    await ctx.clock.advance(by: .milliseconds(ctx.theme.knob.showValueDuration))

    await ctx.test.receive(.valueDisplayTimerFired) {
      $0.formattedValue = ""
    }
  }

  @MainActor
  @Test func valueChangedMultipleTimes() async {
    let ctx = Context()
    await ctx.test.send(.valueChanged(12.34, false)) { state in
      state.value = 12.34
      state.formattedValue = "12.34"
    }

    await ctx.clock.advance(by: .milliseconds(ctx.theme.knob.showValueDuration / 2))

    await ctx.test.send(.valueChanged(56.78, false)) { state in
      state.value = 56.78
      state.formattedValue = "56.78"
    }

    await ctx.clock.advance(by: .milliseconds(ctx.theme.knob.showValueDuration))

    await ctx.test.receive(.valueDisplayTimerFired) {
      $0.formattedValue = ""
    }
  }

  @MainActor
  @Test func stoppedShowingValue() async {
    let ctx = Context()
    await ctx.test.send(.valueChanged(12.34, false)) { state in
      state.value = 12.34
      state.formattedValue = "12.34"
    }
    await ctx.clock.advance(by: .milliseconds(ctx.theme.knob.showValueDuration))
    // await ctx.mainQueue.advance(by: .milliseconds(ctx.theme.knob.showValueDuration))
    await ctx.test.receive(.valueDisplayTimerFired) { state in
      state.formattedValue = ""
    }
  }

  @MainActor
  @Test func tapped() async {

    let ctx = Context()
    await ctx.test.send(.valueChanged(12.34, false)) { state in
      state.value = 12.34
      state.formattedValue = "12.34"
    }
    await ctx.test.send(.titleTapped) { state in
      state.formattedValue = ""
    }
    // Nothing should be running now.
  }

  @MainActor
  @Test func normalRendering() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      @State var store: StoreOf<TitleFeature>
      
      var body: some SwiftUI.View {
        TitleView(store: store)
      }
    }
    
    let view = MyView(
      store: Store(
        initialState: .init(
          displayName: ctx.param.displayName,
          formatter: KnobValueFormatter.general(1...2).locale(.testing),
          value: Double(ctx.param.value)
        )
      ) {
        TitleFeature()
      }
    )
    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }
  
  @MainActor
  @Test func showingValue() async throws {
    let ctx = Context()
    struct MyView: SwiftUI.View {
      @State var store: StoreOf<TitleFeature>

      var body: some SwiftUI.View {
        TitleView(store: store)
      }
    }

    let view = MyView(store: ctx.live)

    await view.store.send(TitleFeature.Action.valueChanged(12.34, false)).finish()

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }

  @MainActor
  @Test func preview() async throws {
    withDependencies { $0 = .live } operation: {
      let view = TitleViewPreview.previews
      withSnapshotTesting(record: .failed) {
        assertSnapshot(matching: view)
      }
    }
  }
}

struct MyView: SwiftUI.View {
  @State var store: StoreOf<TitleFeature>

  var body: some SwiftUI.View {
    TitleView(store: store)
  }
}
