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
  let clock = TestClock()
  let theme = Theme()
  let boolParam = AUParameterTree.createBoolean(withIdentifier: "Retrigger", name: "Retrigger", address: 1)
  let floatParam = AUParameterTree.createParameter(
    withIdentifier: "RELEASE",
    name: "Release",
    address: 2,
    min: 0.0,
    max: 100.0,
    unit: .generic,
    unitName: nil,
    valueStrings: nil,
    dependentParameters: nil
  )

  lazy var paramTree = AUParameterTree.createTree(withChildren: [boolParam, floatParam])

  lazy var boolStore = TestStore(initialState: ToggleFeature.State(parameter: paramTree.parameter(withAddress: 1)!)) {
    ToggleFeature { [weak self] address in
      guard let self else { return }
      changed[address] = changed[address]! + 1
    }
  } withDependencies: {
    $0.uuid = .incrementing
    $0.continuousClock = clock
  }

  lazy var floatStore = TestStore(
    initialState: KnobFeature.State(
      parameter: paramTree.parameter(withAddress: 2)!,
      formatter: KnobValueFormatter.general(1...3).locale(.testing)
    )
  ) {
    KnobFeature()
  } withDependencies: {
    $0.uuid = .incrementing
    $0.continuousClock = clock
  }

  var changed: [AUParameterAddress:Int] = [:]

  init() {
    changed[1] = 0
    changed[2] = 0
  }
}

@Suite(.dependencies)
struct DualityTests {

  @MainActor
  @Test func remoteBoolValueChanged() async {
    let ctx = Context()

    _ = await ctx.boolStore.withExhaustivity(.off) {
      await ctx.boolStore.send(.task)
    }

    ctx.boolParam.setValue(1.0, originator: nil)
    await ctx.boolStore.receive(.valueChanged(1.0)) { $0.isOn = true }

    ctx.boolParam.setValue(0.0, originator: nil)
    await ctx.boolStore.receive(.valueChanged(0.0)) { $0.isOn = false }

    await ctx.boolStore.send(.stopValueObservation) { $0.observerToken = nil }
    await ctx.boolStore.finish()

    #expect(ctx.changed[1] == 0)
    #expect(ctx.changed[2] == 0)
  }

  @MainActor
  @Test func remoteFloatValueChanged() async throws {
    let ctx = Context()
    _ = await ctx.floatStore.withExhaustivity(.off) {
      await ctx.floatStore.send(.startValueObservation(debounceMilliseconds: ctx.theme.knob.valueChangeDebounce))
    }

    ctx.floatParam.setValue(0.0, originator: nil)
    ctx.floatParam.setValue(0.5, originator: nil)
    ctx.floatParam.setValue(1.0, originator: nil)

    await ctx.floatStore.receive(.parameterValueChanged(1.0))
    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueChanged(1, false))) {
      $0.title.value = 1.0
      $0.title.formattedValue = "1"
    }

    await ctx.floatStore.receive(.track(.valueChanged(1))) {
      $0.track.norm = 0.01
    }

    await ctx.clock.advance(by: .milliseconds(Theme.Knob.defaultShowValueDuration))

    ctx.floatParam.setValue(12.5, originator: nil)

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

    await ctx.floatStore.receive(.parameterValueChanged(12.5))

    await ctx.clock.advance(by: .milliseconds(Theme.Knob.defaultShowValueDuration))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueChanged(12.5, false))) {
      $0.title.value = 12.5
      $0.title.formattedValue = "12.5"
    }

    await ctx.floatStore.receive(.track(.valueChanged(12.5))) {
      $0.track.norm = 0.125
    }

    ctx.floatParam.setValue(100.0, originator: nil)

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

    await ctx.floatStore.receive(.parameterValueChanged(100.0))

    await ctx.clock.advance(by: .milliseconds(Theme.Knob.defaultShowValueDuration))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueChanged(100, false))) {
      $0.title.formattedValue = "100"
      $0.title.value = 100
    }

    await ctx.floatStore.receive(.track(.valueChanged(100))) {
      $0.track.norm = 1
    }

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

    await ctx.floatStore.send(.stopValueObservation) {
      $0.observerToken = nil
    }

    await ctx.floatStore.finish()
  }

  @MainActor
  @Test func stateSetValue() async throws {
    let ctx = Context()
    _ = await ctx.floatStore.withExhaustivity(.off) {
      await ctx.floatStore.send(.startValueObservation(debounceMilliseconds: ctx.theme.knob.valueChangeDebounce))
    }

    await ctx.floatStore.send(.setValue(100.0))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueChanged(100, false))) {
      $0.title.value = 100
      $0.title.formattedValue = "100"
    }

    await ctx.floatStore.receive(.track(.valueChanged(100))) {
      $0.track.norm = 1.0
    }

    await ctx.clock.advance(by: .milliseconds(Theme.Knob.defaultShowValueDuration))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

    await ctx.floatStore.send(.setValue(50.0))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueChanged(50, false))) {
      $0.title.value = 50
      $0.title.formattedValue = "50"
    }

    await ctx.floatStore.receive(.track(.valueChanged(50))) {
      $0.track.norm = 0.5
    }

    await ctx.clock.advance(by: .milliseconds(Theme.Knob.defaultShowValueDuration))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

    await ctx.floatStore.send(.stopValueObservation) {
      $0.observerToken = nil
      $0.title.formattedValue = ""
    }

    await ctx.floatStore.finish()
  }

  @MainActor
  @Test func showEditor() async throws {
    let ctx = Context()

    _ = await ctx.floatStore.withExhaustivity(.off) {
      await ctx.floatStore.send(.startValueObservation(debounceMilliseconds: ctx.theme.knob.valueChangeDebounce))
    }

    await ctx.floatStore.send(.setValue(1.23))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueChanged(1.23, false))) {
      $0.title.value = 1.23
      $0.title.formattedValue = "1.23"
    }

    await ctx.floatStore.receive(.track(.valueChanged(1.23))) {
      $0.track.norm = 0.0123
    }

    await ctx.clock.advance(by: .milliseconds(Theme.Knob.defaultShowValueDuration))

//    $valueEditorInfo.withLock {
//      $0 = ValueEditorInfo(
//        id: 2,
//        displayName: "Release",
//        value: "1.23",
//        decimalAllowed: .allowed,
//        signAllowed: .allowed
//      )
//    }

    await ctx.clock.advance(by: .milliseconds(Theme.Knob.defaultShowValueDuration))

    await ctx.floatStore.receive(.delegate(.valueChanged))
    await ctx.floatStore.receive(.title(.valueDisplayTimerFired)) {
      $0.title.formattedValue = ""
    }

    
    await ctx.floatStore.send(.stopValueObservation) {
      $0.observerToken = nil
      $0.title.formattedValue = ""
    }

    await ctx.floatStore.finish()
  }
}
