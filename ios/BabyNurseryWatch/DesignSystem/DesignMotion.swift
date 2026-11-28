import SwiftUI

enum DesignMotion {
    static var playfulSpring: Animation {
        .spring(response: 0.45, dampingFraction: 0.55)
    }

    static var gentleSpring: Animation {
        .spring(response: 0.35, dampingFraction: 0.82)
    }

    static func stagger(_ index: Int, reduceMotion: Bool) -> Animation {
        if reduceMotion { return .linear(duration: 0.15) }
        return playfulSpring.delay(Double(index) * 0.05)
    }

    @ViewBuilder
    static func pulseIfNeeded(reduceMotion: Bool, action: @escaping () -> Void) -> some View {
        EmptyView()
            .onAppear(perform: action)
    }
}

struct SuccessPulseModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var trigger: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(trigger && !reduceMotion ? 1.04 : 1)
            .shadow(color: trigger ? DesignColors.playfulShadow : .clear, radius: trigger ? 12 : 0)
            .animation(DesignMotion.playfulSpring, value: trigger)
            .onChange(of: trigger) { _, isOn in
                if isOn {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        trigger = false
                    }
                }
            }
    }
}

extension View {
    func successPulse(_ trigger: Binding<Bool>) -> some View {
        modifier(SuccessPulseModifier(trigger: trigger))
    }
}