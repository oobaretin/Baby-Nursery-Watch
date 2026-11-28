import SwiftUI
import UIKit

enum DesignColors {
    static let sage = Color(red: 148 / 255, green: 167 / 255, blue: 152 / 255)
    static let terracotta = Color(red: 216 / 255, green: 141 / 255, blue: 125 / 255)
    static let steelBlue = Color(red: 125 / 255, green: 154 / 255, blue: 184 / 255)
    static let strongAlert = Color(red: 0.85, green: 0.32, blue: 0.28)
    static let caution = terracotta

    static var cream: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
                : UIColor(red: 247 / 255, green: 247 / 255, blue: 242 / 255, alpha: 1)
        })
    }

    static var card: Color {
        Color(uiColor: .secondarySystemGroupedBackground)
    }

    static var playfulShadow: Color {
        sage.opacity(0.25)
    }
}