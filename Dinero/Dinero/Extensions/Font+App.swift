import SwiftUI

enum AppFontWeight {
    case light, regular, medium, semibold, bold
}

extension Font {
    static func app(_ size: CGFloat, weight: AppFontWeight = .regular) -> Font {
        let name: String
        switch weight {
        case .light:    name = "SpotifyMix-Light"
        case .regular:  name = "SpotifyMix-Regular"
        case .medium:   name = "SpotifyMix-Medium"
        case .semibold: name = "SpotifyMix-Bold"
        case .bold:     name = "SpotifyMix-Extrabold"
        }
        return Font.custom(name, size: size)
    }

    static let appLight    = Font.custom("SpotifyMix-Light",    size: 13)
    static let appRegular  = Font.custom("SpotifyMix-Regular",  size: 13)
    static let appMedium   = Font.custom("SpotifyMix-Medium",   size: 13)
    static let appSemibold = Font.custom("SpotifyMix-Bold",     size: 13)
    static let appBold     = Font.custom("SpotifyMix-Extrabold",size: 13)
}
