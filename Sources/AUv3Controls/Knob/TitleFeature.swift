// Copyright © 2025 Brad Howes. All rights reserved.

import AVFoundation
import ComposableArchitecture
import Foundation
import SwiftUI

/**
 A text label that usually shows a fixed name/title value, but will show another value for short duration before
 reverting back to the name/title value.
 */
@Reducer
public struct TitleFeature {

  @ObservableState
  public struct State: Equatable {
    public let displayName: String
    @ObservationStateIgnored
    public var dragActive: Bool = false
    public var formattedValue: String = ""
    public var emptyValue: String { self.knobLabelBehavior == .showInKnob ? " " : "" }
    public var showingValue: Bool { formattedValue != emptyValue }
    public let showValueCancelId = "ShowValueCancelId[\(UUID().uuidString)]"
    public var value: Double
    public var knobLabelBehavior: Theme.KnobLabelBehavior = .swapWithValue
    public var knobValueBehavior: Theme.KnobValueBehavior = .showWhenChanging
    public var showValueMilliseconds: Int = Theme.controlShowValueDuration
    @ObservationStateIgnored
    public let formatter: KnobValueFormatter

    public init(displayName: String, formatter: KnobValueFormatter, value: Double) {
      self.displayName = displayName
      self.formatter = formatter
      self.value = value
    }
  }

  public enum Action: Equatable, Sendable {
    case configure(Theme)
    case dragActive(Bool)
    case titleTapped(Theme)
    case valueChanged(Double)
    case valueDisplayTimerFired
  }

  @Dependency(\.mainQueue) var mainQueue

  public var body: some Reducer<State, Action> {
    Reduce { state, action in
      switch action {
      case .configure(let theme): configure(&state, theme: theme)
      case .dragActive(let value): dragActive(&state, value: value)
      case .titleTapped: showTitleEffect(state: &state)
      case .valueChanged(let value): showValueEffect(state: &state, value: value)
      case .valueDisplayTimerFired: showTitleEffect(state: &state)
      }
    }
  }
}

private extension TitleFeature {

  func configure(_ state: inout State, theme: Theme) -> Effect<Action> {
    state.knobLabelBehavior = theme.knobLabelBehavior
    state.knobValueBehavior = theme.knobValueBehavior
    state.showValueMilliseconds = theme.controlShowValueDuration

    // .swapWithValue and .alwaysShow does not make sense
    if theme.knobLabelBehavior == .swapWithValue {
      state.knobValueBehavior = .showWhenChanging
    }

    state.formattedValue = state.knobValueBehavior == .alwaysShow ? state.formatter.forDisplay(state.value) : state.emptyValue
    print("configure: knobLabelBehavior: \(state.knobLabelBehavior) knobValueBehavior: \(state.knobValueBehavior) formattedValue: \(state.formattedValue)")
    return .cancel(id: state.showValueCancelId)
  }

  func dragActive(_ state: inout State, value: Bool) -> Effect<Action> {
    state.dragActive = value
    return value ? .none : startTitleTimerEffect(&state)
  }

  func showTitleEffect(state: inout State) -> Effect<Action> {
    if state.knobValueBehavior != .alwaysShow {
      state.formattedValue = state.emptyValue
    }
    return .cancel(id: state.showValueCancelId)
  }

  func showValueEffect(state: inout State, value: Double) -> Effect<Action> {
    state.formattedValue = state.formatter.forDisplay(value)
    state.value = value
    return state.dragActive ? .none : startTitleTimerEffect(&state)
  }

  func startTitleTimerEffect(_ state: inout State) -> Effect<Action> {
    @Dependency(\.continuousClock) var clock
    guard state.knobValueBehavior == .showWhenChanging else {
      return .cancel(id: state.showValueCancelId)
    }

    return .run { [duration = state.showValueMilliseconds] send in
      try await clock.sleep(for: .milliseconds(duration))
      if !Task.isCancelled {
        await send(.valueDisplayTimerFired, animation: .linear)
      }
    }.cancellable(id: state.showValueCancelId, cancelInFlight: true)
  }
}

/**
 Two Text views, one that shows the title and the other that shows the current value. Normally, the
 title is shown, but when the view state receives the `.valueChanged` action, the value view will appear for N
 seconds before it disappears and the title reappears.
 */
public struct TitleView: View {
  private let store: StoreOf<TitleFeature>
  @Environment(\.isEnabled) private var enabled
  @Environment(\.auv3ControlsTheme) private var theme

  private var displayNameFont: Font {
    store.showingValue ? .footnote : theme.labelFont
  }
  private var displayNameWeight: Font.Weight {
    store.showingValue ? .regular : theme.labelWeight
  }

  public init(store: StoreOf<TitleFeature>) {
    self.store = store
  }

  public var body: some View {
    Group {
      switch theme.knobLabelBehavior {
      case .showWithValue:
        ShownWithValue(store: store)
      case .swapWithValue:
        SwappedWithValue(store: store)
      case .showInKnob:
        OnlyShowValue(store: store)
      }
    }
    .foregroundColor(theme.textColor)
    .animation(.smooth, value: store.showingValue)
    .animation(.smooth, value: store.formattedValue)
    .onTapGesture(count: 1) {
      withAnimation {
        _ = store.send(.titleTapped(theme))
      }
    }
    .task(id: theme) {
      // Reconfigure whenever the environment theme changes so label/value behaviors stay in sync.
      await store.send(.configure(theme)).finish()
    }
  }
}

struct OnlyShowValue: View {
  private let store: StoreOf<TitleFeature>
  @State private var minWidth: Double = .zero
  @State private var height: Double = .zero
  @Environment(\.auv3ControlsTheme) private var theme

  init(store: StoreOf<TitleFeature>) {
    self.store = store
  }

  var body: some View {
    Group {
      Text(store.formattedValue)
        .font(theme.valueFont)
        .fontWeight(theme.valueWeight)
    }
    .onGeometryChange(for: CGSize.self) {
      $0.size
    } action: {
      self.minWidth = max(self.minWidth, $0.width)
      self.height = $0.height
    }
    .frame(minWidth: minWidth)
    .contentShape(Rectangle())
    .clipped(antialiased: true)
  }
}

struct ShownWithValue: View {
  private let store: StoreOf<TitleFeature>
  @State private var minWidth: Double = .zero
  @State private var height: Double = .zero
  @Environment(\.auv3ControlsTheme) private var theme

  init(store: StoreOf<TitleFeature>) {
    self.store = store
    self.minWidth = minWidth
    self.height = height
  }

  private var displayNameFont: Font {
    store.showingValue ? .footnote : theme.labelFont
  }
  private var displayNameWeight: Font.Weight {
    store.showingValue ? .regular : theme.labelWeight
  }

  var body: some View {
    ZStack {
      Text(store.displayName)
        .offset(y: store.showingValue ? -height : 0.0)
        .font(displayNameFont)
        .fontWeight(displayNameWeight)
      Text(store.formattedValue)
        .offset(y: !store.showingValue ? -height : 0.0)
        .transition(.move(edge: store.showingValue ? .top : .bottom))
        .font(theme.valueFont)
        .fontWeight(theme.valueWeight)
    }
    .onGeometryChange(for: CGSize.self) {
      $0.size
    } action: {
      self.minWidth = max(self.minWidth, $0.width)
      self.height = $0.height
    }
    .frame(minWidth: minWidth)
    // .contentShape(Rectangle())
  }
}

struct SwappedWithValue: View {
  private let store: StoreOf<TitleFeature>
  @State private var minWidth: Double = .zero
  @Environment(\.auv3ControlsTheme) private var theme

  init(store: StoreOf<TitleFeature>) {
    self.store = store
  }

  var body: some View {
    ZStack {
      if store.showingValue {
        Text(store.formattedValue)
          .font(theme.valueFont)
          .fontWeight(theme.valueWeight)
          .transition(.move(edge: store.showingValue ? .top : .bottom))
      } else {
        Text(store.displayName)
          .font(theme.labelFont)
          .fontWeight(theme.labelWeight)
          .transition(.move(edge: store.showingValue ? .top : .bottom))
      }
    }
    .onGeometryChange(for: CGFloat.self) {
      $0.size.width
    } action: {
      self.minWidth = max(self.minWidth, $0)
    }
    .frame(minWidth: minWidth)
    .contentShape(Rectangle())
    .clipped(antialiased: true)
  }
}

#if DEBUG

struct TitleViewPreview: PreviewProvider {
  static let param = AUParameterTree.createParameter(withIdentifier: "RELEASE", name: "Release", address: 1,
                                                     min: 0.0, max: 100.0, unit: .generic, unitName: nil,
                                                     valueStrings: nil, dependentParameters: nil)
  static let theme = Theme()

  @State static var store = Store(initialState: TitleFeature.State(
    displayName: param.displayName,
    formatter: KnobValueFormatter.duration(2...2),
    value: Double(param.value)
  )) {
    TitleFeature()
  }

  static var previews: some View {
    VStack(spacing: 24) {
      Button(action: { self.store.send(.valueChanged(1.24), animation: .linear) }) { Text("Send") }
      TitleView(store: store)
        .task { store.send(.valueChanged(1.24), animation: .linear) }
    }
    .knobValueEditor()
    .auv3ControlsTheme(theme)
  }
}

#endif // DEBUG
