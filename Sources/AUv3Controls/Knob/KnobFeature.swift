// Copyright © 2025 Brad Howes. All rights reserved.

import AsyncAlgorithms
import AVFoundation
import ComposableArchitecture
import OSLog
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
     - parameter formatter: optional ``KnobValueFormatter`` to use to format the value when shown to in view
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
     - parameter formatter: optional ``KnobValueFormatter`` to use to format the value when shown to in view
     */
    public init(
      value: Double,
      displayName: String,
      minimumValue: Double,
      maximumValue: Double,
      logarithmic: Bool,
      formatter: KnobValueFormatter? = nil
    ) {
      @Dependency(\.uuid) var uuid
      let normValueTransform: NormValueTransform = .init(
        minimumValue: minimumValue,
        maximumValue: maximumValue,
        logScale: logarithmic
      )
      self.normValueTransform = normValueTransform
      let formatter = formatter ?? KnobValueFormatter.general()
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

  public enum Action {
    /// VoiceOver adjustable action -- move the knob value up (`true`) or down (`false`) by ``accessibilityNormStep``.
    case accessibilityAdjusted(increment: Bool)
    /// VoiceOver custom action -- show the value editor so a new value can be entered.
    case accessibilityEditedValue
    /// Actions to delegate to the parent
    case delegate(Delegate)
    /// Value editor was dismissed
    case editorDismissed(String?)
    /// Knob view has gone away
    case onDisappear
    /// Notification that the AUParameter's value changed
    case parameterValueChanged(Double)
    /// Injection of a new value by parent.
    case setValue(Double)
    /// Injection of a new value that updates the indicator and any visible text.
    case setValueSilently(Double)
    /// Knob view is visible.
    case task(debounceMilliseconds: Int)
    /// Internal title view actions
    case title(TitleFeature.Action)
    /// Internal track view actions
    case track(TrackFeature.Action)

    @CasePathable
    public enum Delegate: Sendable {
      /// The user changed the value (drag, value editor, or VoiceOver). Not sent for changes made via `setValue`,
      /// `setValueSilently`, or by the host/automation changing the `AUParameter`.
      case valueChanged
    }
  }

  /// The amount in normalized space (0.0-1.0) that a single VoiceOver increment/decrement changes the knob.
  public static let accessibilityNormStep: Double = 0.01

  public init() {}

  public var body: some Reducer<State, Action> {
    Scope(state: \.track, action: \.track) { TrackFeature() }
    Scope(state: \.title, action: \.title) { TitleFeature() }

    Reduce { state, action in
      log.action("KnobFeature", action)
      return switch action {
      case .accessibilityAdjusted(let increment): accessibilityAdjusted(&state, increment: increment)
      case .accessibilityEditedValue: showEditor(&state)
      case .delegate: .none
      case .editorDismissed(let value): editorDismissed(&state, value: value)
      case .onDisappear: stopValueObservation(&state)
      case .parameterValueChanged(let value): parameterValueChanged(&state, value: value)
      case .setValue(let value): setValue(&state, value: value, silently: false)
      case .setValueSilently(let value): setValue(&state, value: value, silently: true)
      case .task(let debounce): startValueObservation(&state, debounceMilliseconds: debounce)
      case .title(let action): processTitleAction(&state, action: action)
      case .track(let action): processTrackAction(&state, action: action)
      }
    }
  }
}

private extension KnobFeature {

  /**
   Change the knob value by one VoiceOver step. The step is done in normalized space so that logarithmic knobs move
   in the same perceptual increments as when dragged. The track norm is updated immediately so that the
   accessibility value reported to VoiceOver reflects the change right away.

   - parameter state the mutable state for the action
   - parameter increment if `true` increase the value, otherwise decrease it
   */
  func accessibilityAdjusted(_ state: inout State, increment: Bool) -> Effect<Action> {
    let delta = increment ? Self.accessibilityNormStep : -Self.accessibilityNormStep
    let norm = (state.track.norm + delta).clamped(to: 0.0...1.0)
    guard norm != state.track.norm else { return .none }
    state.track.norm = norm
    let value = state.normValueTransform.normToValue(norm)
    return .merge(
      .send(.delegate(.valueChanged)),
      trackValueChanged(state: state, value: value, cause: .value),
      state.title.showValue(value, silently: false).map { .title($0) }
    )
  }

  /**
   Notification that the value editor is no longer active. Note that this may be called multiple times in a row, usually with
   a `nil` for `value`, but only once with a non-nil value if the edited value was accepted. Only perform work when there is
   an actual change to state, otherwise ignore. Also note that the non-nil instance may not be the first call, so no
   short-circuits that would prevent processing of a non-nil value.

   - parameter state the mutable state for the action
   - parameter value the new value from the editor
   */
  func editorDismissed(_ state: inout State, value: String?) -> Effect<Action> {
    state.valueEditorInfo = nil
    if let value,
       let editorValue = state.formatter.parse(value) {
      let newValue = state.normValueTransform.normToValue(state.normValueTransform.valueToNorm(editorValue))
      return .merge(
        .send(.delegate(.valueChanged)),
        trackValueChanged(state: state, value: newValue, cause: .value),
        parameterValueChanged(&state, value: newValue)
      )
    }
    return .none
  }

  /// Update the knob to show a new value. Does not notify the delegate since the change did not come from the user.
  func parameterValueChanged(_ state: inout State, value: Double) -> Effect<Action> {
    showNewValue(&state, value: value, silently: false)
  }

  /**
   Update the track and title to show a new value.

   - parameter state the mutable state for the action
   - parameter value the new value to show
   - parameter silently if `true` the title does not temporarily reveal the value
   */
  func showNewValue(_ state: inout State, value: Double, silently: Bool) -> Effect<Action> {
    state.track.norm = state.normValueTransform.valueToNorm(value)
    return state.title.showValue(value, silently: silently).map { .title($0) }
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
    case .dragStarted: effect = state.title.setDragActive(true).map { .title($0) }
    case .dragChanged: effect = showValue(&state)
    case .dragEnded: effect = state.title.setDragActive(false).map { .title($0) }
    case .viewTapped(let taps):
      if taps == 1 {
        effect = showValue(&state)
      } else if taps == 2 {
        effect = showEditor(&state)
      } else {
        effect = .none
      }
    }

    // Only drag actions change the value here. Taps only reveal the value or open the editor.
    guard let cause = action.cause else { return effect }

    let value = state.normValueTransform.normToValue(state.track.norm)
    return .merge(
      effect,
      .send(.delegate(.valueChanged)),
      trackValueChanged(state: state, value: value, cause: cause)
    )
  }

  func setValue(_ state: inout State, value: Double, silently: Bool) -> Effect<Action> {
    if let observerToken = state.observerToken,
       let parameter = state.parameter {
      parameter.setValue(AUValue(value), originator: observerToken, atHostTime: 0, eventType: .value)
    }
    return showNewValue(&state, value: value, silently: silently)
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
    return state.title.showValue(value, silently: false).map { .title($0) }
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
    parameter.setValue(AUValue(state.value), originator: observerToken, atHostTime: 0, eventType: .value)

    return .run { [duration = state.valueChangeDebounce] send in
      if Task.isCancelled { return }
      for await value in stream.debounce(for: .milliseconds(duration)) {
        if Task.isCancelled { break }
        await send(.parameterValueChanged(Double(value)))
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
      }
    }
    return .none
  }
}

private let log: Logger = .init(category: "KnobFeature")

public struct KnobView: View {
  private var store: StoreOf<KnobFeature>
  @Environment(\.isEnabled) var enabled
  @Environment(\.auv3ControlsTheme) var theme
  @Environment(\.auv3ControlsGroupName) var groupName

  public init(store: StoreOf<KnobFeature>) {
    self.store = store
  }

  private var title: String { groupName.isEmpty ? store.displayName : "\(groupName) \(store.displayName)" }

  public var body: some View {
    VStack(alignment: .center, spacing: theme.knob.titleGap) {
      TrackView(store: store.scope(state: \.track, action: \.track))
      TitleView(store: store.scope(state: \.title, action: \.title))
    }
    // Present the knob to assistive technologies as a single adjustable control. The child views are visual only.
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(title)
    .accessibilityValue(store.formatter.forDisplay(store.value))
    .accessibilityHint("Swipe up or down to adjust. Use the Edit Value action to enter a value.")
    .accessibilityAdjustableAction { direction in
      guard enabled else { return }
      switch direction {
      case .increment: store.send(.accessibilityAdjusted(increment: true))
      case .decrement: store.send(.accessibilityAdjusted(increment: false))
      @unknown default: break
      }
    }
    .accessibilityAction(named: "Edit Value") {
      guard enabled else { return }
      store.send(.accessibilityEditedValue)
    }
    .task(id: theme.knob.valueChangeDebounce) {
      await store.send(.task(debounceMilliseconds: theme.knob.valueChangeDebounce)).finish()
    }
    .onDisappear { store.send(.onDisappear) }
    .knobValueEditor(theme: theme, title: title, store: store)
    // .id(store.id)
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
