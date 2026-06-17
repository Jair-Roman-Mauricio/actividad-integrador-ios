//
//  SharedComponents.swift
//  TecStore
//
import SwiftUI
import CoreData

func loadCustomProductImage(for symbol: String) -> UIImage? {
    guard symbol.hasPrefix("custom_") else { return nil }
    let docDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    
    let ext: String
    let cleanID: String
    if symbol.hasPrefix("custom_png_") {
        cleanID = symbol.replacingOccurrences(of: "custom_png_", with: "")
        ext = "png"
    } else if symbol.hasPrefix("custom_jpg_") {
        cleanID = symbol.replacingOccurrences(of: "custom_jpg_", with: "")
        ext = "jpg"
    } else {
        cleanID = symbol.replacingOccurrences(of: "custom_", with: "")
        ext = "jpg"
    }
    
    let fileURL = docDir.appendingPathComponent("\(cleanID).\(ext)")
    return UIImage(contentsOfFile: fileURL.path)
}

struct HeaderCard: View {
    let userName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TecStore Manager")
                        .font(.title.bold())
                    Text("Hola, \(userName)")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "cpu.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Theme.blue)
            }
            Button {
            } label: {
                Label("Nueva venta", systemImage: "cart.badge.plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.orange)
        }
        .padding(18)
        .cardBackground()
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.bold().monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .foregroundStyle(Theme.textPrimary)
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cardBackground()
    }
}

struct QuickAction: View {
    let title: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer()
        }
        .padding(14)
        .cardBackground()
    }
}

struct ProductRow: View {
    let product: Product

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.blue.opacity(0.1))
                
                Group {
                    if let symbol = product.imageSymbol, symbol.hasPrefix("custom_") {
                        if let uiImage = loadCustomProductImage(for: symbol) {
                            if symbol.hasPrefix("custom_png_") {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 44, height: 44)
                            } else {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 56, height: 56)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        } else {
                            fallbackIcon
                        }
                    } else {
                        fallbackIcon
                    }
                }
            }
            .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 5) {
                Text(product.name ?? "Producto")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(product.category ?? "Sin categoria")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 5) {
                Text(currency(product.price))
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(Theme.textPrimary)
                Text("Stock \(product.stock)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(product.stock <= 5 ? Color.orange : Color.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(product.stock <= 5 ? Color.orange.opacity(0.18) : Color.green.opacity(0.16))
                    .clipShape(Capsule())
            }
        }
    }
    
    private var fallbackIcon: some View {
        Image(systemName: product.imageSymbol ?? "shippingbox")
            .font(.title2)
            .foregroundStyle(Theme.blue)
    }
}

struct CustomerRow: View {
    let customer: Customer

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Theme.cyan.opacity(0.18))
                .frame(width: 46, height: 46)
                .overlay {
                    Text(String((customer.name ?? "C").prefix(1)))
                        .font(.headline)
                        .foregroundStyle(Theme.blue)
                }
            VStack(alignment: .leading, spacing: 4) {
                Text(customer.name ?? "Cliente")
                    .font(.headline)
                Text("DNI \(customer.dni ?? "-")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text(customer.email ?? "")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(customer.status ?? "Activo")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background((customer.status == "Activo" ? Color.green : Color.orange).opacity(0.16))
                .clipShape(Capsule())
        }
    }
}

struct SaleRow: View {
    let sale: Sale
    @Environment(\.managedObjectContext) private var viewContext
    @State private var imageSymbol: String? = nil
    @State private var productID: String? = nil
    
    var body: some View {
        HStack(spacing: 0) {
            // Lado izquierdo: Imagen del producto
            Group {
                if let symbol = imageSymbol, symbol.hasPrefix("custom_") {
                    if let uiImage = loadCustomImage(for: symbol, productID: productID ?? "") {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 98, height: 98)
                    } else {
                        fallbackIcon
                    }
                } else {
                    fallbackIcon
                }
            }
            .frame(width: 110, height: 110)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(sale.productName ?? "Producto")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                
                Text(sale.date?.formatted(date: .abbreviated, time: .shortened) ?? "")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(Theme.textSecondary.opacity(0.8))
            }
            .padding(.horizontal, 16)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 8) {
                Text(currency(sale.total))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.blue.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(Theme.blue.opacity(0.3), lineWidth: 1)
                    )
                
                Text("\(sale.quantity) \(sale.quantity == 1 ? "ud" : "uds")")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.accentPurple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.accentPurple.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(Theme.accentPurple.opacity(0.3), lineWidth: 1)
                    )
                
                if sale.isEnvio {
                    Text("Envío")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.accentOrange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(Theme.accentOrange.opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(Theme.accentOrange.opacity(0.3), lineWidth: 1)
                        )
                }
            }
            .padding(.trailing, 14)
        }
        .frame(height: 110)
        .background(Theme.glassBg)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Theme.glassBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.2), radius: 6, x: 0, y: 3)
        .onAppear {
            fetchProductDetails()
        }
    }
    
    private var fallbackIcon: some View {
        ZStack {
            Image(systemName: "bag.fill")
                .font(.system(size: 32))
                .foregroundStyle(Theme.textSecondary.opacity(0.4))
        }
        .frame(width: 110, height: 110)
    }
    
    private func fetchProductDetails() {
        let req = NSFetchRequest<NSManagedObject>(entityName: "Product")
        req.predicate = NSPredicate(format: "name == %@", sale.productName ?? "")
        req.fetchLimit = 1
        if let results = try? viewContext.fetch(req), let first = results.first {
            self.imageSymbol = first.value(forKey: "imageSymbol") as? String
            self.productID = (first.value(forKey: "id") as? UUID)?.uuidString
        }
    }
    
    private func loadCustomImage(for symbol: String, productID: String) -> UIImage? {
        guard symbol.hasPrefix("custom_") else { return nil }
        let docDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        let ext: String
        let cleanID: String
        if symbol.hasPrefix("custom_png_") {
            cleanID = symbol.replacingOccurrences(of: "custom_png_", with: "")
            ext = "png"
        } else if symbol.hasPrefix("custom_jpg_") {
            cleanID = symbol.replacingOccurrences(of: "custom_jpg_", with: "")
            ext = "jpg"
        } else {
            cleanID = symbol.replacingOccurrences(of: "custom_", with: "")
            ext = "jpg"
        }
        
        let fileURL = docDir.appendingPathComponent("\(cleanID).\(ext)")
        return UIImage(contentsOfFile: fileURL.path)
    }
}

struct SearchPanel: View {
    @Binding var query: String
    @Binding var category: String
    let categories: [String]
    @Binding var stockFilter: String

    var body: some View {
        VStack(spacing: 12) {
            LabelledSearchField(title: "Buscar por nombre", text: $query)
            Picker("Categoria", selection: $category) {
                ForEach(categories, id: \.self, content: Text.init)
            }
            Picker("Stock", selection: $stockFilter) {
                ForEach(["Todos", "Disponible", "Bajo"], id: \.self, content: Text.init)
            }
            .pickerStyle(.segmented)
        }
        .padding(16)
        .cardBackground()
    }
}

struct LabelledSearchField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
            TextField("", text: $text, prompt: Text(title).foregroundColor(Theme.textSecondary))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(12)
        .background(Theme.glassBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.glassBorder, lineWidth: 1)
        }
    }
}

struct FieldBox: View {
    let title: String
    @Binding var text: String
    let systemImage: String

    var body: some View {
        HStack {
            Image(systemName: systemImage)
                .foregroundStyle(Theme.textSecondary)
            TextField("", text: $text, prompt: Text(title).foregroundColor(Theme.textSecondary))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(14)
        .background(Theme.glassBg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.glassBorder, lineWidth: 1)
        }
    }
}

struct EmailFieldBox: View {
    let title: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "envelope")
                .foregroundStyle(Theme.textSecondary)

            TextField("", text: $text, prompt: Text(title).foregroundColor(Theme.textSecondary))
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.textPrimary)

            Button {
                insertAtSignIfNeeded()
            } label: {
                Text("@")
                    .font(.headline.monospaced())
                    .frame(width: 34, height: 34)
                    .foregroundStyle(.white)
            }
            .buttonStyle(.bordered)
            .tint(Theme.blue)
            .accessibilityLabel("Insertar arroba")
        }
        .padding(14)
        .background(Theme.glassBg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.glassBorder, lineWidth: 1)
        }
    }

    private func insertAtSignIfNeeded() {
        guard !text.contains("@") else { return }
        text.append("@")
    }
}

struct SecureFieldBox: View {
    let title: String
    @Binding var text: String

    var body: some View {
        HStack {
            Image(systemName: "lock")
                .foregroundStyle(Theme.textSecondary)
            SecureField("", text: $text, prompt: Text(title).foregroundColor(Theme.textSecondary))
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(14)
        .background(Theme.glassBg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.glassBorder, lineWidth: 1)
        }
    }
}

struct SectionTitle: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .padding(.top, 6)
    }
}

struct MetricInline: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.bold().monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SummaryLine: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .font(.body.monospacedDigit().weight(.semibold))
        }
    }
}
