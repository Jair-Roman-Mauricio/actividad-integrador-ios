//
//  MoreViews.swift
//  TecStore
//
//  Contiene las vistas del módulo de reportes, configuración y acerca de en SwiftUI.
//

import CoreData
import SwiftUI

// MÓDULO REPORTES (SwiftUI)
// Se abre desde UIKit mediante UIHostingController.
import Charts

struct ReportesView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(fetchRequest: CoreDataRequests.salesNewestFirst) private var sales: FetchedResults<Sale>
    @FetchRequest(fetchRequest: CoreDataRequests.productsByStock) private var products: FetchedResults<Product>
    @FetchRequest(fetchRequest: CoreDataRequests.customersByName) private var customers: FetchedResults<Customer>

    @State private var showAuditSheet = false

    // KPIs computados
    private var netRevenue: Double {
        sales.map(\.subtotal).reduce(0.0, +)
    }

    private var netProfit: Double {
        calculateNetProfit(sales: sales, context: viewContext)
    }

    private var profitMargin: Double {
        let rev = netRevenue
        return rev > 0 ? (netProfit / rev) * 100.0 : 0.0
    }

    private var ticketPromedio: Double {
        sales.isEmpty ? 0.0 : sales.map(\.total).reduce(0.0, +) / Double(sales.count)
    }

    private var dailyProfits: [DailyProfitData] {
        getDailyProfits(sales: sales, context: viewContext)
    }

    private var topProducts: [ProductVolumeData] {
        getTopProducts(sales: sales)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Título Principal
                Text("Reportes")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.bottom, 2)

                // Grid de KPIs Financieros
                let columns = [GridItem(.flexible()), GridItem(.flexible())]
                LazyVGrid(columns: columns, spacing: 16) {
                    MetricCard(title: "Ingresos Netos", value: currency(netRevenue), icon: "banknote.fill", color: .green)
                    MetricCard(title: "Ganancia Neta", value: currency(netProfit), icon: "dollarsign.circle.fill", color: Theme.cyan)
                    MetricCard(title: "Margen Neto", value: String(format: "%.1f%%", profitMargin), icon: "percent", color: Theme.orange)
                    MetricCard(title: "Ticket Promedio", value: currency(ticketPromedio), icon: "tag.fill", color: Theme.blue)
                }

                // Gráfico 1: Tendencia de Ganancias (7d)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Tendencia de Ganancias (7 días)")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    
                    Chart {
                        ForEach(dailyProfits) { item in
                            BarMark(
                                x: .value("Día", item.date, unit: .day),
                                y: .value("Ganancia", item.profit)
                            )
                            .foregroundStyle(Theme.cyan.gradient)
                            .cornerRadius(4)
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day)) { value in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.day().month())
                        }
                    }
                    .frame(height: 180)
                }
                .padding(16)
                .cardBackground()

                // Gráfico 2: Productos Más Vendidos
                VStack(alignment: .leading, spacing: 12) {
                    Text("Productos Más Vendidos (Volumen)")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    
                    if topProducts.isEmpty {
                        Text("Sin datos de volumen de ventas.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 40)
                    } else {
                        Chart {
                            ForEach(topProducts) { item in
                                BarMark(
                                    x: .value("Cantidad", item.quantity),
                                    y: .value("Producto", item.productName)
                                )
                                .foregroundStyle(Theme.blue.gradient)
                                .cornerRadius(4)
                            }
                        }
                        .frame(height: 180)
                    }
                }
                .padding(16)
                .cardBackground()

                // Producto con menor stock
                if let lowestStock = products.first {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Producto con menor stock")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        ProductRow(product: lowestStock)
                    }
                    .padding(16)
                    .cardBackground()
                }

                // Stock Crítico
                let criticalStockProducts = products.filter { $0.stock <= 5 }
                if !criticalStockProducts.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Stock Crítico (≤ 5 unidades)")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        ForEach(criticalStockProducts) { product in
                            ProductRow(product: product)
                                .padding(12)
                                .cardBackground()
                        }
                    }
                }

                // Botón Revisar Auditoría
                VStack(alignment: .leading, spacing: 10) {
                    Text("Auditoría de Actividades")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.top, 10)
                    
                    Button(action: {
                        showAuditSheet = true
                    }) {
                        HStack {
                            Image(systemName: "clock.badge.checkmark.fill")
                                .font(.system(size: 16))
                            Text("Revisar Auditoría")
                                .font(.system(size: 15, weight: .bold))
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 16)
                        .foregroundStyle(Theme.textPrimary)
                        .background(Theme.glassBg)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Theme.glassBorder, lineWidth: 1)
                        )
                    }
                }
                .padding(.bottom, 20)
            }
            .padding()
        }
        .premiumBackground()
        .sheet(isPresented: $showAuditSheet) {
            AuditLogsSheetView()
        }
    }

    // Funciones auxiliares de cálculo
    private func calculateNetProfit(sales: FetchedResults<Sale>, context: NSManagedObjectContext) -> Double {
        var profit = 0.0
        var costCache = [String: Double]()
        
        for sale in sales {
            let name = sale.productName ?? ""
            let unitCost: Double
            if let cached = costCache[name] {
                unitCost = cached
            } else {
                let req = NSFetchRequest<Compra>(entityName: "Compra")
                req.predicate = NSPredicate(format: "producto == %@", name)
                let purchases = (try? context.fetch(req)) ?? []
                if !purchases.isEmpty {
                    let totalQty = purchases.reduce(0) { $0 + Int($1.cantidad) }
                    let totalCost = purchases.reduce(0.0) { $0 + ($1.precioUnitario * Double($1.cantidad)) }
                    if totalQty > 0 {
                        unitCost = totalCost / Double(totalQty)
                    } else {
                        let sorted = purchases.sorted { ($0.fechaCompra ?? Date.distantPast) > ($1.fechaCompra ?? Date.distantPast) }
                        unitCost = sorted.first?.precioUnitario ?? (sale.precio * 0.70)
                    }
                } else {
                    unitCost = sale.precio * 0.70
                }
                costCache[name] = unitCost
            }
            
            let saleProfit = sale.subtotal - (unitCost * Double(sale.quantity))
            profit += saleProfit
        }
        return profit
    }

    private func getDailyProfits(sales: FetchedResults<Sale>, context: NSManagedObjectContext) -> [DailyProfitData] {
        let calendar = Calendar.current
        var dailyData = [DailyProfitData]()
        var costCache = [String: Double]()
        
        for dayOffset in (0..<7).reversed() {
            guard let dayDate = calendar.date(byAdding: .day, value: -dayOffset, to: Date()) else { continue }
            
            let daySales = sales.filter { sale in
                if let saleDate = sale.fechaVenta {
                    return calendar.isDate(saleDate, inSameDayAs: dayDate)
                }
                return false
            }
            
            var dayProfit = 0.0
            for sale in daySales {
                let name = sale.productName ?? ""
                let unitCost: Double
                if let cached = costCache[name] {
                    unitCost = cached
                } else {
                    let req = NSFetchRequest<Compra>(entityName: "Compra")
                    req.predicate = NSPredicate(format: "producto == %@", name)
                    let purchases = (try? context.fetch(req)) ?? []
                    if !purchases.isEmpty {
                        let totalQty = purchases.reduce(0) { $0 + Int($1.cantidad) }
                        let totalCost = purchases.reduce(0.0) { $0 + ($1.precioUnitario * Double($1.cantidad)) }
                        if totalQty > 0 {
                            unitCost = totalCost / Double(totalQty)
                        } else {
                            let sorted = purchases.sorted { ($0.fechaCompra ?? Date.distantPast) > ($1.fechaCompra ?? Date.distantPast) }
                            unitCost = sorted.first?.precioUnitario ?? (sale.precio * 0.70)
                        }
                    } else {
                        unitCost = sale.precio * 0.70
                    }
                    costCache[name] = unitCost
                }
                
                dayProfit += (sale.subtotal - (unitCost * Double(sale.quantity)))
            }
            dailyData.append(DailyProfitData(date: dayDate, profit: dayProfit))
        }
        return dailyData
    }

    private func getTopProducts(sales: FetchedResults<Sale>) -> [ProductVolumeData] {
        var volumes = [String: Int]()
        for sale in sales {
            let name = sale.productName ?? "Desconocido"
            volumes[name, default: 0] += Int(sale.quantity)
        }
        let sorted = volumes.sorted { $0.value > $1.value }
        let top5 = sorted.prefix(5)
        return top5.map { ProductVolumeData(productName: $0.key, quantity: $0.value) }
    }
}

// NUEVA VISTA MODAL: Bitácora de Auditoría
struct AuditLogsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        entity: AuditLog.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \AuditLog.timestamp, ascending: false)]
    ) private var auditLogs: FetchedResults<AuditLog>
    
    @State private var logSearchText = ""
    @State private var logCurrentPage = 1
    @State private var selectedFilter = "Todos"
    @State private var showFilterSheet = false
    private let logsPerPage = 5
    
    let filters = ["Todos", "Ventas", "Compras", "Productos", "Clientes", "Usuarios"]
    
    private var filteredAuditLogs: [AuditLog] {
        var result = Array(auditLogs)
        
        // Filtrar por categoría seleccionada
        switch selectedFilter {
        case "Ventas":
            result = result.filter { $0.action == "Registro de Venta" }
        case "Compras":
            result = result.filter { $0.action == "Registro de Compra" }
        case "Productos":
            result = result.filter { $0.action == "Registro de Producto" }
        case "Clientes":
            result = result.filter { $0.action == "Registro de Cliente" }
        case "Usuarios":
            result = result.filter { $0.action == "Inicio de Sesión" || $0.action == "Registro de Usuario" }
        default:
            break
        }
        
        // Filtrar por texto de búsqueda
        if !logSearchText.isEmpty {
            let q = logSearchText.lowercased()
            result = result.filter { log in
                (log.action ?? "").lowercased().contains(q) ||
                (log.username ?? "").lowercased().contains(q) ||
                (log.details ?? "").lowercased().contains(q)
            }
        }
        
        return result
    }
    
    private func totalLogsPages(count: Int) -> Int {
        count == 0 ? 1 : Int(ceil(Double(count) / Double(logsPerPage)))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Bitácora de Auditoría")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)
            
            // Buscador
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.textSecondary)
                TextField("Buscar por acción, usuario o detalle...", text: $logSearchText)
                    .textFieldStyle(.plain)
                    .foregroundStyle(Theme.textPrimary)
                    .font(.system(size: 14))
                
                if !logSearchText.isEmpty {
                    Button(action: {
                        logSearchText = ""
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.04))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Theme.glassBorder, lineWidth: 1)
            )
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
            .onChange(of: logSearchText) {
                logCurrentPage = 1
            }
            
            // Filtro por categoría (abre Bottom Sheet)
            Button(action: {
                showFilterSheet = true
            }) {
                HStack {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .foregroundStyle(Theme.cyan)
                    Text("Categoría: \(selectedFilter)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.04))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.glassBorder, lineWidth: 1)
                )
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
            .onChange(of: selectedFilter) {
                logCurrentPage = 1
            }
            
            // Listado de Logs
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    let filteredLogs = filteredAuditLogs
                    if filteredLogs.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "magnifyingglass.circle.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(Theme.textSecondary)
                            Text("No se encontraron registros")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text("Prueba con otros filtros o términos de búsqueda.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                        .cardBackground()
                    } else {
                        let totalPagesCount = totalLogsPages(count: filteredLogs.count)
                        let resolvedPage = min(logCurrentPage, totalPagesCount)
                        let startIndex = (resolvedPage - 1) * logsPerPage
                        let endIndex = min(startIndex + logsPerPage, filteredLogs.count)
                        let pageLogs = Array(filteredLogs[startIndex..<endIndex])
                        
                        ForEach(pageLogs, id: \.id) { log in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(log.action ?? "Acción")
                                        .font(.headline)
                                        .foregroundStyle(Theme.textPrimary)
                                    Spacer()
                                    Text(log.timestamp?.formatted(date: .abbreviated, time: .shortened) ?? "-")
                                        .font(.caption2)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Text("Usuario: \(log.username ?? "Desconocido")")
                                    .font(.caption)
                                    .foregroundStyle(Theme.cyan)
                                Text(log.details ?? "")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            .padding(14)
                            .cardBackground()
                        }
                        
                        // Paginación de logs
                        if totalPagesCount > 1 {
                            HStack {
                                Button(action: {
                                    if logCurrentPage > 1 {
                                        logCurrentPage -= 1
                                    }
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "chevron.left")
                                        Text("Anterior")
                                    }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(logCurrentPage > 1 ? Theme.textPrimary : Theme.textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(logCurrentPage > 1 ? Color.white.opacity(0.08) : Color.clear)
                                    .cornerRadius(6)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(logCurrentPage > 1 ? Theme.glassBorder : Color.white.opacity(0.04), lineWidth: 1)
                                    )
                                }
                                .disabled(logCurrentPage <= 1)
                                
                                Spacer()
                                Text("Pág. \(resolvedPage) de \(totalPagesCount)")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                                
                                Button(action: {
                                    if logCurrentPage < totalPagesCount {
                                        logCurrentPage += 1
                                    }
                                }) {
                                    HStack(spacing: 4) {
                                        Text("Siguiente")
                                        Image(systemName: "chevron.right")
                                    }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(logCurrentPage < totalPagesCount ? Theme.textPrimary : Theme.textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(logCurrentPage < totalPagesCount ? Color.white.opacity(0.08) : Color.clear)
                                    .cornerRadius(6)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(logCurrentPage < totalPagesCount ? Theme.glassBorder : Color.white.opacity(0.04), lineWidth: 1)
                                    )
                                }
                                .disabled(logCurrentPage >= totalPagesCount)
                            }
                            .padding(.vertical, 8)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .premiumBackground()
        .sheet(isPresented: $showFilterSheet) {
            AuditCategorySelectionSheet(categories: filters, selectedCategory: $selectedFilter)
                .presentationDetents([.fraction(0.42)])
                .presentationDragIndicator(.visible)
        }
    }
}

struct AuditCategorySelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let categories: [String]
    @Binding var selectedCategory: String
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Filtrar por Categoría")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)
            
            Divider()
                .background(Theme.glassBorder)
            
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(categories, id: \.self) { cat in
                        Button(action: {
                            selectedCategory = cat
                            dismiss()
                        }) {
                            HStack {
                                Text(cat)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(selectedCategory == cat ? Theme.cyan : Theme.textPrimary)
                                Spacer()
                                if selectedCategory == cat {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Theme.cyan)
                                        .font(.system(size: 14, weight: .bold))
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(selectedCategory == cat ? Color.white.opacity(0.06) : Color.clear)
                            .cornerRadius(10)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
        }
        .premiumBackground()
    }
}

struct DailyProfitData: Identifiable {
    let id = UUID()
    let date: Date
    let profit: Double
}

struct ProductVolumeData: Identifiable {
    let id = UUID()
    let productName: String
    let quantity: Int
}

// MÓDULO CONFIGURACIÓN (SwiftUI)
// Se abre desde UIKit mediante UIHostingController.
struct ConfiguracionView: View {
    @AppStorage("notifyStock") private var notifyStock = true
    @AppStorage("notifySales") private var notifySales = true
    @AppStorage("notifyPurchases") private var notifyPurchases = true
    @AppStorage("selectedTheme") private var selectedTheme = "Sistema"

    var body: some View {
        Form {
            Section("Preferencias de Notificaciones") {
                Toggle("Notificaciones de stock", isOn: $notifyStock)
                Toggle("Notificaciones de venta", isOn: $notifySales)
                Toggle("Notificaciones de compra", isOn: $notifyPurchases)
            }
            Section("Apariencia") {
                Picker("Tema", selection: $selectedTheme) {
                    ForEach(["Sistema", "Claro", "Oscuro"], id: \.self, content: Text.init)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .premiumBackground()
        .onChange(of: selectedTheme) { _, newValue in
            updateTheme(newValue)
        }
    }
    
    private func updateTheme(_ themeName: String) {
        let style: UIUserInterfaceStyle
        switch themeName {
        case "Claro": style = .light
        case "Oscuro": style = .dark
        default: style = .unspecified
        }
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}

// MÓDULO ACERCA DE (SwiftUI)
// Se abre desde UIKit mediante UIHostingController.
struct AcercaDeView: View {
    var body: some View {
        VStack(spacing: 18) {
            Spacer().frame(height: 20)
            Image(systemName: "cpu.fill")
                .font(.system(size: 72))
                .foregroundStyle(Theme.blue)
            Text("TecStore Manager")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            Text("TecStore Manager es una solución profesional e integral diseñada para facilitar la administración eficiente de inventarios, clientes, ventas en tiempo real, registro de ubicaciones GPS y análisis avanzado de métricas comerciales.")
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 16)
            Spacer()
        }
        .padding()
        .premiumBackground()
    }
}

// NUEVA VISTA MODAL: Notificaciones
struct NotificationListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        entity: Product.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Product.stock, ascending: true)]
    ) private var products: FetchedResults<Product>
    
    @FetchRequest(
        entity: Sale.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Sale.date, ascending: false)]
    ) private var sales: FetchedResults<Sale>
    
    @FetchRequest(
        entity: Compra.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Compra.fechaCompra, ascending: false)]
    ) private var purchases: FetchedResults<Compra>
    
    @AppStorage("notifyStock") private var notifyStock = true
    @AppStorage("notifySales") private var notifySales = true
    @AppStorage("notifyPurchases") private var notifyPurchases = true
    @AppStorage("dismissedNotificationIDs") private var dismissedNotificationIDsData = ""
    
    @State private var showConfirmDismiss = false
    @State private var selectedItemToDismiss: NotificationItem? = nil
    @State private var lastViewed = UserDefaults.standard.object(forKey: "lastViewedNotificationsDate") as? Date ?? Date()
    
    struct NotificationItem: Identifiable {
        let id = UUID()
        let persistentID: String
        let title: String
        let message: String
        let date: Date
        let type: NotificationType
    }
    
    enum NotificationType {
        case stock
        case sale
        case purchase
        
        var icon: String {
            switch self {
            case .stock: return "exclamationmark.triangle.fill"
            case .sale: return "cart.fill"
            case .purchase: return "bag.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .stock: return .orange
            case .sale: return .green
            case .purchase: return Theme.cyan
            }
        }
    }
    
    private var notificationItems: [NotificationItem] {
        var items = [NotificationItem]()
        let dismissed = Set(dismissedNotificationIDsData.components(separatedBy: ",").filter { !$0.isEmpty })
        
        if notifyStock {
            for product in products {
                if product.stock <= 5 {
                    let pid = "stock_\(product.id?.uuidString ?? product.name ?? "")"
                    if !dismissed.contains(pid) {
                        items.append(NotificationItem(
                            persistentID: pid,
                            title: "Stock Crítico",
                            message: "El producto '\(product.name ?? "")' tiene stock bajo (\(product.stock) unidades).",
                            date: product.createdAt ?? Date.distantPast,
                            type: .stock
                        ))
                    }
                }
            }
        }
        
        if notifySales {
            for sale in sales.prefix(5) {
                let pid = "sale_\(sale.id?.uuidString ?? sale.idVenta?.uuidString ?? "")"
                if !dismissed.contains(pid) {
                    let formattedTotal = (sale.total).formatted(.currency(code: "PEN"))
                    items.append(NotificationItem(
                        persistentID: pid,
                        title: "Nueva Venta",
                        message: "Venta registrada para '\(sale.productName ?? "")' (\(sale.quantity) ud) por \(formattedTotal).",
                        date: sale.date ?? Date(),
                        type: .sale
                    ))
                }
            }
        }
        
        if notifyPurchases {
            for purchase in purchases.prefix(5) {
                let pid = "purchase_\(purchase.id?.uuidString ?? "")"
                if !dismissed.contains(pid) {
                    let totalCost = purchase.precioUnitario * Double(purchase.cantidad)
                    let formattedCost = totalCost.formatted(.currency(code: "PEN"))
                    items.append(NotificationItem(
                        persistentID: pid,
                        title: "Nueva Compra",
                        message: "Compra de '\(purchase.producto ?? "")' (\(purchase.cantidad) ud) por \(formattedCost).",
                        date: purchase.fechaCompra ?? Date(),
                        type: .purchase
                    ))
                }
            }
        }
        
        return items.sorted(by: { $0.date > $1.date })
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Notificaciones")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)
            
            Divider()
                .background(Theme.glassBorder)
            
            ScrollView {
                VStack(spacing: 12) {
                    let items = notificationItems
                    if items.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(Theme.textSecondary)
                            Text("No hay notificaciones")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text("No tienes alertas de stock o registros recientes según tus preferencias.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else {
                        ForEach(items) { item in
                            HStack(spacing: 14) {
                                Circle()
                                    .fill(item.type.color.opacity(0.15))
                                    .frame(width: 44, height: 44)
                                    .overlay(
                                        Image(systemName: item.type.icon)
                                            .foregroundStyle(item.type.color)
                                            .font(.system(size: 18))
                                    )
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(item.title)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(Theme.textPrimary)
                                        Spacer()
                                        Text(item.date.formatted(date: .omitted, time: .shortened))
                                            .font(.caption2)
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                    Text(item.message)
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.textSecondary)
                                        .lineLimit(2)
                                }
                                
                                if item.date <= lastViewed {
                                    Button(action: {
                                        selectedItemToDismiss = item
                                        showConfirmDismiss = true
                                    }) {
                                        Image(systemName: "trash")
                                            .font(.system(size: 16))
                                            .foregroundStyle(Theme.accentRed)
                                            .padding(8)
                                    }
                                }
                            }
                            .padding(14)
                            .cardBackground()
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }
        }
        .premiumBackground()
        .alert("Confirmar", isPresented: $showConfirmDismiss) {
            Button("Sí, eliminar", role: .destructive) {
                if let item = selectedItemToDismiss {
                    dismissNotification(id: item.persistentID)
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("¿Ya leiste esta notificación?")
        }
    }
    
    private func dismissNotification(id: String) {
        var current = dismissedNotificationIDsData.components(separatedBy: ",").filter { !$0.isEmpty }
        if !current.contains(id) {
            current.append(id)
            dismissedNotificationIDsData = current.joined(separator: ",")
        }
    }
}
