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
  let param = AUParameterTree.createBoolean(withIdentifier: "RETRIGGER", name: "Retrigger", address: 10)
  lazy var tree = AUParameterTree.createTree(withChildren: [param])

  func makeStore() -> TestStoreOf<ToggleFeature> {
    TestStore(initialState: ToggleFeature.State(parameter: tree.parameter(withAddress: 10)!)) {
      ToggleFeature()
    }
  }
}

@Suite(.dependencies)
struct ToggleFeatureTests {

  @MainActor
  @Test func initialization() {
    let ctx = Context()
    let store = ctx.makeStore()
    #expect(store.state.parameter?.address == 10)
    #expect(store.state.parameter?.displayName == "Retrigger")
    #expect(store.state.parameter?.identifier == "RETRIGGER")
    #expect(store.state.parameter?.minValue == 0.0)
    #expect(store.state.parameter?.maxValue == 1.0)
    #expect(store.state.parameter?.value == 0.0)
    #expect(!store.state.isOn)
  }

  @MainActor
  @Test func initializationUsesParameterValue() {
    let ctx = Context()
    let param = ctx.tree.parameter(withAddress: 10)!
    param.value = 1.0

    let state = ToggleFeature.State(parameter: param)

    #expect(state.isOn)
    // Creating the state must not change the parameter's value.
    #expect(param.value == 1.0)
  }

  @MainActor
  @Test func toggleObservations() async {
    let ctx = Context()
    let store = ctx.makeStore()

    _ = await store.withExhaustivity(.off) {
      await store.send(.task)
    }

    ctx.param.setValue(1.0, originator: nil)
    await store.receive(\.parameterValueChanged, 1.0) { $0.isOn = true }

    ctx.param.setValue(0.0, originator: nil)
    await store.receive(\.parameterValueChanged, 0.0) { $0.isOn = false }

    await store.send(.stopValueObservation) {
      $0.observerToken = nil
    }
  }

  @MainActor
  @Test func toggling() async {
    let ctx = Context()
    let store = ctx.makeStore()

    _ = await store.withExhaustivity(.off) {
      await store.send(.task)
    }

    await store.send(.toggleTapped(true)) {
      $0.isOn = true
    }

    await store.receive(\.delegate.valueChanged)
    #expect(ctx.param.value == 1.0)

    await store.send(.toggleTapped(false)) {
      $0.isOn = false
    }

    await store.receive(\.delegate.valueChanged)
    #expect(ctx.param.value == 0.0)

    await store.send(.stopValueObservation) {
      $0.observerToken = nil
    }
  }

  @MainActor
  @Test func setValue() async {
    let ctx = Context()
    let store = ctx.makeStore()

    _ = await store.withExhaustivity(.off) {
      await store.send(.task)
    }

    await store.send(.setValue(true)) {
      $0.isOn = true
    }
    #expect(ctx.param.value == 1.0)

    await store.send(.setValue(false)) {
      $0.isOn = false
    }
    #expect(ctx.param.value == 0.0)

    await store.send(.stopValueObservation) {
      $0.observerToken = nil
    }
  }

  @MainActor
  @Test func offRendering() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      @State var store: StoreOf<ToggleFeature>

      var body: some SwiftUI.View {
        ToggleView(store: store) { Text(store.displayName) }
      }
    }

    ctx.param.value = 0.0
    let view = MyView(store: Store(initialState: .init(parameter: ctx.param)) {
      ToggleFeature()
    })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }

    await view.store.send(.stopValueObservation).finish()
  }

  @MainActor
  @Test func onRendering() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      @State var store: StoreOf<ToggleFeature>

      var body: some SwiftUI.View {
        ToggleView(store: store) { Text(store.displayName) }
      }
    }

    ctx.param.value = 1.0
    let view = MyView(store: Store(initialState: .init(parameter: ctx.param)) {
      ToggleFeature()
    })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }

    await view.store.send(.stopValueObservation).finish()
  }

  @MainActor
  @Test func toggleViewPreview() async throws {
    let view = ToggleViewPreview.previews
    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }
}
