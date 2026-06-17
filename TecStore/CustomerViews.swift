//
//  CustomerViews.swift
//  TecStore
//
//  Contiene las vistas del módulo de clientes en SwiftUI.
//

import SwiftUI
import CoreData

// MÓDULO DETALLE DE CLIENTE (SwiftUI)
// Se abre desde UIKit utilizando UIHostingController.
struct DetalleClienteView: View {
    let customer: Customer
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
                
                Text(customer.name ?? "Cliente")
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
                        
                        // Imagen circular del cliente en el centro
                        Group {
                            if let symbol = customer.imageSymbol, symbol.hasPrefix("custom_") {
                                if let uiImage = loadCustomImage(for: symbol) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 180, height: 180)
                                        .clipShape(Circle())
                                } else {
                                    Image(systemName: "person.crop.circle.fill")
                                        .font(.system(size: 80, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .frame(width: 180, height: 180)
                                }
                            } else {
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.system(size: 80, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                    .frame(width: 180, height: 180)
                            }
                        }
                        .frame(width: 180, height: 180)
                        .background(
                            LinearGradient(
                                colors: [Theme.blue, Theme.cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(Theme.glassBorder, lineWidth: 3)
                        )
                        .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 8)
                    }
                    .frame(height: 220)
                    .padding(.top, 16)
                    
                    // Columnas de Datos Escalonadas (Staggered Grid)
                    VStack(alignment: .leading, spacing: 18) {
                        
                        // 1. Estado (Desliza desde la Izquierda)
                        HStack {
                            let status = customer.status ?? "Activo"
                            HStack(spacing: 8) {
                                Image(systemName: status == "Activo" ? "checkmark.circle.fill" : (status == "Pendiente" ? "clock.fill" : "xmark.circle.fill"))
                                Text(status.uppercased())
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(
                                status == "Activo" ? Theme.accentGreen :
                                (status == "Pendiente" ? Theme.accentOrange : Theme.accentRed)
                            )
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                status == "Activo" ? Theme.accentGreen.opacity(0.2) :
                                (status == "Pendiente" ? Theme.accentOrange.opacity(0.2) : Theme.accentRed.opacity(0.2))
                            )
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(
                                    status == "Activo" ? Theme.accentGreen :
                                    (status == "Pendiente" ? Theme.accentOrange : Theme.accentRed),
                                    lineWidth: 1.5
                                )
                            )
                            
                            Spacer()
                        }
                        .offset(x: isAnimated ? 0 : -200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.1), value: isAnimated)
                        
                        // 2. DNI (Desliza desde la Derecha)
                        HStack {
                            Spacer()
                            HStack(spacing: 8) {
                                Image(systemName: "creditcard.fill")
                                    .foregroundStyle(Theme.accentCyan)
                                Text("DNI:")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Text(customer.dni ?? "-")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Theme.accentCyan.opacity(0.12))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.accentCyan.opacity(0.25), lineWidth: 1))
                        }
                        .offset(x: isAnimated ? 0 : 200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.2), value: isAnimated)
                        
                        // 3. Teléfono (Desliza desde la Izquierda)
                        HStack {
                            HStack(spacing: 8) {
                                Image(systemName: "phone.fill")
                                    .foregroundStyle(Theme.accentOrange)
                                Text("Teléfono:")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Text(customer.phone ?? customer.telefono ?? "-")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Theme.accentOrange.opacity(0.12))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.accentOrange.opacity(0.25), lineWidth: 1))
                            
                            Spacer()
                        }
                        .offset(x: isAnimated ? 0 : -200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.3), value: isAnimated)
                        
                        // 4. Correo (Desliza desde la Derecha)
                        HStack {
                            Spacer()
                            HStack(spacing: 8) {
                                Image(systemName: "envelope.fill")
                                    .foregroundStyle(Theme.accentPurple)
                                Text("Correo:")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                Text(customer.email ?? customer.correo ?? "-")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Theme.accentPurple.opacity(0.12))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.accentPurple.opacity(0.25), lineWidth: 1))
                        }
                        .offset(x: isAnimated ? 0 : 200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.4), value: isAnimated)
                        
                        // 5. Dirección (Desliza desde la Izquierda)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Dirección")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.accentCyan)
                            Text(customer.address?.isEmpty == false ? customer.address! : (customer.direccion?.isEmpty == false ? customer.direccion! : "Sin dirección registrada."))
                                .font(.body)
                                .lineSpacing(4)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Theme.glassBg)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.glassBorder, lineWidth: 1))
                        .offset(x: isAnimated ? 0 : -200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.5), value: isAnimated)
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
        
        let customerID: String
        let ext: String
        
        if symbol.hasPrefix("custom_png_") {
            customerID = symbol.replacingOccurrences(of: "custom_png_", with: "")
            ext = "png"
        } else if symbol.hasPrefix("custom_jpg_") {
            customerID = symbol.replacingOccurrences(of: "custom_jpg_", with: "")
            ext = "jpg"
        } else {
            customerID = symbol.replacingOccurrences(of: "custom_", with: "")
            ext = "jpg"
        }
        
        let fileURL = docDir.appendingPathComponent("\(customerID).\(ext)")
        return UIImage(contentsOfFile: fileURL.path)
    }
}
