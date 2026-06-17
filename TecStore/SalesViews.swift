//
//  SalesViews.swift
//  TecStore
//
//  Contiene las vistas del módulo de ventas en SwiftUI.
//

import Combine
import CoreData
import CoreLocation
import MapKit
import SwiftUI

// MÓDULO LISTA DE VENTAS (SwiftUI)
struct ListaVentasView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(fetchRequest: CoreDataRequests.salesNewestFirst) private var sales: FetchedResults<Sale>
    @FetchRequest(fetchRequest: CoreDataRequests.productsByName) private var products: FetchedResults<Product>
    @FetchRequest(fetchRequest: CoreDataRequests.customersByName) private var customers: FetchedResults<Customer>
    
    let onSelectSale: (Sale) -> Void // Callback to push detailed view in UIKit
    
    @State private var query = ""
    @State private var filterDate = Date()

    private var filteredSales: [Sale] {
        sales.filter { sale in
            let matchesText = query.isEmpty || (sale.customerName ?? "").localizedCaseInsensitiveContains(query)
            let matchesDate = Calendar.current.isDate(sale.date ?? .distantPast, inSameDayAs: filterDate)
            return matchesText && matchesDate
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            // Buscador (Search Bar)
            LabelledSearchField(title: "Buscar por cliente", text: $query)
                .padding(.horizontal, 24)
            
            // Filtro por fecha (Date Filter)
            HStack {
                Image(systemName: "calendar")
                    .foregroundStyle(Theme.accentCyan)
                
                Text("Fecha de emisión")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                
                Spacer()
                
                DatePicker("", selection: $filterDate, displayedComponents: .date)
                    .labelsHidden()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Theme.glassBg)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.glassBorder, lineWidth: 1)
            }
            .padding(.horizontal, 24)
            
            // Area de Listado (ScrollView)
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 12) {
                    ForEach(filteredSales) { sale in
                        SaleRow(sale: sale)
                            .onTapGesture {
                                onSelectSale(sale)
                            }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 100) // Espaciador para evitar solapamiento con tab bar
            }
        }
        .padding(.top, 16)
        .premiumBackground()
    }
}

// MÓDULO REGISTRO DE VENTA (SwiftUI)
struct RegistroVentaView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    let products: [Product]
    let customers: [Customer]

    @FetchRequest(fetchRequest: CoreDataRequests.locationsNewestFirst) private var savedLocations: FetchedResults<Ubicacion>
    @State private var isEnvio = false
    @State private var origenNombre = "Almacén TecStore"
    @State private var origenLatitud = "-12.046374"
    @State private var origenLongitud = "-77.042793"
    @State private var destinoNombre = ""
    @State private var destinoLatitud = ""
    @State private var destinoLongitud = ""
    
    @State private var origenStatus = ""
    @State private var destinoStatus = ""
    @State private var isGeocodingOrigen = false
    @State private var isGeocodingDestino = false
    @State private var showOrigenPicker = false
    @State private var showDestinoPicker = false

    @State private var productID: NSManagedObjectID?
    @State private var customerID: NSManagedObjectID?
    @State private var quantity = 1
    @State private var validationMessage = ""
    @State private var showValidation = false
    @State private var showSuccessAlert = false
    @State private var showCustomerPicker = false
    @State private var showProductPicker = false

    private var product: Product? {
        products.first { $0.objectID == productID } ?? products.first
    }

    private var customer: Customer? {
        customers.first { $0.objectID == customerID } ?? customers.first
    }

    private var subtotal: Double {
        Double(quantity) * (product?.price ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Cabecera Personalizada
            HStack {
                Button(action: {
                    dismiss()
                }) {
                    Text("Cancelar")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Theme.glassBg)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Theme.glassBorder, lineWidth: 1))
                }
                
                Spacer()
                
                Text("Registrar")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                
                Spacer()
                
                Button(action: save) {
                    Text("Guardar")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background(Theme.accentCyan)
                        .clipShape(Capsule())
                        .shadow(color: Theme.accentCyan.opacity(0.4), radius: 6, x: 0, y: 3)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    // Vista Previa (Canvas)
                    SalePreviewCard(
                        customerName: customer?.name ?? "",
                        productName: product?.name ?? "",
                        quantity: quantity,
                        subtotal: subtotal,
                        igv: subtotal * 0.18,
                        total: subtotal * 1.18
                    )
                    
                    // Sección: Registrar Venta
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Selector de Cliente
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Cliente")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textSecondary)
                            
                            Button(action: { showCustomerPicker = true }) {
                                HStack {
                                    Image(systemName: "person.fill")
                                        .foregroundStyle(Theme.accentCyan)
                                        .frame(width: 24)
                                    
                                    Text(customerID != nil ? (customer?.name ?? "Cliente") : "Cliente")
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 15, weight: .medium))
                                        .lineLimit(1)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Theme.glassBg)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Theme.glassBorder, lineWidth: 1)
                                }
                            }
                        }
                        
                        // Selector de Producto
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Producto")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textSecondary)
                            
                            Button(action: { showProductPicker = true }) {
                                HStack {
                                    Image(systemName: "shippingbox.fill")
                                        .foregroundStyle(Theme.accentOrange)
                                        .frame(width: 24)
                                    
                                    Text(productID != nil ? (product?.name ?? "Producto") : "Producto")
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 15, weight: .medium))
                                        .lineLimit(1)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Theme.glassBg)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Theme.glassBorder, lineWidth: 1)
                                }
                            }
                        }
                        
                        // Selector de Cantidad (Stepper Custom)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Cantidad")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textSecondary)
                            
                            HStack {
                                Image(systemName: "number")
                                    .foregroundStyle(Theme.accentPurple)
                                    .frame(width: 24)
                                
                                Text("\(quantity) \(quantity == 1 ? "unidad" : "unidades")")
                                    .foregroundStyle(Theme.textPrimary)
                                    .font(.system(size: 15, weight: .medium))
                                
                                Spacer()
                                
                                HStack(spacing: 0) {
                                    Button(action: {
                                        if quantity > 1 { quantity -= 1 }
                                    }) {
                                        Image(systemName: "minus")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(Theme.textPrimary)
                                            .frame(width: 38, height: 38)
                                            .background(Theme.glassBg)
                                    }
                                    
                                    Divider()
                                        .background(Theme.glassBorder)
                                        .frame(height: 38)
                                    
                                    Button(action: {
                                        if quantity < 50 { quantity += 1 }
                                    }) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(Theme.textPrimary)
                                            .frame(width: 38, height: 38)
                                            .background(Theme.glassBg)
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Theme.glassBorder, lineWidth: 1)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Theme.glassBg)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Theme.glassBorder, lineWidth: 1)
                            }
                        }
                    }
                    .padding(20)
                    .background(Theme.glassBg)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    }
                    
                    // Sección: Programar Delivery/Envío
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle(isOn: $isEnvio.animation()) {
                            HStack(spacing: 8) {
                                Image(systemName: "truck.box.fill")
                                    .foregroundStyle(Theme.accentCyan)
                                Text("Programar Delivery / Envío")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                        }
                        .tint(Theme.accentCyan)
                        
                        if isEnvio {
                            Divider()
                                .background(Theme.glassBorder)
                            
                            // Selección rápida desde ubicaciones
                            if !savedLocations.isEmpty {
                                HStack {
                                    Text("Cargar Destino Guardado:")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    Menu {
                                        ForEach(savedLocations) { loc in
                                            Button(loc.direccionReferencia ?? "Ubicación") {
                                                destinoNombre = loc.direccionReferencia ?? ""
                                                destinoLatitud = String(format: "%.6f", loc.latitud)
                                                destinoLongitud = String(format: "%.6f", loc.longitud)
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "location.fill")
                                            Text("Seleccionar")
                                        }
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Theme.accentCyan)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Nombre / Dirección de Origen")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    if !origenStatus.isEmpty {
                                        Text(origenStatus)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(origenStatus.contains("✓") ? Theme.accentGreen : Theme.accentRed)
                                    }
                                }
                                HStack {
                                    TextField("Ej. Almacén Central", text: $origenNombre)
                                        .textFieldStyle(.plain)
                                        .padding(10)
                                        .background(Theme.glassBg)
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.glassBorder, lineWidth: 1))
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 13))
                                    
                                    Button(action: {
                                        geocodeAddress(origenNombre, isOrigen: true)
                                    }) {
                                        if isGeocodingOrigen {
                                            ProgressView()
                                                .tint(Theme.textPrimary)
                                                .frame(width: 38, height: 38)
                                        } else {
                                            Image(systemName: "magnifyingglass.circle.fill")
                                                .font(.system(size: 26))
                                                .foregroundStyle(Theme.accentCyan)
                                                .frame(width: 38, height: 38)
                                        }
                                    }
                                    
                                    Button(action: {
                                        showOrigenPicker = true
                                    }) {
                                        Image(systemName: "map.circle.fill")
                                            .font(.system(size: 26))
                                            .foregroundStyle(Theme.accentOrange)
                                            .frame(width: 38, height: 38)
                                    }
                                }
                            }
                            
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Latitud Origen")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    TextField("Latitud", text: $origenLatitud)
                                        .textFieldStyle(.plain)
                                        .padding(10)
                                        .background(Theme.glassBg)
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.glassBorder, lineWidth: 1))
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 13))
                                        .keyboardType(.numbersAndPunctuation)
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Longitud Origen")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    TextField("Longitud", text: $origenLongitud)
                                        .textFieldStyle(.plain)
                                        .padding(10)
                                        .background(Theme.glassBg)
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.glassBorder, lineWidth: 1))
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 13))
                                        .keyboardType(.numbersAndPunctuation)
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Nombre / Dirección de Destino")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    Spacer()
                                    if !destinoStatus.isEmpty {
                                        Text(destinoStatus)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(destinoStatus.contains("✓") ? Theme.accentGreen : Theme.accentRed)
                                    }
                                }
                                HStack {
                                    TextField("Ej. Casa del Cliente", text: $destinoNombre)
                                        .textFieldStyle(.plain)
                                        .padding(10)
                                        .background(Theme.glassBg)
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.glassBorder, lineWidth: 1))
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 13))
                                    
                                    Button(action: {
                                        geocodeAddress(destinoNombre, isOrigen: false)
                                    }) {
                                        if isGeocodingDestino {
                                            ProgressView()
                                                .tint(Theme.textPrimary)
                                                .frame(width: 38, height: 38)
                                        } else {
                                            Image(systemName: "magnifyingglass.circle.fill")
                                                .font(.system(size: 26))
                                                .foregroundStyle(Theme.accentCyan)
                                                .frame(width: 38, height: 38)
                                        }
                                    }
                                    
                                    Button(action: {
                                        showDestinoPicker = true
                                    }) {
                                        Image(systemName: "map.circle.fill")
                                            .font(.system(size: 26))
                                            .foregroundStyle(Theme.accentOrange)
                                            .frame(width: 38, height: 38)
                                    }
                                }
                            }
                            
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Latitud Destino")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    TextField("Latitud", text: $destinoLatitud)
                                        .textFieldStyle(.plain)
                                        .padding(10)
                                        .background(Theme.glassBg)
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.glassBorder, lineWidth: 1))
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 13))
                                        .keyboardType(.numbersAndPunctuation)
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Longitud Destino")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                    TextField("Longitud", text: $destinoLongitud)
                                        .textFieldStyle(.plain)
                                        .padding(10)
                                        .background(Theme.glassBg)
                                        .cornerRadius(8)
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.glassBorder, lineWidth: 1))
                                        .foregroundStyle(Theme.textPrimary)
                                        .font(.system(size: 13))
                                        .keyboardType(.numbersAndPunctuation)
                                }
                            }
                        }
                    }
                    .padding(20)
                    .background(Theme.glassBg)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    }
                    
                    // Cálculo de Venta (Tarjeta Financiera)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Cálculo de Venta")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.accentCyan)
                            .padding(.bottom, 4)
                        
                        HStack {
                            Text("Subtotal:")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.textSecondary)
                            Spacer()
                            Text(currency(subtotal))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        
                        HStack {
                            Text("IGV (18%):")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.textSecondary)
                            Spacer()
                            Text(currency(subtotal * 0.18))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        
                        Divider()
                            .background(Theme.glassBorder)
                            .padding(.vertical, 6)
                        
                        HStack {
                            Text("Total:")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text(currency(subtotal * 1.18))
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(Theme.blue)
                        }
                    }
                    .padding(20)
                    .background(Theme.glassBg)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 10)
                .padding(.bottom, 40)
            }
        }
        .premiumBackground()
        .onAppear {
            if productID == nil {
                productID = products.first?.objectID
            }
            if customerID == nil {
                customerID = customers.first?.objectID
            }
        }
        .alert("Validación", isPresented: $showValidation) {
            Button("Entendido", role: .cancel) { }
        } message: {
            Text(validationMessage)
        }
        .alert("Éxito", isPresented: $showSuccessAlert) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("Venta guardada correctamente.")
        }
        .sheet(isPresented: $showCustomerPicker) {
            CustomerSelectionSheet(customers: customers, selectedCustomerID: $customerID)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showProductPicker) {
            ProductSelectionSheet(products: products, selectedProductID: $productID)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showOrigenPicker) {
            MapPickerSheet(title: "Seleccionar Origen", addressName: $origenNombre, latitude: $origenLatitud, longitude: $origenLongitud)
        }
        .sheet(isPresented: $showDestinoPicker) {
            MapPickerSheet(title: "Seleccionar Destino", addressName: $destinoNombre, latitude: $destinoLatitud, longitude: $destinoLongitud)
        }
    }

    private func save() {
        guard let product = product,
              let customer = customers.first(where: { $0.objectID == customerID }) else {
            show("Selecciona cliente y producto.")
            return
        }
        guard quantity > 0 else {
            show("La cantidad de venta debe ser mayor a 0.")
            return
        }
        guard Int32(quantity) <= product.stock else {
            show("No hay stock suficiente para esta venta.")
            return
        }
        
        if isEnvio {
            let trimmedOrigen = origenNombre.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedDestino = destinoNombre.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard !trimmedOrigen.isEmpty, !trimmedDestino.isEmpty else {
                show("Ingresa nombre/dirección de origen y destino.")
                return
            }
            
            // Intentar convertir coordenadas actuales
            let latO = Double(origenLatitud)
            let lonO = Double(origenLongitud)
            let latD = Double(destinoLatitud)
            let lonD = Double(destinoLongitud)
            
            // Si ya son números válidos, guardamos directamente
            if let lo = latO, let lno = lonO, let ld = latD, let lnd = lonD {
                performSave(product: product, customer: customer, latO: lo, lonO: lno, latD: ld, lonD: lnd)
                return
            }
            
            // Si no, resolver las coordenadas que falten mediante geocodificación automática
            var resolvedLatO = latO
            var resolvedLonO = lonO
            var resolvedLatD = latD
            var resolvedLonD = lonD
            
            let group = DispatchGroup()
            
            if resolvedLatO == nil || resolvedLonO == nil {
                group.enter()
                origenStatus = "Buscando..."
                isGeocodingOrigen = true
                let lowerO = trimmedOrigen.lowercased()
                let searchO = (lowerO.contains("lima") || lowerO.contains("perú") || lowerO.contains("peru")) ? trimmedOrigen : "\(trimmedOrigen), Lima, Peru"
                CLGeocoder().geocodeAddressString(searchO) { placemarks, error in
                    DispatchQueue.main.async {
                        if let coord = placemarks?.first?.location?.coordinate {
                            resolvedLatO = coord.latitude
                            resolvedLonO = coord.longitude
                            origenLatitud = String(format: "%.6f", coord.latitude)
                            origenLongitud = String(format: "%.6f", coord.longitude)
                            origenStatus = "✓ Encontrada"
                        } else {
                            origenStatus = "✗ No encontrado"
                        }
                        isGeocodingOrigen = false
                        group.leave()
                    }
                }
            }
            
            if resolvedLatD == nil || resolvedLonD == nil {
                group.enter()
                destinoStatus = "Buscando..."
                isGeocodingDestino = true
                let lowerD = trimmedDestino.lowercased()
                let searchD = (lowerD.contains("lima") || lowerD.contains("perú") || lowerD.contains("peru")) ? trimmedDestino : "\(trimmedDestino), Lima, Peru"
                CLGeocoder().geocodeAddressString(searchD) { placemarks, error in
                    DispatchQueue.main.async {
                        if let coord = placemarks?.first?.location?.coordinate {
                            resolvedLatD = coord.latitude
                            resolvedLonD = coord.longitude
                            destinoLatitud = String(format: "%.6f", coord.latitude)
                            destinoLongitud = String(format: "%.6f", coord.longitude)
                            destinoStatus = "✓ Encontrada"
                        } else {
                            destinoStatus = "✗ No encontrado"
                        }
                        isGeocodingDestino = false
                        group.leave()
                    }
                }
            }
            
            group.notify(queue: .main) {
                if let lo = resolvedLatO, let lno = resolvedLonO,
                   let ld = resolvedLatD, let lnd = resolvedLonD {
                    performSave(product: product, customer: customer, latO: lo, lonO: lno, latD: ld, lonD: lnd)
                } else {
                    show("No se pudieron resolver las direcciones exactas. Por favor ingresa coordenadas válidas o verifica las direcciones.")
                    if resolvedLatO == nil || resolvedLonO == nil {
                        showOrigenPicker = true
                    } else if resolvedLatD == nil || resolvedLonD == nil {
                        showDestinoPicker = true
                    }
                }
            }
        } else {
            performSave(product: product, customer: customer, latO: 0.0, lonO: 0.0, latD: 0.0, lonD: 0.0)
        }
    }
    
    private func performSave(product: Product, customer: Customer, latO: Double, lonO: Double, latD: Double, lonD: Double) {
        let sale = Sale(context: viewContext)
        sale.id = UUID()
        sale.idVenta = sale.id
        sale.customerName = customer.name
        sale.productName = product.name
        sale.quantity = Int32(quantity)
        sale.cantidad = sale.quantity
        sale.precio = product.price
        sale.subtotal = subtotal
        sale.igv = subtotal * 0.18
        sale.total = subtotal * 1.18
        sale.date = Date()
        sale.fechaVenta = sale.date
        
        sale.isEnvio = isEnvio
        if isEnvio {
            sale.origenNombre = origenNombre
            sale.origenLatitud = latO
            sale.origenLongitud = lonO
            sale.destinoNombre = destinoNombre
            sale.destinoLatitud = latD
            sale.destinoLongitud = lonD
            sale.estadoEnvio = "Pendiente"
            sale.progresoEnvio = 0.0
        }
        
        // Disminuir stock
        product.stock = max(0, product.stock - Int32(quantity))
        
        try? viewContext.save()
        AuditLogger.shared.log(action: "Registro de Venta", details: "Venta creada para \(customer.name ?? "") - \(product.name ?? "") (x\(quantity)) por un total de \(currency(subtotal * 1.18))", username: SessionManager.shared.currentUsername, context: viewContext)
        showSuccessAlert = true
    }

    private func geocodeAddress(_ address: String, isOrigen: Bool) {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            if isOrigen { origenStatus = "✗ Vacío" } else { destinoStatus = "✗ Vacío" }
            return
        }
        if isOrigen {
            origenStatus = "Buscando..."
            isGeocodingOrigen = true
        } else {
            destinoStatus = "Buscando..."
            isGeocodingDestino = true
        }
        let lower = trimmed.lowercased()
        let searchAddress = (lower.contains("lima") || lower.contains("perú") || lower.contains("peru")) ? trimmed : "\(trimmed), Lima, Peru"
        CLGeocoder().geocodeAddressString(searchAddress) { placemarks, error in
            DispatchQueue.main.async {
                if isOrigen { isGeocodingOrigen = false } else { isGeocodingDestino = false }
                if error != nil || placemarks?.first?.location == nil {
                    if isOrigen {
                        origenStatus = "✗ No encontrado (Abrir Mapa)"
                        showOrigenPicker = true
                    } else {
                        destinoStatus = "✗ No encontrado (Abrir Mapa)"
                        showDestinoPicker = true
                    }
                    return
                }
                if let coord = placemarks?.first?.location?.coordinate {
                    if isOrigen {
                        origenLatitud = String(format: "%.6f", coord.latitude)
                        origenLongitud = String(format: "%.6f", coord.longitude)
                        origenStatus = "✓ Encontrada"
                    } else {
                        destinoLatitud = String(format: "%.6f", coord.latitude)
                        destinoLongitud = String(format: "%.6f", coord.longitude)
                        destinoStatus = "✓ Encontrada"
                    }
                } else {
                    if isOrigen { origenStatus = "✗ No encontrado" } else { destinoStatus = "✗ No encontrado" }
                }
            }
        }
    }

    private func show(_ message: String) {
        validationMessage = message
        showValidation = true
    }
}

// MÓDULO DETALLE DE VENTA (SwiftUI)
struct DetalleVentaView: View {
    let sale: Sale
    @Environment(\.presentationMode) var presentationMode
    @State private var isAnimated = false
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var customer: Customer?
    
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
                
                Text("Detalle de Venta")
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
                        
                        // Imagen circular del producto vendido en el centro
                        Group {
                            if let customer = customer, let symbol = customer.imageSymbol, symbol.hasPrefix("custom_") {
                                if let uiImage = loadCustomImage(for: symbol, productID: customer.id?.uuidString ?? "") {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 180, height: 180)
                                        .clipShape(Circle())
                                } else {
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 80, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .frame(width: 180, height: 180)
                                }
                            } else {
                                Image(systemName: "person.fill")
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
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                Text("COMPLETADA")
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(Theme.accentGreen)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Theme.accentGreen.opacity(0.2))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.accentGreen, lineWidth: 1.5))
                            
                            Spacer()
                        }
                        .offset(x: isAnimated ? 0 : -200)
                        .opacity(isAnimated ? 1 : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.1), value: isAnimated)
                        
                        // 2. Cliente (Desliza desde la Derecha)
                        HStack {
                            Spacer()
                            HStack(spacing: 8) {
                                Image(systemName: "person.fill")
                                    .foregroundStyle(Theme.accentCyan)
                                  Text("Cliente:")
                                      .font(.subheadline)
                                      .foregroundStyle(Theme.textSecondary)
                                  Text(sale.customerName ?? "-")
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
                          
                          // 3. Producto (Desliza desde la Izquierda)
                          HStack {
                              HStack(spacing: 8) {
                                  Image(systemName: "shippingbox.fill")
                                      .foregroundStyle(Theme.accentOrange)
                                  Text("Producto:")
                                      .font(.subheadline)
                                      .foregroundStyle(Theme.textSecondary)
                                  Text(sale.productName ?? "-")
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
                          
                          // 4. Cantidad (Desliza desde la Derecha)
                          HStack {
                              Spacer()
                              HStack(spacing: 8) {
                                  Image(systemName: "cart.fill")
                                      .foregroundStyle(Theme.accentPurple)
                                  Text("Cantidad:")
                                      .font(.subheadline)
                                      .foregroundStyle(Theme.textSecondary)
                                  Text("\(sale.quantity) \(sale.quantity == 1 ? "unidad" : "unidades")")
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
                          
                          // 5. Fecha (Desliza desde la Izquierda)
                          HStack {
                              HStack(spacing: 8) {
                                  Image(systemName: "calendar")
                                      .foregroundStyle(Theme.accentCyan)
                                  Text("Fecha:")
                                      .font(.subheadline)
                                      .foregroundStyle(Theme.textSecondary)
                                  Text(sale.date?.formatted(date: .long, time: .shortened) ?? "-")
                                      .font(.subheadline.weight(.bold))
                                      .foregroundStyle(Theme.textPrimary)
                              }
                              .padding(.horizontal, 18)
                              .padding(.vertical, 12)
                              .background(Theme.accentCyan.opacity(0.12))
                              .clipShape(Capsule())
                              .overlay(Capsule().stroke(Theme.accentCyan.opacity(0.25), lineWidth: 1))
                              
                              Spacer()
                          }
                          .offset(x: isAnimated ? 0 : -200)
                          .opacity(isAnimated ? 1 : 0)
                          .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(0.5), value: isAnimated)
                          
                          // 6. Resumen Financiero (Desliza desde la Derecha)
                          VStack(alignment: .leading, spacing: 12) {
                              Text("Resumen Financiero")
                                  .font(.caption.weight(.bold))
                                  .foregroundStyle(Theme.accentCyan)
                              
                              HStack {
                                  Text("Subtotal:")
                                      .font(.subheadline)
                                      .foregroundStyle(Theme.textSecondary)
                                  Spacer()
                                  Text(currency(sale.subtotal))
                                      .font(.subheadline.weight(.semibold))
                                      .foregroundStyle(Theme.textPrimary)
                              }
                              
                              HStack {
                                  Text("IGV (18%):")
                                      .font(.subheadline)
                                      .foregroundStyle(Theme.textSecondary)
                                  Spacer()
                                  Text(currency(sale.igv))
                                      .font(.subheadline.weight(.semibold))
                                      .foregroundStyle(Theme.textPrimary)
                              }
                              
                              Divider()
                                  .background(Theme.glassBorder)
                                  .padding(.vertical, 4)
                              
                              HStack {
                                  Text("Total:")
                                      .font(.headline)
                                      .foregroundStyle(Theme.textPrimary)
                                  Spacer()
                                  Text(currency(sale.total))
                                      .font(.title3.weight(.bold))
                                      .foregroundStyle(Theme.blue)
                              }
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
              fetchCustomer()
              withAnimation {
                  isAnimated = true
              }
          }
      }
      
      private func fetchCustomer() {
          let req = NSFetchRequest<Customer>(entityName: "Customer")
          req.predicate = NSPredicate(format: "name == %@", sale.customerName ?? "")
          req.fetchLimit = 1
          if let results = try? viewContext.fetch(req), let first = results.first {
              self.customer = first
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

struct SalePreviewCard: View {
    let customerName: String
    let productName: String
    let quantity: Int
    let subtotal: Double
    let igv: Double
    let total: Double
    
    var body: some View {
        HStack(spacing: 0) {
            // Columna Central: Detalles
            VStack(alignment: .leading, spacing: 6) {
                Text(customerName.isEmpty ? "Nombre del cliente" : customerName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                
                Text(productName.isEmpty ? "nombre del producto" : productName)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                
                Text("\(quantity) \(quantity == 1 ? "unidad" : "unidades")")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(Theme.textSecondary.opacity(0.8))
            }
            .padding(.leading, 20)
            
            Spacer()
            
            // Lado Derecho: Stack de Píldoras
            VStack(alignment: .trailing, spacing: 6) {
                // Píldora 1: Subtotal
                Text(currency(subtotal))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .frame(minWidth: 80, alignment: .trailing)
                    .background(Theme.glassBg)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(Theme.glassBorder, lineWidth: 1)
                    )
                
                // Píldora 2: IGV
                Text(currency(igv))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .frame(minWidth: 80, alignment: .trailing)
                    .background(Theme.glassBg)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(Theme.glassBorder, lineWidth: 1)
                    )
                
                // Píldora 3: TOTAL
                Text(currency(total))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .frame(minWidth: 80, alignment: .trailing)
                    .background(Theme.blue.opacity(0.12))
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(Theme.blue.opacity(0.3), lineWidth: 1)
                    )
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
    }
}

struct CustomerSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let customers: [Customer]
    @Binding var selectedCustomerID: NSManagedObjectID?
    @State private var searchQuery = ""
    
    var filteredCustomers: [Customer] {
        if searchQuery.isEmpty {
            return customers
        } else {
            return customers.filter { ($0.name ?? "").localizedCaseInsensitiveContains(searchQuery) }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Seleccionar Cliente")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)
            
            // Search Bar
            LabelledSearchField(title: "Buscar cliente...", text: $searchQuery)
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            
            // List of customers
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(filteredCustomers) { customer in
                        Button(action: {
                            selectedCustomerID = customer.objectID
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(Theme.accentCyan)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(customer.name ?? "Cliente")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("DNI: \(customer.dni ?? "-")")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                if selectedCustomerID == customer.objectID {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Theme.accentCyan)
                                }
                             }
                            .padding()
                            .background(Theme.glassBg)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(selectedCustomerID == customer.objectID ? Theme.accentCyan.opacity(0.4) : Theme.glassBorder, lineWidth: 1)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .premiumBackground()
    }
}

struct ProductSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let products: [Product]
    @Binding var selectedProductID: NSManagedObjectID?
    @State private var searchQuery = ""
    
    var filteredProducts: [Product] {
        if searchQuery.isEmpty {
            return products
        } else {
            return products.filter { ($0.name ?? "").localizedCaseInsensitiveContains(searchQuery) }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Seleccionar Producto")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)
            
            // Search Bar
            LabelledSearchField(title: "Buscar producto...", text: $searchQuery)
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            
            // List of products
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(filteredProducts) { product in
                        Button(action: {
                            selectedProductID = product.objectID
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: "shippingbox.fill")
                                    .font(.title2)
                                    .foregroundStyle(Theme.accentOrange)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(product.name ?? "Producto")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("\(currency(product.price)) • Stock: \(product.stock)")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                if selectedProductID == product.objectID {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Theme.accentOrange)
                                }
                            }
                            .padding()
                            .background(Theme.glassBg)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(selectedProductID == product.objectID ? Theme.accentOrange.opacity(0.4) : Theme.glassBorder, lineWidth: 1)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .premiumBackground()
    }
}

// MARK: - Map Picker Sheet Component for SwiftUI Form
struct MapPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    @Binding var addressName: String
    @Binding var latitude: String
    @Binding var longitude: String
    
    @State private var position: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -12.046374, longitude: -77.042793),
        span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
    ))
    @State private var selectedCoord: CLLocationCoordinate2D? = nil
    @State private var searchText = ""
    @StateObject private var searchCompleter = SearchCompleterWrapper()
    
    // Estados temporales locales para aislamiento transaccional
    @State private var tempAddressName: String = ""
    @State private var tempLatitude: String = ""
    @State private var tempLongitude: String = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button("Cerrar") {
                    dismiss()
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.accentOrange)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Theme.glassBg)
            
            // Search Bar
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Theme.textSecondary)
                    TextField("Buscar dirección en Lima...", text: $searchText)
                        .textFieldStyle(.plain)
                        .foregroundStyle(Theme.textPrimary)
                        .font(.system(size: 14))
                        .onChange(of: searchText) { _, newValue in
                            searchCompleter.queryFragment = newValue
                        }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Theme.glassBg)
                .cornerRadius(10)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                
                // Search Results Autocomplete list
                if !searchCompleter.results.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(searchCompleter.results, id: \.self) { completion in
                                Button(action: {
                                    selectCompletion(completion)
                                }) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(completion.title)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Theme.textPrimary)
                                        Text(completion.subtitle)
                                            .font(.system(size: 11))
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 4)
                                    .padding(.horizontal, 16)
                                }
                                .buttonStyle(.plain)
                                Divider()
                                    .background(Theme.glassBorder)
                            }
                        }
                    }
                    .frame(maxHeight: 180)
                    .background(Theme.glassBg)
                }
            }
            .background(Theme.glassBg)
            
            // Map
            ZStack(alignment: .bottom) {
                MapReader { reader in
                    Map(position: $position) {
                        if let coord = selectedCoord {
                            Marker(tempAddressName.isEmpty ? "Ubicación Seleccionada" : tempAddressName, coordinate: coord)
                                .tint(Theme.accentCyan)
                        }
                    }
                    .onTapGesture { screenPoint in
                        if let coord = reader.convert(screenPoint, from: .local) {
                            selectedCoord = coord
                            tempLatitude = String(format: "%.6f", coord.latitude)
                            tempLongitude = String(format: "%.6f", coord.longitude)
                            reverseGeocode(coord)
                        }
                    }
                }
                .ignoresSafeArea(edges: .bottom)
                
                // Set Location Button & Preview Card
                if selectedCoord != nil {
                    VStack(spacing: 12) {
                        // Tarjeta de información de la dirección
                        VStack(alignment: .leading, spacing: 4) {
                            Text("DIRECCIÓN SELECCIONADA")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                            Text(tempAddressName.isEmpty ? "Cargando dirección..." : tempAddressName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                            Text("Coordenadas: \(tempLatitude), \(tempLongitude)")
                                .font(.system(size: 10))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.glassBg)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.glassBorder, lineWidth: 1))
                        .shadow(color: .black.opacity(0.3), radius: 8)
                        
                        Button(action: {
                            addressName = tempAddressName
                            latitude = tempLatitude
                            longitude = tempLongitude
                            dismiss()
                        }) {
                            Text("Fijar Dirección")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(Theme.accentCyan)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .shadow(color: Theme.accentCyan.opacity(0.3), radius: 6)
                        }
                    }
                    .padding(20)
                    .background(
                        LinearGradient(colors: [Color.black.opacity(0.85), Color.black.opacity(0.0)], startPoint: .bottom, endPoint: .top)
                    )
                }
            }
        }
        .premiumBackground()
        .onAppear {
            tempAddressName = addressName
            tempLatitude = latitude
            tempLongitude = longitude
            
            if let lat = Double(latitude), let lon = Double(longitude), lat != 0 && lon != 0 {
                let coord = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                selectedCoord = coord
                position = .region(MKCoordinateRegion(
                    center: coord,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                ))
            } else {
                position = .region(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: -12.046374, longitude: -77.042793),
                    span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
                ))
            }
        }
    }
    
    private func selectCompletion(_ completion: MKLocalSearchCompletion) {
        searchCompleter.results = []
        searchText = ""
        
        let searchRequest = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: searchRequest)
        search.start { response, error in
            guard let coord = response?.mapItems.first?.placemark.coordinate else { return }
            selectedCoord = coord
            tempAddressName = completion.title
            tempLatitude = String(format: "%.6f", coord.latitude)
            tempLongitude = String(format: "%.6f", coord.longitude)
            position = .region(MKCoordinateRegion(
                center: coord,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))
        }
    }
    
    private func reverseGeocode(_ coord: CLLocationCoordinate2D) {
        CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: coord.latitude, longitude: coord.longitude)) { placemarks, error in
            if let name = placemarks?.first?.name {
                tempAddressName = name
            } else if let address = placemarks?.first?.thoroughfare {
                tempAddressName = address
            } else {
                tempAddressName = "Ubicación Marcada"
            }
        }
    }
}

class SearchCompleterWrapper: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var queryFragment: String = "" {
        didSet {
            completer.queryFragment = queryFragment
        }
    }
    @Published var results: [MKLocalSearchCompletion] = []
    
    private let completer = MKLocalSearchCompleter()
    
    override init() {
        super.init()
        completer.delegate = self
        // Restringir a Lima, Perú
        completer.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: -12.046374, longitude: -77.042793),
            span: MKCoordinateSpan(latitudeDelta: 0.15, longitudeDelta: 0.15)
        )
    }
    
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        results = completer.results
    }
    
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        // Ignorar errores
    }
}
