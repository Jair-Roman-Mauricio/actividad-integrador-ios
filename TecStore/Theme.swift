//
//  Theme.swift
//  TecStore
//
//  Sistema de diseño premium y tokens de color de TecStore.
//

import SwiftUI

enum Theme {
    // Colores del tema oscuro premium
    static let darkStart = Color(red: 0.10, green: 0.05, blue: 0.14) // Violeta obscuro
    static let darkEnd = Color(red: 0.05, green: 0.06, blue: 0.08)   // Negro obsidiana
    
    // Colores del tema claro premium
    static let lightStart = Color(red: 0.95, green: 0.96, blue: 0.98) // Gris claro-azul
    static let lightEnd = Color(red: 0.98, green: 0.98, blue: 1.0)    // Blanco suave
    
    // Acentos
    static let accentRed = Color(red: 0.86, green: 0.15, blue: 0.27)    // Coral / Rojo neón
    static let accentCyan = Color(red: 0.04, green: 0.68, blue: 0.86)   // Cyan
    static let accentOrange = Color(red: 0.96, green: 0.46, blue: 0.12) // Naranja
    static let accentPurple = Color(red: 0.64, green: 0.33, blue: 0.96) // Púrpura
    static let accentGreen = Color(red: 0.15, green: 0.68, blue: 0.37)  // Verde esmeralda
    
    // Compatibilidad y nombres directos para vistas
    static let blue = Color(red: 0.18, green: 0.50, blue: 0.98)        // Azul premium
    static let orange = accentOrange
    static let cyan = accentCyan
    
    // Colores dinámicos adaptables
    static var ink: Color { Color(uiColor: .premiumInk) }
    static var soft: Color { Color(uiColor: .premiumSoft) }
    static var glassBg: Color { Color(uiColor: .premiumGlassBg) }
    static var glassBorder: Color { Color(uiColor: .premiumGlassBorder) }
    static var textPrimary: Color { Color(uiColor: .premiumTextPrimary) }
    static var textSecondary: Color { Color(uiColor: .premiumTextSecondary) }
    
    static var backgroundStart: Color { Color(uiColor: .premiumDynamicStart) }
    static var backgroundEnd: Color { Color(uiColor: .premiumDynamicEnd) }
}

struct PremiumBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                LinearGradient(
                    colors: [Theme.backgroundStart, Theme.backgroundEnd],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}

struct PremiumCardModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme
    
    func body(content: Content) -> some View {
        content
            .background(Theme.glassBg)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.glassBorder, lineWidth: 1)
            )
            .shadow(color: colorScheme == .dark ? Color.black.opacity(0.4) : Color.black.opacity(0.06), radius: 10, x: 0, y: 5)
    }
}

extension View {
    // Aplica fondo degradado premium
    func premiumBackground() -> some View {
        self.modifier(PremiumBackgroundModifier())
    }
    
    // Aplica efecto de tarjeta glassmorphic premium
    func cardBackground() -> some View {
        self
            .padding()
            .modifier(PremiumCardModifier())
    }
}

// Helpers globales en UIKit para acceder a los colores de UIKIt correspondientes
extension UIColor {
    static let premiumDarkStart = UIColor(red: 0.10, green: 0.05, blue: 0.14, alpha: 1.0)
    static let premiumDarkEnd = UIColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 1.0)
    
    static let premiumLightStart = UIColor(red: 0.95, green: 0.96, blue: 0.98, alpha: 1.0)
    static let premiumLightEnd = UIColor(red: 0.98, green: 0.98, blue: 1.0, alpha: 1.0)
    
    static let premiumAccentRed = UIColor(red: 0.86, green: 0.15, blue: 0.27, alpha: 1.0)
    static let premiumAccentCyan = UIColor(red: 0.04, green: 0.68, blue: 0.86, alpha: 1.0)
    static let premiumAccentOrange = UIColor(red: 0.96, green: 0.46, blue: 0.12, alpha: 1.0)
    static let premiumAccentPurple = UIColor(red: 0.64, green: 0.33, blue: 0.96, alpha: 1.0)
    static let premiumAccentGreen = UIColor(red: 0.15, green: 0.68, blue: 0.37, alpha: 1.0)
    
    // Colores dinámicos adaptables en UIKit
    static let premiumDynamicStart = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? .premiumDarkStart : .premiumLightStart
    }
    
    static let premiumDynamicEnd = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? .premiumDarkEnd : .premiumLightEnd
    }
    
    static let premiumGlassBg = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.05) : UIColor.white.withAlphaComponent(0.85)
    }
    
    static let premiumGlassBorder = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.12) : UIColor.black.withAlphaComponent(0.06)
    }
    
    static let premiumTextPrimary = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? .white : UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1.0)
    }
    
    static let premiumTextSecondary = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.6) : UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 0.6)
    }
    
    static let premiumInk = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? .white : UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1.0)
    }
    
    static let premiumSoft = UIColor { traits in
        return traits.userInterfaceStyle == .dark ? UIColor(red: 0.07, green: 0.06, blue: 0.09, alpha: 1.0) : UIColor(red: 0.96, green: 0.96, blue: 0.98, alpha: 1.0)
    }
}

func currency(_ value: Double) -> String {
    value.formatted(.currency(code: "PEN"))
}

func isValidEmail(_ value: String) -> Bool {
    let parts = value.split(separator: "@")
    guard parts.count == 2, let domain = parts.last else { return false }
    return domain.contains(".") && value.count >= 5
}

extension UITextField {
    func disableAutocorrectAndAssistant() {
        self.autocorrectionType = .no
        self.spellCheckingType = .no
        self.smartQuotesType = .no
        self.smartDashesType = .no
        self.smartInsertDeleteType = .no
        self.inputAssistantItem.leadingBarButtonGroups = []
        self.inputAssistantItem.trailingBarButtonGroups = []
    }
}

class PurchaseFlowManager {
    static let shared = PurchaseFlowManager()
    
    var isCreatingProductForPurchase = false
    var shouldReopenPurchaseForm = false
    var wasProductSubflowTriggered = false
    
    var preservedProveedor: String?
    var preservedCantidad: String?
    var preservedPrecioUnitario: String?
    var preservedFactura: String?
    var preservedNotas: String?
    var preservedLogoImage: UIImage?
    
    var newlyCreatedProductName: String?
    
    func clear() {
        isCreatingProductForPurchase = false
        shouldReopenPurchaseForm = false
        wasProductSubflowTriggered = false
        preservedProveedor = nil
        preservedCantidad = nil
        preservedPrecioUnitario = nil
        preservedFactura = nil
        preservedNotas = nil
        preservedLogoImage = nil
        newlyCreatedProductName = nil
    }
}


