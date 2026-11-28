import SwiftUI

enum DesignTypography {
    static func hero() -> Font { .system(.title, design: .rounded).weight(.bold) }
    static func title() -> Font { .system(.title3, design: .rounded).weight(.semibold) }
    static func body() -> Font { .system(.body, design: .rounded) }
    static func caption() -> Font { .system(.caption, design: .rounded) }
    static func brandHeadline() -> Font { .system(.headline, design: .rounded).weight(.semibold) }
}