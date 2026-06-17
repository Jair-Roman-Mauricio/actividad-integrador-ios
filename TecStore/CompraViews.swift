import SwiftUI
import CoreData

struct DetalleCompraView: View {
    let compra: Compra
    @Environment(\.presentationMode) var presentationMode
    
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
                
                Text("Detalle de Compra")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                
                Spacer()
                
                Spacer()
                    .frame(width: 44)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    ZStack {
                        Capsule()
                            .fill(Theme.accentPurple.opacity(0.45))
                            .frame(width: 160, height: 60)
                            .offset(x: -120, y: -20)
                        
                        Capsule()
                            .fill(Theme.accentCyan.opacity(0.45))
                            .frame(width: 160, height: 60)
                            .offset(x: 120, y: 20)
                        
                        if let logoData = compra.logoProveedor, let uiImage = UIImage(data: logoData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 130, height: 130)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Theme.glassBorder, lineWidth: 1))
                                .shadow(color: Theme.accentPurple.opacity(0.3), radius: 15, x: 0, y: 10)
                        } else {
                            Image(systemName: "shippingbox.fill")
                                .font(.system(size: 64))
                                .foregroundStyle(Theme.textPrimary)
                                .frame(width: 130, height: 130)
                                .background(Theme.glassBg)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Theme.glassBorder, lineWidth: 1))
                                .shadow(color: Theme.accentPurple.opacity(0.3), radius: 15, x: 0, y: 10)
                        }
                    }
                    .padding(.top, 20)
                    
                    // Título y Proveedor
                    VStack(spacing: 8) {
                        Text(compra.producto ?? "Producto")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.center)
                        
                        Text("Proveedor: \(compra.proveedor ?? "No especificado")")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.accentCyan)
                    }
                    .padding(.horizontal, 24)
                    
                    // Tarjeta Principal (Costo Total)
                    VStack(spacing: 6) {
                        Text("COSTO TOTAL")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                            .tracking(1.5)
                        
                        Text(currency(compra.total))
                            .font(.system(size: 36, weight: .black))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(Theme.glassBg)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    )
                    .padding(.horizontal, 24)
                    
                    // Bloque de Detalles Tecnicos
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Información del Abastecimiento")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.bottom, 4)
                        
                        DetailRow(icon: "tag.fill", title: "Precio Unitario", value: currency(compra.precioUnitario), color: Theme.accentCyan)
                        DetailRow(icon: "number", title: "Cantidad Comprada", value: "\(compra.cantidad) unidades", color: Theme.accentOrange)
                        DetailRow(icon: "doc.plaintext.fill", title: "Número de Factura", value: compra.numeroFactura ?? "Sin Factura", color: Theme.accentPurple)
                        
                        if let fecha = compra.fechaCompra {
                            DetailRow(icon: "calendar", title: "Fecha de Compra", value: fecha.formatted(date: .long, time: .omitted), color: Theme.accentGreen)
                        }
                    }
                    .padding(20)
                    .background(Theme.glassBg)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    )
                    .padding(.horizontal, 24)
                    
                    // Bloque de Notas
                    if let notas = compra.notas, !notas.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Notas / Comentarios")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                            
                            Text(notas)
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.textSecondary)
                                .lineSpacing(4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                        .background(Theme.glassBg)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Theme.glassBorder, lineWidth: 1)
                        )
                        .padding(.horizontal, 24)
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .premiumBackground()
    }
}

struct DetailRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.1))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.textSecondary)
                
                Text(value)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            Spacer()
        }
    }
}
