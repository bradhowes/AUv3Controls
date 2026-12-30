// Copyright © 2025 Brad Howes. All rights reserved.

import AVFoundation
import ComposableArchitecture
import SwiftUI

@Reducer
public struct ToggleFeature {

  @ObservableState
  public struct State: Equatable {
    public var isOn: Bool
    public let parameter: AUParameter?
    public let displayName: String
    public let valueObservationCancelId: String?

    @ObservationStateIgnored internal var observerToken: AUParameterObserverToken?

    /**
     Initialize state from an `AUParameter`. The initial `isOn` value comes from the parameter's current value; the
     parameter itself is not modified.

     - parameter parameter: the `AUParameter` to control
     */
    public init(parameter: AUParameter) {
      self.isOn = parameter.value.asBool
      self.parameter = parameter
      self.displayName = parameter.displayName
      self.valueObservationCancelId = "valueObservationCancelId[AUParameter: \(parameter.address)])"
      self.observerToken = nil
    }

    public init(isOn: Bool = false, displayName: String) {
      self.isOn = isOn
      self.parameter = nil
      self.displayName = displayName
      self.valueObservationCancelId = nil
      self.observerToken = nil
    }
  }

  public enum Action {
    case delegate(Delegate)
    case parameterValueChanged(AUValue)
    case setValue(Bool)
    case stopValueObservation
    case task
    case toggleTapped(Bool)

    @CasePathable
    public enum Delegate: Sendable {
      /// The user tapped the toggle. Not sent for changes made via `setValue` or by the host/automation changing the
      /// `AUParameter`.
      case valueChanged
    }
  }

  private let notifyToggleValueChanged: ((AUParameterAddress) -> Void)?

  /**
   Intitialize instance.

   - parameter notifyToggleValueChanged closure to invoke when the parameter value changes.
   */
  public init(notifyToggleValueChanged: ((AUParameterAddress) -> Void)? = nil) {
    self.notifyToggleValueChanged = notifyToggleValueChanged
  }

  public var body: some Reducer<State, Action> {
    Reduce { state, action in
      switch action {
      case .delegate: .none
      case .parameterValueChanged(let value): parameterValueChanged(&state, value: value)
      case let .setValue(value): setValue(&state, value: value)
      case .stopValueObservation: stopValueObservation(&state)
      case .task: startValueObservation(&state)
      case .toggleTapped(let value): toggleTapped(&state, value: value)
      }
    }
  }
}

extension ToggleFeature {

  private func parameterValueChanged(_ state: inout State, value: AUValue) -> Effect<Action> {
    state.isOn = value.asBool
    return .none
  }

  private func setValue(_ state: inout State, value: Bool) -> Effect<Action> {
    state.isOn = value
    if let parameter = state.parameter,
       let observerToken = state.observerToken {
      let newValue = state.isOn.asValue
      parameter.setValue(
        newValue,
        originator: observerToken,
        atHostTime: 0,
        eventType: .value
      )
      notifyToggleValueChanged?(parameter.address)
    }
    return .none
  }

  private func startValueObservation(_ state: inout State) -> Effect<Action> {
    guard
      let parameter = state.parameter,
      let valueObservationCancelId = state.valueObservationCancelId
    else {
      return .none
    }
    let stream: AsyncStream<AUValue>
    (state.observerToken, stream) = parameter.startObserving()
    return .run { send in
      for await value in stream {
        await send(.parameterValueChanged(value))
      }
    }.cancellable(id: valueObservationCancelId, cancelInFlight: true)
  }

  private func stopValueObservation(_ state: inout State) -> Effect<Action> {
    guard
      let token = state.observerToken,
      let parameter = state.parameter,
      let valueObservationCancelId = state.valueObservationCancelId
    else {
      return .none
    }
    parameter.removeParameterObserver(token)
    state.observerToken = nil
    return .cancel(id: valueObservationCancelId)
  }

  private func toggleTapped(_ state: inout State, value: Bool) -> Effect<Action> {
    .merge(
      setValue(&state, value: value),
      .send(.delegate(.valueChanged))
    )
  }
}

public struct DefaultTextView: View {
  let value: String

  public var body: some View {
    Text(value)
  }
}

public struct ToggleView<Content: View>: View {
  @Bindable private var store: StoreOf<ToggleFeature>
  private var content: Content?

  public init(store: StoreOf<ToggleFeature>, @ViewBuilder content: () -> Content) {
    self.store = store
    self.content = content()
  }

  public var body: some View {
    Toggle(isOn: $store.isOn.sending(\.toggleTapped)) {
      if content != nil {
        content
      } else {
        Text(store.displayName)
      }
    }
    .toggleStyle(.checked)
    .task { await store.send(.task).finish() }
    .onDisappear { store.send(.stopValueObservation) }
  }
}

extension ToggleView where Content == EmptyView {

  public init(store: StoreOf<ToggleFeature>) {
    self.store = store
  }
}

#if DEBUG

struct ToggleViewPreview: PreviewProvider {
  static let param1 = AUParameterTree.createBoolean(withIdentifier: "Retrigger", name: "Retrigger", address: 1)
  static let param2 = {
    let param = AUParameterTree.createBoolean(withIdentifier: "Monophonic", name: "Monophonic", address: 2)
    param.value = 1.0
    return param
  }()

  @State static var store1 = Store(initialState: ToggleFeature.State(parameter: param1)) {
    ToggleFeature()
  }

  @State static var store2 = Store(initialState: ToggleFeature.State(parameter: param2)) {
    ToggleFeature()
  }

  static var previews: some View {
    VStack(alignment: .leading, spacing: 12) {
      ToggleView(store: store1) { Text(store1.displayName) }
      ToggleView(store: store2) { Text(store2.displayName) }
      Button {
        store1.send(.parameterValueChanged(store1.isOn ? 0.0 : 1.0))
      } label: {
        Text("Toggle Parameter 1")
      }
      Button {
        store2.send(.parameterValueChanged(store2.isOn ? 0.0 : 1.0))
      } label: {
        Text("Toggle Parameter 2")
      }
    }.auv3ControlsTheme(.init())
  }
}

#endif // DEBUG
