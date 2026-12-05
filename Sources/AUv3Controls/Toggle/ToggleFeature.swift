// Copyright © 2025 Brad Howes. All rights reserved.

import AVFoundation
import Clocks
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

    public init(parameter: AUParameter, isOn: Bool = false) {
      self.isOn = isOn
      self.parameter = parameter
      self.displayName = parameter.displayName
      self.valueObservationCancelId = "valueObservationCancelId[AUParameter: \(parameter.address)])"
      self.observerToken = nil
      parameter.setValue(isOn.asValue, originator: nil)
    }

    public init(isOn: Bool = false, displayName: String) {
      self.isOn = isOn
      self.parameter = nil
      self.displayName = displayName
      self.valueObservationCancelId = nil
      self.observerToken = nil
    }
  }

  public enum Action: BindableAction, Equatable, Sendable {
    case binding(BindingAction<State>)
    case setValue(Bool)
    case stopValueObservation
    case task
    case toggleTapped(Bool)
    case valueChanged(AUValue)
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
    BindingReducer()
    Reduce { state, action in
      switch action {
      case .binding: return .none
      case let .setValue(value): return setValue(&state, value: value)
      case .stopValueObservation: return stopValueObservation(&state)
      case .task: return startValueObservation(&state)
      case .toggleTapped(let value): return setValue(&state, value: value)
      case .valueChanged(let value):
        state.isOn = value.asBool
        return .none
      }
    }
  }
}

extension ToggleFeature {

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
        await send(.valueChanged(value))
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
}

public struct DefaultTextView: View {
  let value: String

  public var body: some View {
    Text(value)
  }
}

public struct ToggleView<Content: View>: View {
  @Bindable private var store: StoreOf<ToggleFeature>
  @Environment(\.auv3ControlsTheme) private var theme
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
          .lineLimit(1)
      }
    }
    .toggleStyle(.checked(theme: theme))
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
  static let param2 = AUParameterTree.createBoolean(withIdentifier: "Monophonic", name: "Monophonic", address: 2)

  @State static var store1 = Store(initialState: ToggleFeature.State(parameter: param1)) {
    ToggleFeature()
  }

  @State static var store2 = Store(initialState: ToggleFeature.State(parameter: param2, isOn: true)) {
    ToggleFeature()
  }

  static var previews: some View {
    VStack(alignment: .leading, spacing: 12) {
      ToggleView(store: store1) { Text(store1.displayName) }
      ToggleView(store: store2) { Text(store2.displayName) }
      Button {
        store1.send(.valueChanged(store1.isOn ? 0.0 : 1.0))
      } label: {
        Text("Toggle Parameter 1")
      }
      Button {
        store2.send(.valueChanged(store2.isOn ? 0.0 : 1.0))
      } label: {
        Text("Toggle Parameter 2")
      }
    }.auv3ControlsTheme(.init())
  }
}

#endif // DEBUG
