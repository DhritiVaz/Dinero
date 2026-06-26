import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }

    // Backgrounds — prefixed with "din" to avoid iOS 26 SwiftUI naming conflicts
    static let dinBackground = Color("AppBackground")
    static let dinSurface    = Color("AppSurface")
    static let dinBorder     = Color("AppBorder")
    static let dinBorderSub  = Color("AppBorderSub")

    // Brand — appGreen/appRed/appAmber come from Xcode's generated asset
    // symbols for the AppGreen/AppRed/AppAmber colorsets (light + dark)
    static let appGreenLight = Color("GreenLight")
    static let appGreenText  = Color("GreenText")
    static let appRedLight   = Color("RedLight")
    static let appAmberLight = Color("AmberLight")

    // Text — prefixed with "din" to avoid iOS 26 SwiftUI naming conflicts
    static let dinTextPrimary   = Color("TextPrimary")
    static let dinTextSecondary = Color("TextSecondary")
    static let dinTextMuted     = Color("TextMuted")
}

struct CategoryStyle {
    let background: Color
    let text: Color
}

func categoryIcon(_ category: String) -> String {
    switch category.lowercased() {
    case "food":          return "fork.knife"
    case "transport":     return "car.fill"
    case "shopping":      return "bag.fill"
    case "health":        return "heart.fill"
    case "entertainment": return "popcorn.fill"
    case "salary":        return "banknote.fill"
    case "freelance":     return "laptopcomputer"
    case "other":         return "square.grid.2x2.fill"
    default:              return "tag.fill"
    }
}

func categoryStyle(_ category: String) -> CategoryStyle {
    switch category.lowercased() {
    case "food":          return CategoryStyle(background: Color("FoodBg"),    text: Color("FoodText"))
    case "transport":     return CategoryStyle(background: Color("TransBg"),   text: Color("TransText"))
    case "shopping":      return CategoryStyle(background: Color("ShopBg"),    text: Color("ShopText"))
    case "health":        return CategoryStyle(background: Color("HealthBg"),  text: Color("HealthText"))
    case "salary":        return CategoryStyle(background: Color("SalaryBg"),  text: Color("SalaryText"))
    case "freelance":     return CategoryStyle(background: Color("FreelBg"),   text: Color("FreelText"))
    case "entertainment": return CategoryStyle(background: Color("EntBg"),     text: Color("EntText"))
    default:              return CategoryStyle(background: Color("OtherBg"),   text: Color("OtherText"))
    }
}
