import AVFoundation
import ComposableArchitecture
import DependenciesTestSupport
import SnapshotTesting
import SwiftUI
import Testing

@testable import AUv3Controls

@MainActor
private final class Context {
  let param: AUParameter
  var theme: Theme
  let store: TestStore<TrackFeature.State, TrackFeature.Action>

  init(touchSensitivity: Double = Theme().knob.touchSensitivity) {
    let param = AUParameterTree.createParameter(
      withIdentifier: "RELEASE",
      name: "Release",
      address: 1,
      min: 0.0,
      max: 100.0,
      unit: .generic,
      unitName: nil,
      valueStrings: nil,
      dependentParameters: nil
    )
    self.param = param
    self.theme = Theme(knob: .init(touchSensitivity: touchSensitivity))
    store = TestStore(
      initialState: TrackFeature.State(
        normValueTransform: .init(parameter: param),
        norm: 0.0,
        displayName: param.displayName
      )
    ) {
      TrackFeature()
    }
  }
}

@Suite(.dependencies)
struct TrackFeatureTests {

  @MainActor
  @Test func initialization() {
    let ctx = Context()
    #expect(ctx.store.state.norm == 0.0)
  }
  
  @MainActor
  @Test func dragChangedAffectedBySensitivity() async {
//    var ctx = Context(touchSensitivity: 1.0)
//    await ctx.store.send(.dragChanged(norm: 0.4,
//                                      position: .init(x: ctx.config.controlRadius,
//                                                      y: -ctx.config.controlDiameter * 0.4))) { store in
//      store.norm = 0.4
//      store.lastDrag = CGPoint(x: 50, y: -40)
//    }
//
//    ctx = Context(touchSensitivity: 1.0)
//    await ctx.store.send(.dragChanged(norm: 0.8,
//                                  position: .init(x: ctx.config.controlRadius,
//                                                  y: -ctx.config.controlDiameter * 0.8))) { store in
//      store.norm = 0.8
//      store.lastDrag = CGPoint(x: 50, y: -80)
//    }
  }
  
  @MainActor
  @Test func dragChangedAffectedByHorizontalOffset() async {
//    let ctx = Context(touchSensitivity: 1.0)
//
//    _ = await ctx.store.withExhaustivity(.off) {
//      await ctx.store.send(.dragChanged(norm: 0.63,
//                                        position: .init(x: ctx.config.controlRadius - 10,
//                                                        y: -ctx.config.controlDiameter * 0.7))) { store in
//        store.norm = 0.630000000000000
//      }
//
//      await ctx.store.send(.dragChanged(norm: 0.63,
//                                        position: .init(x: ctx.config.controlRadius + 10,
//                                                        y: -ctx.config.controlDiameter * 0.7))) { store in
//        store.norm = 0.630000000000000
//      }
//    }
  }
  
  @MainActor
  @Test func dragEnded() async {
//    let ctx = Context()
//    let pos: CGPoint = .init(x: ctx.config.controlRadius, y: -ctx.config.controlDiameter * 0.4)
//    await ctx.store.send(.dragEnded(start: .init(x: 0.0, y: 0.0), position: pos)) {
//      $0.norm = 0.2
//    }
  }
  
  @MainActor
  @Test func indicatorAtMininum() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      @State var store: StoreOf<TrackFeature>
      
      var body: some SwiftUI.View {
        TrackView(store: store)
      }
    }
    
    let view = MyView(
      store: Store(
        initialState: .init(
          normValueTransform: .init(parameter: ctx.param),
          norm: 0.0,
          displayName: ctx.param.displayName
        )
      ) {
      TrackFeature()
    })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }
  
  @MainActor
  @Test func indicatorAtMiddle() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      @State var store: StoreOf<TrackFeature>
      
      var body: some SwiftUI.View {
        TrackView(store: store)
      }
    }
    
    let view = MyView(
      store: Store(
        initialState: .init(
          normValueTransform: .init(parameter: ctx.param),
          norm: 0.5,
          displayName: ctx.param.displayName
        )
      ) {
      TrackFeature()
    })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }
  
  @MainActor
  @Test func indicatorAtMaximum() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      @State var store: StoreOf<TrackFeature>
      
      var body: some SwiftUI.View {
        TrackView(store: store)
      }
    }
    
    let view = MyView(
      store: Store(
        initialState: .init(
          normValueTransform: .init(parameter: ctx.param),
          norm: 1.0,
          displayName: ctx.param.displayName
        )
      ) {
      TrackFeature()
    })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }
  
  @MainActor
  @Test func smallRotatedArcIndicatorAtMiddle() async throws {
    let ctx = Context()
    ctx.theme = Theme(knob: .init(startAngle: Angle(degrees: 0.0), endAngle: Angle(degrees: 80.0)));

    struct MyView: SwiftUI.View {
      @State var context: Context
      @State var store: StoreOf<TrackFeature>

      var body: some SwiftUI.View {
        TrackView(store: store)
          .auv3ControlsTheme(context.theme)
      }
    }

    let view = MyView(
      context: ctx,
      store: Store(
        initialState: .init(
          normValueTransform: .init(parameter: ctx.param),
          norm: 0.5,
          displayName: ctx.param.displayName
        )
      ) {
        TrackFeature()
      })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }

  @MainActor
  @Test func largeRotatedArcIndicatorAtMiddle() async throws {
    let ctx = Context()
    ctx.theme = Theme(knob: .init(startAngle: Angle(degrees: 0.0), endAngle: Angle(degrees: 280.0)));

    struct MyView: SwiftUI.View {
      @State var context: Context
      @State var store: StoreOf<TrackFeature>

      var body: some SwiftUI.View {
        TrackView(store: store)
          .auv3ControlsTheme(context.theme)
      }
    }

    let view = MyView(
      context: ctx,
      store: Store(
        initialState: .init(
          normValueTransform: .init(parameter: ctx.param),
          norm: 0.5,
          displayName: ctx.param.displayName
        )
      ) {
        TrackFeature()
      })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }

  @MainActor
  @Test func indicatorStrokeWidth() async throws {
    let ctx = Context()

    struct MyView: SwiftUI.View {
      let theme = Theme(knob: .init(valueStrokeStyle: .init(lineWidth: 4.0, lineCap: .round)))
      @State var store: StoreOf<TrackFeature>
      
      var body: some SwiftUI.View {
        TrackView(store: store)
          .auv3ControlsTheme(theme)
      }
    }

    let view = MyView(
      store: Store(
        initialState: .init(
          normValueTransform: .init(parameter: ctx.param),
          norm: 0.5,
          displayName: ctx.param.displayName
        )
      ) {
      TrackFeature()
    })

    withSnapshotTesting(record: .failed) {
      assertSnapshot(matching: view)
    }
  }

  @MainActor
  @Test func preview() async throws {
    withSnapshotTesting(record: .failed) {
      assertSnapshot(
        matching: TrackViewPreview.previews,
        size: .init(width: 220, height: 420)
      )
    }
  }
}
