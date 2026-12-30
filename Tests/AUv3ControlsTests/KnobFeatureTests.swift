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
  let theme = Theme()
  let param = AUParameterTree.createParameter(withIdentifier: "RELEASE", name: "Release", address: 1,
                                              min: 0.0, max: 100.0, unit: .generic, unitName: nil,
                                              valueStrings: nil, dependentParameters: nil)
  let tree: AUParameterTree

  lazy var test = TestStore(initialState: .init(parameter: param, formatter: .for(param.unit).locale(.testing))) {
    KnobFeature() { [weak self] address in
      guard let self else { return }
      changed[address] = changed[address]! + 1
    }
  }
  var changed: [AUParameterAddress:Int] = [:]

  init() {
    tree = AUParameterTree.createTree(withChildren: [param])
    changed[1] = 0
    changed[2] = 0
  }
}

@Suite(.dependencies {
  $0.continuousClock = ImmediateClock()
  $0.uuid = .incrementing
})
struct KnobFeatureTests {

  @MainActor
  @Test func valueChanged() async throws {
    let ctx = Context()
    await ctx.test.send(.track(.dragChanged(0.36))) { state in
      state.track.norm = 0.3600000000000
    }
    #expect(ctx.test.state.value == 36.0)

    await ctx.test.receive(.title(.valueChanged(36, false))) {
      $0.title.value = 36
      $0.title.formattedValue = "36"
    }

    @Dependency(\.continuousClock) var clock

    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }
    await ctx.test.send(.track(.dragChanged(0.0))) { state in
      state.track.norm = 0.0
    }

    await ctx.test.receive(.title(.valueChanged(0, false))) {
      $0.title.value = 0
      $0.title.formattedValue = "0"
    }

    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) { state in
      state.title.formattedValue = ""
    }
    #expect(ctx.changed[1] == 2)
  }

  @MainActor
  @Test func valueChangedSilently() async throws {
    let ctx = Context()
    await ctx.test.send(.track(.dragChanged(0.36))) { state in
      state.track.norm = 0.3600000000000
    }
    #expect(ctx.test.state.value == 36.0)

    await ctx.test.receive(.title(.valueChanged(36, false))) {
      $0.title.value = 36
      $0.title.formattedValue = "36"
    }

    @Dependency(\.continuousClock) var clock
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

    await ctx.test.send(.setValueSilently(25.0))
    await ctx.test.receive(.title(.valueChanged(25.0, true))) {
      $0.title.formattedValue = "25"
      $0.title.value = 25.0
    }
    await ctx.test.receive(.track(.valueChanged(25))) {
      $0.track.norm = 0.25
    }
    await ctx.test.send(.track(.dragChanged(0.0))) { state in
      state.track.norm = 0.0
    }

    await ctx.test.receive(.title(.valueChanged(0.0, false))) {
      $0.title.value = 0
      $0.title.formattedValue = "0"
    }

    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) { state in
      state.title.formattedValue = ""
    }
    #expect(ctx.changed[1] == 2)
  }

  @MainActor
  @Test func dragChanged() async throws {
    let ctx = Context()
    await ctx.test.send(.track(.dragChanged(0.18))) { state in
      state.track.norm = 0.18
    }
    #expect(ctx.test.state.value == 18.0)

    await ctx.test.receive(.title(.valueChanged(18, false))) {
      $0.title.value = 18
      $0.title.formattedValue = "18"
    }

    @Dependency(\.continuousClock) var clock
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }
    await ctx.test.finish()
  }

  @MainActor
  @Test func dragEnded() async throws {
    let ctx = Context()
    await ctx.test.send(.track(.dragChanged(0.18))) { state in
      state.track.norm = 0.180000000000000
    }

    #expect(ctx.test.state.value == 18.0)

    await ctx.test.receive(.title(.valueChanged(18, false))) {
      $0.title.value = 18
      $0.title.formattedValue = "18"
    }

    @Dependency(\.continuousClock) var clock
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }
    await ctx.test.send(.track(.dragEnded(0.30))) { state in
      state.track.norm = 0.3
    }

    await ctx.test.receive(.title(.dragActive(false)))

    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueDisplayTimerFired))
    await ctx.test.finish()
  }

  @MainActor
  @Test func showEditor() async throws {
    let ctx = Context()
    await ctx.test.send(.track(.dragChanged(0.36))) { state in
      state.track.norm = 0.3600000000000000
    }

    #expect(ctx.test.state.value == 36.0)

    await ctx.test.receive(.title(.valueChanged(36, false))) {
      $0.title.value = 36
      $0.title.formattedValue = "36"
    }

    await ctx.test.receive(.delegate(.valueChanged))

    @Dependency(\.continuousClock) var clock
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

//    await ctx.test.send(.title(.titleTapped)) {
//      $0.$valueEditorInfo.withLock {
//        $0 = ValueEditorInfo(
//          id: ctx.param.address,
//          displayName: ctx.param.displayName,
//          value: "36",
//          decimalAllowed: .allowed,
//          signAllowed: ctx.param.minValue < 0.0 ? .allowed : .none,
//          locale: .testing
//        )
//      }
//    }

    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))

    #expect(ctx.changed[1] == 1)
  }

  @MainActor
  @Test func showEditorViaDoubleTap() async throws {
    let ctx = Context()

    _ = await ctx.test.withExhaustivity(.off(showSkippedAssertions: false)) {
      await ctx.test.send(.startValueObservation(debounceMilliseconds: ctx.theme.knob.valueChangeDebounce))
    }

    await ctx.test.send(.track(.dragChanged(0.36))) {
      $0.track.norm = 0.3600000000000000
    }

    await ctx.test.receive(.title(.valueChanged(36, false))) {
      $0.title.value = 36
      $0.title.formattedValue = "36"
    }

    await ctx.test.receive(.delegate(.valueChanged))

    @Dependency(\.continuousClock) var clock
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

//    await ctx.test.send(.track(.viewTapped(times: 2))) {
//      $0.$valueEditorInfo.withLock {
//        $0 = ValueEditorInfo(
//          id: ctx.param.address,
//          displayName: ctx.param.displayName,
//          value: "36",
//          decimalAllowed: .allowed,
//          signAllowed: ctx.param.minValue < 0.0 ? .allowed : .none,
//          locale: .testing
//        )
//      }
//    }

    await ctx.test.send(.stopValueObservation) {
      $0.observerToken = nil
    }

    await ctx.test.finish()

    #expect(ctx.changed[1] == 1)
  }

  @MainActor
  @Test func accessibilityAdjust() async throws {
    let ctx = Context()
    @Dependency(\.continuousClock) var clock

    await ctx.test.send(.accessibilityAdjust(increment: true)) {
      $0.track.norm = 0.01
    }
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueChanged(1, false))) {
      $0.title.value = 1
      $0.title.formattedValue = "1"
    }
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }
    #expect(ctx.param.value == 1.0)

    await ctx.test.send(.accessibilityAdjust(increment: false)) {
      $0.track.norm = 0.0
    }
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueChanged(0, false))) {
      $0.title.value = 0
      $0.title.formattedValue = "0"
    }
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }
    #expect(ctx.param.value == 0.0)

    // Already at the minimum, so nothing changes.
    await ctx.test.send(.accessibilityAdjust(increment: false))
    await ctx.test.finish()
    #expect(ctx.changed[1] == 2)
  }

  @MainActor
  @Test func accessibilityEditValue() async throws {
    let ctx = Context()
    await ctx.test.send(.accessibilityEditValue) {
      $0.valueEditorInfo = ValueEditorInfo(
        value: "0",
        minimumValue: 0.0,
        maximumValue: 100.0,
        formatter: $0.formatter,
        decimalAllowed: .allowed,
        signAllowed: .none,
        locale: $0.formatter.locale
      )
    }
    await ctx.test.send(.editorDismissed("42")) {
      $0.valueEditorInfo = nil
    }
    await ctx.test.receive(.delegate(.valueChanged))
    await ctx.test.receive(.title(.valueChanged(42, false))) {
      $0.title.value = 42
      $0.title.formattedValue = "42"
    }
    await ctx.test.receive(.track(.valueChanged(42))) {
      $0.track.norm = 0.42
    }
    @Dependency(\.continuousClock) var clock
    try await clock.sleep(for: .milliseconds(Theme.Knob.defaultShowValueDuration))
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }
    await ctx.test.finish()
    #expect(ctx.param.value == 42.0)
  }

  @MainActor
  @Test func tapDoesNotNotifyDelegate() async throws {
    let ctx = Context()
    // A single tap only reveals the current value -- it must not report a value change.
    await ctx.test.send(.track(.viewTapped(times: 1)))
    await ctx.test.receive(.title(.valueChanged(0, false))) {
      $0.title.formattedValue = "0"
    }
    await ctx.test.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }
    await ctx.test.finish()
    #expect(ctx.changed[1] == 0)
  }

  @MainActor
  @Test func loneStopObservation() async {
    let ctx = Context()
    await ctx.test.send(.stopValueObservation)
    await ctx.test.finish()
  }

  @MainActor
  @Test func changedValue() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      @State var store: StoreOf<KnobFeature>

      var body: some SwiftUI.View {
        KnobView(store: store)
      }
    }

    let store = Store(initialState: .init(parameter: ctx.param, formatter: .for(ctx.param.unit).locale(.testing))) {
      KnobFeature()
    }
    let view = MyView(store: store)

    await view.store.send(
      KnobFeature.Action.track(.dragChanged(0.3))).finish()

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }

  @MainActor
  @Test func preview() async throws {
    withDependencies { $0 = .live } operation: {
      let view = KnobViewPreview.previews
      withSnapshotTesting(record: .failed) {
        assertSnapshot(matching: view, size: .init(width: 400, height: 600))
      }
    }
  }
}
