import SwiftUI

enum AppMetrics {
    static let screenHorizontal: CGFloat = 20
    static let sectionSpacing: CGFloat = 24
    static let cardCornerRadius: CGFloat = 12
    static let rowSpacing: CGFloat = 8
}

enum AppFont {
    static func screenTitle() -> Font { .system(.largeTitle, design: .rounded).weight(.bold) }
    static func brandHeadline() -> Font { .headline.weight(.semibold) }
    static func productSubheadline() -> Font { .subheadline }
    static func metaCaption() -> Font { .caption }
}