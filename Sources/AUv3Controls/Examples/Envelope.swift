// Copyright © 2025 Brad Howes. All rights reserved.

import AVFoundation
import ComposableArchitecture
import SwiftUI

@Reducer
struct EnvelopeFeature {

  @ObservableState
  struct State: Equatable {
    var enabled: ToggleFeature.State
    var locked: ToggleFeature.State
    var delay: KnobFeature.State
    var attack: KnobFeature.State
    var hold: KnobFeature.State
    var decay: KnobFeature.State
    var sustain: KnobFeature.State
    var release: KnobFeature.State

    init(
      delay: AUParameter,
      attack: AUParameter,
      hold: AUParameter,
      decay: AUParameter,
      sustain: AUParameter,
      release: AUParameter
    ) {
      self.enabled = ToggleFeature.State(isOn: true, displayName: "On")
      self.locked = ToggleFeature.State(isOn: false, displayName: "Lock")
      self.delay = KnobFeature.State(parameter: delay)
      self.attack = KnobFeature.State(parameter: attack)
      self.hold = KnobFeature.State(parameter: hold)
      self.decay = KnobFeature.State(parameter: decay)
      self.sustain = KnobFeature.State(parameter: sustain)
      self.release = KnobFeature.State(parameter: release)
    }
  }

  enum Action {
    case enabled(ToggleFeature.Action)
    case locked(ToggleFeature.Action)
    case delay(KnobFeature.Action)
    case attack(KnobFeature.Action)
    case hold(KnobFeature.Action)
    case decay(KnobFeature.Action)
    case sustain(KnobFeature.Action)
    case release(KnobFeature.Action)
  }

  var body: some ReducerOf<Self> {
    Scope(state: \.enabled, action: \.enabled) { ToggleFeature() }
    Scope(state: \.locked, action: \.locked) { ToggleFeature() }
    Scope(state: \.delay, action: \.delay) { KnobFeature() }
    Scope(state: \.attack, action: \.attack) { KnobFeature() }
    Scope(state: \.hold, action: \.hold) { KnobFeature() }
    Scope(state: \.decay, action: \.decay) { KnobFeature() }
    Scope(state: \.sustain, action: \.sustain) { KnobFeature() }
    Scope(state: \.release, action: \.release) { KnobFeature() }

    Reduce { _, action in
      switch action {
      case .enabled: return .none
      case .locked: return .none
      case .delay: return .none
      case .attack: return .none
      case .hold: return .none
      case .decay: return .none
      case .sustain: return .none
      case .release: return .none
      }
    }
  }
}

struct EnvelopeView: View {
  private let title: String
  @Bindable private var store: StoreOf<EnvelopeFeature>

  init(title: String, store: StoreOf<EnvelopeFeature>) {
    self.title = title
    self.store = store
  }

  var body: some View {
    NamedKnobCollectionContainer(
      enabled: store.enabled.isOn,
      title: title,
      onOff: ToggleView(store: store.scope(state: \.enabled, action: \.enabled)),
      globalLock: ToggleView(store: store.scope(state: \.locked, action: \.locked)) { Image(systemName: "lock") }
    ) {
      HStack(alignment: .center, spacing: 8) {
        KnobView(store: store.scope(state: \.delay, action: \.delay))
        KnobView(store: store.scope(state: \.attack, action: \.attack))
        KnobView(store: store.scope(state: \.hold, action: \.hold))
        KnobView(store: store.scope(state: \.decay, action: \.decay))
        KnobView(store: store.scope(state: \.sustain, action: \.sustain))
        KnobView(store: store.scope(state: \.release, action: \.release))
      }
      .auv3ControlsGroupName(title)
    }
  }
}

struct AmpEnvelopeView: View {
  @Environment(\.auv3ControlsTheme) private var theme
  let store: StoreOf<EnvelopeFeature>

  var body: some View {
    ScrollView(.horizontal) {
      EnvelopeView(title: "Amp", store: store)
        .padding(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
        .border(theme.colors.controlForeground)
    }
  }
}

struct ModEnvelopeView: View {
  @Environment(\.auv3ControlsTheme) private var theme
  let store: StoreOf<EnvelopeFeature>

  var body: some View {
    ScrollView(.horizontal) {
      EnvelopeView(title: "Mod", store: store)
        .padding(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
        .border(theme.colors.controlForeground)
    }
  }
}

public struct EnvelopeViews: View {
  private let disableAnimations: Bool

  // Held in @State so that the stores (and their knob/toggle state and parameter observers) survive re-evaluation of
  // `body` and re-creation of this view by its parent.
  @State private var ampStore: StoreOf<EnvelopeFeature>
  @State private var modStore: StoreOf<EnvelopeFeature>

  public init(disableAnimations: Bool = false) {
    self.disableAnimations = disableAnimations
    let synth = MockSynth()
    _ampStore = State(initialValue: Store(
      initialState: EnvelopeFeature.State(
        delay: synth.ampDelay,
        attack: synth.ampAttack,
        hold: synth.ampHold,
        decay: synth.ampDecay,
        sustain: synth.ampSustain,
        release: synth.ampRelease
      )
    ) {
      EnvelopeFeature()
    })
    _modStore = State(initialValue: Store(
      initialState: EnvelopeFeature.State(
        delay: synth.modDelay,
        attack: synth.modAttack,
        hold: synth.modHold,
        decay: synth.modDecay,
        sustain: synth.modSustain,
        release: synth.modRelease
      )
    ) {
      EnvelopeFeature()
    })
  }

  private func theme(title: String) -> Theme {
    var theme = Theme(disableAnimations: disableAnimations)
    theme.knob.trackStrokeStyle = StrokeStyle(lineWidth: 5, lineCap: .round)
    theme.knob.valueStrokeStyle = StrokeStyle(lineWidth: 3, lineCap: .round)

    if title == "Mod" {
      theme.colors.controlForeground = theme.taggedColor(.controlForeground, default: .red)
      let defaultTextColor = Color.red.mix(with: Color.black, by: 0.15)
      theme.colors.text = theme.taggedColor(.text, default: defaultTextColor)
      theme.colors.editorCancelButton = theme.taggedColor(.editorCancelButton, default: defaultTextColor)
      theme.colors.editorOKButton = theme.taggedColor(.editorOKButton, default: defaultTextColor)
      theme.toggle.onIndicatorSystemName = "arrowtriangle.down.fill"
      theme.toggle.offIndicatorSystemName = "arrowtriangle.down"
    }

    return theme
  }

  public var body: some View {
    VStack {
      AmpEnvelopeView(store: ampStore)
        .auv3ControlsTheme(theme(title: "Amp"))
      ModEnvelopeView(store: modStore)
        .auv3ControlsTheme(theme(title: "Mod"))
    }
  }
}

#if DEBUG

struct EnvelopeViewPreview: PreviewProvider {
  static var previews: some View {
    NavigationStack {
      EnvelopeViews()
    }
  }
}

#endif // DEBUG
