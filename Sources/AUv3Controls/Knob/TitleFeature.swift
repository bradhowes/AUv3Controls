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
    public let showValueCancelId: UUID
    public var value: Double
    public var knobLabelBehavior: Theme.Knob.LabelBehavior = .swapWithValue
    public var knobValueBehavior: Theme.Knob.ValueBehavior = .showWhenChanging
    public var showValueMilliseconds: Int = Theme.Knob.defaultShowValueDuration
    @ObservationStateIgnored
    public let formatter: KnobValueFormatter

    public init(displayName: String, formatter: KnobValueFormatter, value: Double) {
      @Dependency(\.uuid) var uuid
      self.showValueCancelId = uuid()
      self.displayName = displayName
      self.formatter = formatter
      self.value = value
    }
  }

  public enum Action {
    case dragActive(Bool)
    case themeChanged(Theme)
    case titleTapped
    case valueChanged(Double, Bool)
    case valueDisplayTimerFired
  }

  public var body: some Reducer<State, Action> {
    Reduce { state, action in
      switch action {
      case .dragActive(let value): state.setDragActive(value)
      case .themeChanged(let theme): themeChanged(&state, theme: theme)
      case .titleTapped: showTitleEffect(state: &state)
      case let .valueChanged(value, silent): state.showValue(value, silently: silent)
      case .valueDisplayTimerFired: showTitleEffect(state: &state)
      }
    }
  }
}

private extension TitleFeature {

  func themeChanged(_ state: inout State, theme: Theme) -> Effect<Action> {
    state.knobLabelBehavior = theme.knob.labelBehavior
    state.knobValueBehavior = theme.knob.valueBehavior
    state.showValueMilliseconds = theme.knob.showValueDuration
    state.formattedValue = state.knobValueBehavior == .alwaysShow ? state.formatter.forDisplay(state.value) : state.emptyValue
    return .cancel(id: state.showValueCancelId)
  }

  func showTitleEffect(state: inout State) -> Effect<Action> {
    if state.knobValueBehavior != .alwaysShow {
      state.formattedValue = state.emptyValue
    }
    return .cancel(id: state.showValueCancelId)
  }
}

/**
 Title logic shared between ``TitleFeature`` and its parent ``KnobFeature``. The parent calls these directly on its
 `title` state rather than sending `.title(...)` actions, which avoids an extra trip through the store. The returned
 effects belong to the title's domain, so the parent maps them with `.map { .title($0) }`.
 */
extension TitleFeature.State {

  /**
   Record whether a drag is in progress. While dragging, the value stays visible; when the drag ends, the timer that
   hides the value is started.

   - parameter active: `true` if a drag is in progress
   - returns: effect to run
   */
  mutating func setDragActive(_ active: Bool) -> Effect<TitleFeature.Action> {
    dragActive = active
    return active ? .none : startValueDisplayTimer()
  }

  /**
   Show a new value. Unless `silently` is set or a drag is in progress, the value is shown only temporarily.

   - parameter newValue: the value to show
   - parameter silently: if `true` do not start the timer that hides the value
   - returns: effect to run
   */
  mutating func showValue(_ newValue: Double, silently: Bool) -> Effect<TitleFeature.Action> {
    value = newValue
    formattedValue = formatter.forDisplay(newValue)
    return (dragActive || silently) ? .none : startValueDisplayTimer()
  }

  private func startValueDisplayTimer() -> Effect<TitleFeature.Action> {
    @Dependency(\.continuousClock) var clock
    guard knobValueBehavior == .showWhenChanging else {
      return .cancel(id: showValueCancelId)
    }

    return .run { [duration = showValueMilliseconds] send in
      try await clock.sleep(for: .milliseconds(duration))
      if !Task.isCancelled {
        await send(.valueDisplayTimerFired, animation: .linear)
      }
    }.cancellable(id: showValueCancelId, cancelInFlight: true)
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
    store.showingValue ? .footnote : theme.fonts.label
  }
  private var displayNameWeight: Font.Weight {
    store.showingValue ? .regular : theme.fonts.labelWeight
  }

  public init(store: StoreOf<TitleFeature>) {
    self.store = store
  }

  public var body: some View {
    Group {
      switch theme.knob.labelBehavior {
      case .showWithValue:
        ShownWithValue(store: store)
      case .swapWithValue:
        SwappedWithValue(store: store)
      case .showInKnob:
        OnlyShowValue(store: store)
      }
    }
    .foregroundColor(theme.colors.text)
    .animation(.smooth, value: store.showingValue)
    .animation(.smooth, value: store.formattedValue)
    .onTapGesture(count: 1) {
      withAnimation {
        _ = store.send(.titleTapped)
      }
    }
    .task(id: theme) {
      // Reconfigure whenever the environment theme changes so label/value behaviors stay in sync.
      await store.send(.themeChanged(theme)).finish()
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
        .font(theme.fonts.value)
        .fontWeight(theme.fonts.valueWeight)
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
    store.showingValue ? .footnote : theme.fonts.label
  }
  private var displayNameWeight: Font.Weight {
    store.showingValue ? .regular : theme.fonts.labelWeight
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
        .font(theme.fonts.value)
        .fontWeight(theme.fonts.valueWeight)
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
          .font(theme.fonts.value)
          .fontWeight(theme.fonts.valueWeight)
          .transition(.move(edge: store.showingValue ? .top : .bottom))
      } else {
        Text(store.displayName)
          .font(theme.fonts.label)
          .fontWeight(theme.fonts.labelWeight)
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
      Button(action: { self.store.send(.valueChanged(1.24, false), animation: .linear) }) { Text("Send") }
      TitleView(store: store)
        .task { store.send(.valueChanged(1.24, false), animation: .linear) }
    }
    // .knobValueEditor()
    .auv3ControlsTheme(theme)
  }
}

#endif // DEBUG
