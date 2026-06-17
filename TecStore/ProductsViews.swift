//
//  ProductsViews.swift
//  TecStore
//
//  Contiene las vistas del módulo de productos en SwiftUI.
//

import SwiftUI
import CoreData

// MÓDULO DETALLE DE PRODUCTO (SwiftUI)
// Se abre desde UIKit utilizando UIHostingController.
struct DetalleProductoView: View {
    let product: Product
    @Environment(\.presentationMode) var presentationMode
    @State private var isAnimated = false

    var body: some View {
        VStack(spacing: 0) {
            // Cabecera Personalizada
            HStack {
                Button(action: {
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: 44, height: 44)
                        .background(Theme.glassBg)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Theme.glassBorder, lineWidth: 1))
                }
                
                Spacer()
                
                Text(product.name ?? "Detalle")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                
                Spacer()
                
                // Elemento vacío para centrar perfectamente el título
                Spacer()
                    .frame(width: 44)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    // Contenedor de Imagen con decoraciones abstractas traslúcidas de fondo
                    ZStack {
                        // Decoración izquierda (cápsula azul horizontal hacia el borde izquierdo)
                        Capsule()
                            .fill(Theme.blue.opacity(0.45))
                            .frame(width: 160, height: 60)
                            .offset(x: -150, y: -25)
                        
                        // Decoración derecha (cápsula roja horizontal hacia el borde derecho)
                        Capsule()
                            .fill(Theme.accentRed.opacity(0.45))
                            .frame(width: 160, height: 60)
                            .offset(x: 150, y: 35)
                        
                        // Imagen principal del producto
                        Group {
                            if let symbol = product.imageSymbol, symbol.hasPrefix("custom_") {
                                if let uiImage = loadCustomImage(for: symbol) {
                                    if symbol.hasPrefix("custom_png_") {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                    } else {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                    }
                                } else {
                                    Image(systemName: "shippingbox")
                                        .font(.system(size: 72, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                }
                            } else {
                                Image(systemName: product.imageSymbol ?? "shippingbox")
                                    .font(.system(size: 72, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                        .frame(width: 250, height: 180)
                        .background(
                            Group {
                                if let symbol = product.imageSymbol, symbol.hasPrefix("custom_png_") {
                                    Color.clear
                                } else {
                                    LinearGradient(
                                        colors: [Theme.blue, Theme.cyan],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                }
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        // Reborde dinámico: Solo si es JPG (custom image), sino no
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(
                                    (product.imageSymbol?.hasPrefix("custom_jpg_") == true || (product.imageSymbol?.hasPrefix("custom_") == true && !product.imageSymbol!.hasPrefix("custom_png_"))) ? Color.white.opacity(0.25) : Color.clear,
                                    lineWidth: 3
                                )
                        )
                        .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 8)
                    }
                    .frame(height: 220)
                    .padding(.top, 16)
                    
                    // Columnas de Datos Escalonadas (Staggered Grid)
                    VStack(alignment: .leading, spacing: 18) {
                        
                        // 1. Estado (Desliza desde la Izquierda)
                        HStack {
                            HStack(spacing: 8) {
                                Image(systemName: product.estado == "Activo" ? "checkmark.circle.fill" : "xmark.circle.fill")
                                Text(product.estado == "Activo" ? "ACTIVO" : "INACTIVO")
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(product.estado == "Activo" ? Theme.accentGreen.opacity(0.2) : Theme.accentRed.opacity(0.2))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(product.estado == "Activo" ? Theme.accentGreen : Theme.accentRed, lineWidth: 1.5))
                            
                            Spacer()
                        }
                        .offset(x: isAnimated ? 0 : -200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.1), value: isAnimated)
                        

                        
                        // 3. Precio (Desliza desde la Izquierda)
                        HStack {
                            HStack(spacing: 8) {
                                Image(systemName: "tag.fill")
                                    .foregroundStyle(Theme.accentRed)
                                Text("Precio:")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Text(currency(product.price))
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Theme.accentRed.opacity(0.12))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.accentRed.opacity(0.25), lineWidth: 1))
                            
                            Spacer()
                        }
                        .offset(x: isAnimated ? 0 : -200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.3), value: isAnimated)
                        
                        // 4. Stock (Desliza desde la Derecha)
                        HStack {
                            Spacer()
                            HStack(spacing: 8) {
                                Image(systemName: "shippingbox.fill")
                                    .foregroundStyle(Theme.accentOrange)
                                Text("Stock:")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Text("\(product.stock) unidades")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Theme.accentOrange.opacity(0.12))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.accentOrange.opacity(0.25), lineWidth: 1))
                        }
                        .offset(x: isAnimated ? 0 : 200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.4), value: isAnimated)
                        
                        // 5. Categoria (Desliza desde la Izquierda)
                        HStack {
                            HStack(spacing: 8) {
                                Image(systemName: "folder.fill")
                                    .foregroundStyle(Theme.accentPurple)
                                Text("Categoría:")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Text(product.category ?? "Sin categoría")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Theme.accentPurple.opacity(0.12))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.accentPurple.opacity(0.25), lineWidth: 1))
                            
                            Spacer()
                        }
                        .offset(x: isAnimated ? 0 : -200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.5), value: isAnimated)
                        
                        // 6. Descripción (Desliza desde la Derecha)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Descripción")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.accentCyan)
                            Text(product.details?.isEmpty == false ? product.details! : "Sin descripción disponible.")
                                .font(.body)
                                .lineSpacing(4)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Theme.glassBg)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.glassBorder, lineWidth: 1))
                        .offset(x: isAnimated ? 0 : 200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.6), value: isAnimated)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 100) // Evitar empalme con la barra global
                }
            }
        }
        .premiumBackground()
        .onAppear {
            withAnimation {
                isAnimated = true
            }
        }
    }

    private func loadCustomImage(for symbol: String) -> UIImage? {
        guard symbol.hasPrefix("custom_") else { return nil }
        let docDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let productID: String
        let ext: String
        
        if symbol.hasPrefix("custom_png_") {
            productID = symbol.replacingOccurrences(of: "custom_png_", with: "")
            ext = "png"
        } else if symbol.hasPrefix("custom_jpg_") {
            productID = symbol.replacingOccurrences(of: "custom_jpg_", with: "")
            ext = "jpg"
        } else {
            productID = symbol.replacingOccurrences(of: "custom_", with: "")
            ext = "jpg" // fallback/legacy
        }
        
        let fileURL = docDir.appendingPathComponent("\(productID).\(ext)")
        return UIImage(contentsOfFile: fileURL.path)
    }
}
