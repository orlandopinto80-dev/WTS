import SwiftUI
import UIKit

struct KeepAwakeModifier: ViewModifier {
    let shouldKeepAwake: Bool

    func body(content: Content) -> some View {
        content
            .onAppear {
                UIApplication.shared.isIdleTimerDisabled = shouldKeepAwake
            }
            .onChange(of: shouldKeepAwake) { _, isActive in
                UIApplication.shared.isIdleTimerDisabled = isActive
            }
            .onDisappear {
                UIApplication.shared.isIdleTimerDisabled = false
            }
    }
}

extension View {
    func keepAwake(_ shouldKeepAwake: Bool) -> some View {
        modifier(KeepAwakeModifier(shouldKeepAwake: shouldKeepAwake))
    }
}
