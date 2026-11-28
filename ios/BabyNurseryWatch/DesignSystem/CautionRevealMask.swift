import SwiftUI

/// Animated soft reveal for “Possible match” callouts (mask-based, not a hard fade).
struct CautionRevealMask: ViewModifier {
    @State private var reveal: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .mask {
                if reduceMotion {
                    Rectangle()
                } else {
                    RoundedRectangle(cornerRadius: DesignTokens.radiusM)
                        .scale(x: 1, y: max(0.15, reveal), anchor: .top)
                }
            }
            .onAppear {
                if reduceMotion {
                    reveal = 1
                } else {
                    withAnimation(DesignMotion.gentleSpring.delay(0.08)) {
                        reveal = 1
                    }
                }
            }
    }
}

extension View {
    func cautionRevealMask() -> some View {
        modifier(CautionRevealMask())
    }
}