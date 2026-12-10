// Copyright © 2025 Brad Howes. All rights reserved.

import SwiftUI

extension EnvironmentValues {
  @Entry public var scrollViewProxy: ScrollViewProxy?
  @Entry public var auv3ControlsTheme: Theme = Theme()
  @Entry public var auv3ControlsGroupName: String = ""
}

extension View {
  public func scrollViewProxy(_ value: ScrollViewProxy?) -> some View { environment(\.scrollViewProxy, value) }
  public func auv3ControlsTheme(_ value: Theme) -> some View { environment(\.auv3ControlsTheme, value) }
  public func auv3ControlsGroupName(_ value: String) -> some View { environment(\.auv3ControlsGroupName, value) }
}
