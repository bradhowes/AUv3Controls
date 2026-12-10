// Copyright © 2025 Brad Howes. All rights reserved.

import AsyncAlgorithms
import AVFoundation
import ComposableArchitecture
import CustomAlert
import Sharing
import SwiftUI

/**
 A modern rotary knob that shows and controls the floating-point value of an associated AUParameter.

 The knob control consists of two child features:

 - circular indicator representing the current value and that reponds to touch/nouse drags for value changes
 (``TrackFeature``)
 - title label that shows the name of the control and that temporarily shows the current value when it changes
 (``TitleFeature``)

 */
@Reducer
public struct KnobFeature {

  @ObservableState
  public struct State: Equatable {
    public let id: UInt64
    public let parameter: AUParameter?
    public let valueObservationCancelId: UUID?
    public let displayName: String
    public var track: TrackFeature.State
    public var title: TitleFeature.State
    public var scrollToDestination: UInt64?

    @ObservationStateIgnored
    public let normValueTransform: NormValueTransform
    @ObservationStateIgnored
    public let formatter: KnobValueFormatter

    public var valueEditorInfo: ValueEditorInfo?
    @ObservationStateIgnored public var observerToken: AUParameterObserverToken?

    @ObservationStateIgnored
    public var value: Double { normValueTransform.normToValue(track.norm) }

    public var valueChangeDebounce: Int = Theme.Knob.defaultValueChangeDebounce

    /**
     Initialze reducer with values from AUParameter definition.

     - parameter parameter: the `AUParameter` to use
     - parameter formatter: optional KnobValueFormatter to use
     */
    public init(parameter: AUParameter, formatter: KnobValueFormatter? = nil) {
      @Dependency(\.uuid) var uuid
      self.id = parameter.address
      self.parameter = parameter
      self.valueObservationCancelId = uuid()
      self.displayName = parameter.displayName

      let normValueTransform = NormValueTransform(parameter: parameter)
      self.normValueTransform = normValueTransform

      let formatter = formatter ?? KnobValueFormatter.for(parameter.unit)
      self.formatter = formatter

      self.title = .init(
        displayName: parameter.displayName,
        formatter: formatter,
        value: Double(parameter.value)
      )
      self.track = .init(
        normValueTransform: normValueTransform,
        norm: normValueTransform.valueToNorm(Double(parameter.value)),
        displayName: parameter.displayName
      )
    }

    /**
     Initialize reducer.

     - parameter value: initial value to use in control
     - parameter displayName: the display name for the control
     - parameter minimumValue: the minimum value of the control
     - parameter maximumValue: the maximum value of the control
     - parameter logarithmic: if `true` the control works in the logarithmic scale
     */
    public init(
      value: Double,
      displayName: String,
      minimumValue: Double,
      maximumValue: Double,
      logarithmic: Bool
    ) {
      @Dependency(\.uuid) var uuid
      let normValueTransform: NormValueTransform = .init(
        minimumValue: minimumValue,
        maximumValue: maximumValue,
        logScale: logarithmic
      )
      self.normValueTransform = normValueTransform
      let formatter = KnobValueFormatter.general()
      self.formatter = formatter
      self.id = uuid().asUInt64
      self.parameter = nil
      self.valueObservationCancelId = nil
      self.displayName = displayName
      self.track = .init(
        normValueTransform: normValueTransform,
        norm: normValueTransform.valueToNorm(value),
        displayName: displayName
      )
      self.title = .init(displayName: displayName, formatter: formatter, value: value)
    }
  }

  // public enum Action: BindableAction, Equatable, Sendable {
  public enum Action: Equatable, Sendable {
    // case binding(BindingAction<State>)
    case editorDismissed(String?)
    case performScrollTo(UInt64?)
    case setValue(Double)
    case setValueSilently(Double)
    case startValueObservation(debounceMilliseconds: Int)
    case stopValueObservation
    case title(TitleFeature.Action)
    case track(TrackFeature.Action)
    case valueChanged(Double)
  }

  private let notifyTrackValueChanged: ((AUParameterAddress) -> Void)?

  /**
   Intitialize instance.

   - parameter notifyTrackValueChanged closure to invoke when the parameter value changes.
   */
  public init(_ notifyTrackValueChanged: ((AUParameterAddress) -> Void)? = nil) {
    self.notifyTrackValueChanged = notifyTrackValueChanged
  }

  public var body: some Reducer<State, Action> {
    // BindingReducer()

    Scope(state: \.track, action: \.track) { TrackFeature() }
    Scope(state: \.title, action: \.title) { TitleFeature() }

    Reduce { state, action in
      switch action {
      // case .binding: return .none
      case .editorDismissed(let value): return editorDismissed(&state, value: value)
      case .performScrollTo(let id): return scrollTo(&state, id: id)
      case .setValue(let value): return setValue(&state, value: value, silently: false)
      case .setValueSilently(let value): return setValue(&state, value: value, silently: true)
      case .startValueObservation(let debounce): return startValueObservation(&state, debounceMilliseconds: debounce)
      case .stopValueObservation: return stopValueObservation(&state)
      case .title(let action): return processTitleAction(&state, action: action)
      case .track(let action): return processTrackAction(&state, action: action)
      case .valueChanged(let value): return parameterValueChanged(&state, value: value)
      }
    }
  }
}

private extension KnobFeature {

  /**
   Notification that the value editor is no longer active. Note that this may be called multiple times in a row, usually with
   a `nil` for `value`, but only once with a non-nil value if the edited value was accepted. Only perform work when there is
   an actual change to state, otherwise ignore. Also note that the non-nil instance may not be the first call, so no
   short-circuits that would prevent processing of a non-nil value.

   - parameter state the mutable state for the action
   - parameter value the new value from the editor
   */
  func editorDismissed(_ state: inout State, value: String?) -> Effect<Action> {
    print("KnobFeature.editorDismissed \(value ?? "nil")")

    state.scrollToDestination = nil
    state.valueEditorInfo = nil

    if let value,
       let editorValue = state.formatter.parse(value) {
      let newValue = state.normValueTransform.normToValue(state.normValueTransform.valueToNorm(editorValue))
      return .merge(
        trackValueChanged(state: state, value: newValue, cause: .value),
        parameterValueChanged(&state, value: newValue)
      )
    }
    return .none
  }

  func processTitleAction(_ state: inout State, action: TitleFeature.Action) -> Effect<Action> {
    if case .titleTapped = action {
      return showEditor(&state)
    }
    return .none
  }

  func processTrackAction(_ state: inout State, action: TrackFeature.Action) -> Effect<Action> {
    let effect: Effect<Action>
    switch action {
    case .dragStarted: effect = .send(.title(.dragActive(true)))
    case .dragChanged: effect = showValue(&state)
    case .dragEnded: effect = .send(.title(.dragActive(false)))
    case .normChanged(_): effect = .none
    case .valueChanged(_): effect = .none
    case .viewTapped(let taps):
      if taps == 1 {
        effect = showValue(&state)
      } else if taps == 2 {
        effect = showEditor(&state)
      } else {
        effect = .none
      }
    }

    let value = state.normValueTransform.normToValue(state.track.norm)
    return .merge(effect, trackValueChanged(state: state, value: value, cause: action.cause))
  }

  func scrollTo(_ state: inout State, id: UInt64?) -> Effect<Action> {
    state.scrollToDestination = id
    return .none
  }

  func setValue(_ state: inout State, value: Double, silently: Bool) -> Effect<Action> {
    if let observerToken = state.observerToken,
       let parameter = state.parameter {
      parameter.setValue(AUValue(value), originator: observerToken, atHostTime: 0, eventType: .value)
    }
    return silently ? .send(.track(.valueChanged(value))) : parameterValueChanged(&state, value: value)
  }

  func showEditor(_ state: inout State) -> Effect<Action> {
    let value = state.normValueTransform.normToValue(state.track.norm)
    state.valueEditorInfo = .init(
      value: state.formatter.forEditing(value),
      minimumValue: state.normValueTransform.minimumValue,
      maximumValue: state.normValueTransform.maximumValue,
      formatter: state.formatter,
      decimalAllowed: .allowed,
      signAllowed: state.normValueTransform.minimumValue < 0.0 ? .allowed : .none,
      locale: state.formatter.locale
    )
    return .none
  }

  func showValue(_ state: inout State) -> Effect<Action> {
    let value = state.normValueTransform.normToValue(state.track.norm)
    return .send(.title(.valueChanged(value)))
  }

  func startValueObservation(_ state: inout State, debounceMilliseconds: Int) -> Effect<Action> {
    state.valueChangeDebounce = debounceMilliseconds
    guard
      let parameter = state.parameter,
      let valueObservationCancelId = state.valueObservationCancelId
    else {
      return .none
    }

    // May be called again when the theme's debounce setting changes, so drop any existing observer first.
    if let observerToken = state.observerToken {
      parameter.removeParameterObserver(observerToken)
    }

    let (observerToken, stream) = parameter.startObserving()
    state.observerToken = observerToken

    return .run { [duration = state.valueChangeDebounce] send in
      if Task.isCancelled { return }
      for await value in stream.debounce(for: .milliseconds(duration)) {
        if Task.isCancelled { break }
        await send(.valueChanged(Double(value)))
      }
    }.cancellable(id: valueObservationCancelId, cancelInFlight: true)
  }

  func stopValueObservation(_ state: inout State) -> Effect<Action> {
    if let observerToken = state.observerToken {
      state.parameter?.removeParameterObserver(observerToken)
      state.observerToken = nil
    }
    if let valueObservationCancelId = state.valueObservationCancelId {
      return .cancel(id: valueObservationCancelId)
    }
    return .none
  }

  func trackValueChanged(state: State, value: Double, cause: AUParameterAutomationEventType?) -> Effect<Action> {
    if let cause, let parameter = state.parameter {
      let newValue = AUValue(value)
      if parameter.value != newValue {
        parameter.setValue(newValue, originator: state.observerToken, atHostTime: 0, eventType: cause)
        notifyTrackValueChanged?(parameter.address)
      }
    }
    return .none
  }

  func parameterValueChanged(_ state: inout State, value: Double) -> Effect<Action> {
    return .merge(
      .send(.title(.valueChanged(value))),
      .send(.track(.valueChanged(value)))
    )
  }
}

public struct KnobView: View {
  private var store: StoreOf<KnobFeature>
  @Environment(\.isEnabled) var enabled
  @Environment(\.auv3ControlsTheme) var theme
  @Environment(\.auv3ControlsGroupName) var groupName
  @Environment(\.scrollViewProxy) var proxy: ScrollViewProxy?
  @State private var editedValue: String = ""

  private var alertConfig: CustomAlertConfiguration {
    var config: CustomAlertConfiguration
    if #available(iOS 26, *) {
      config = .liquidGlass
    } else {
      config = .classic
    }
    config = config.alert { $0.titleColor(.gray) }
    return config
  }

  public init(store: StoreOf<KnobFeature>) {
    self.store = store
  }

  public var body: some View {
    VStack(alignment: .center, spacing: theme.knob.titleGap) {
      TrackView(store: store.scope(state: \.track, action: \.track))
      TitleView(store: store.scope(state: \.title, action: \.title))
    }
    .task(id: theme.knob.valueChangeDebounce) {
      await store.send(.startValueObservation(debounceMilliseconds: theme.knob.valueChangeDebounce)).finish()
    }
    .onChange(of: store.scrollToDestination) { _, newValue in
      guard let newValue, let proxy = proxy else { return }
      withAnimation {
        proxy.scrollTo(newValue)
      }
    }
    .id(store.id)
    .customAlert(
      groupName.isEmpty ? store.displayName : "\(groupName) \(store.displayName)",
      isPresented: Binding(
        get: { store.valueEditorInfo != nil },
        set: { _ in }
      ))
    {
      // NOTE: this can be called multiple times
      if let valueEditorInfo = store.valueEditorInfo {
        let _ = print("customAlert - \(String(describing: store.valueEditorInfo))")
        // Pass the theme explicitly since the alert may be hosted outside of this view's environment.
        EditorContent(
          text: $editedValue,
          valueEditorInfo: valueEditorInfo,
          theme: theme,
          dismissAction: { accepted in
            if accepted {
              store.send(.editorDismissed(editedValue))
            } else {
              store.send(.editorDismissed(nil))
            }
          }
        )
      }
    } actions: {
      MultiButton {
        Button {
          store.send(.editorDismissed(editedValue))
        } label: {
          Text("OK")
            .fontWeight(.bold)
            .foregroundStyle(theme.colors.text)
        }
        Button(role: .cancel) {
          store.send(.editorDismissed(nil))
        } label: {
          Text("Cancel")
        }
      }
    }
    .configureCustomAlert(alertConfig)
  }
}

#if DEBUG

struct KnobViewPreview: PreviewProvider {
  struct Demo: View {
    @State private var parameterValue: AUValue = 0.0
    // Held in @State so that re-creating `Demo` when the parent's theme changes does not replace them.
    @State private var store: StoreOf<KnobFeature>
    @State private var param: AUParameter
    @State private var tree: AUParameterTree

    init() {
      let param = AUParameterTree.createParameter(
        withIdentifier: "RELEASE",
        name: "Abc",
        address: 1,
        min: 0.0,
        max: 100.0,
        unit: .percent,
        unitName: "%",
        valueStrings: nil,
        dependentParameters: nil
      )
      let tree = AUParameterTree.createTree(withChildren: [param])
      let treeParam = tree.parameter(withAddress: 1)!
      self._tree = State(initialValue: tree)
      self._param = State(initialValue: treeParam)
      self._store = State(initialValue: Store(initialState: KnobFeature.State(parameter: treeParam)) { KnobFeature() })
    }

    var body: some View {
      NavigationStack {
        VStack {
          KnobView(store: store)
            .frame(width: 140, height: 140)
            .padding([.top, .bottom], 16)
          Button {
            store.send(.setValue(0.0))
          } label: {
            Text("Go to 0")
          }
          Button {
            store.send(.setValue(50.0))
          } label: {
            Text("Go to 50")
          }
          Button {
            store.send(.setValue(100.0))
          } label: {
            Text("Go to 100")
          }
          Text("AUParameter value: \(parameterValue)")
        }
        .onAppear {
          Task {
            let observationState = self.param.startObserving()
            for await value in observationState.1 {
              parameterValue = value
            }
          }
        }
      }
    }
  }

  static var previews: some View {
    struct DemoDemo: View {
      @State var knobLabelBehavior: Theme.Knob.LabelBehavior = .showInKnob
      @State var knobValueBehavior: Theme.Knob.ValueBehavior = .showWhenChanging
      var theme: Theme {
        .init(knob: .init(labelBehavior: knobLabelBehavior, valueBehavior: knobValueBehavior))
      }

      var body: some View {
        VStack {
          Demo()
            .auv3ControlsTheme(theme)
          Form {
            Picker("Label", selection: $knobLabelBehavior) {
              Text("In Knob").tag(Theme.Knob.LabelBehavior.showInKnob)
              Text("With Value").tag(Theme.Knob.LabelBehavior.showWithValue)
              Text("Swap With Value").tag(Theme.Knob.LabelBehavior.swapWithValue)
            }
            Picker("Value", selection: $knobValueBehavior) {
              Text("Always Show").tag(Theme.Knob.ValueBehavior.alwaysShow)
              Text("When Changing").tag(Theme.Knob.ValueBehavior.showWhenChanging)
            }
          }
        }
      }
    }

    return DemoDemo()
  }
}

#endif // DEBUG
