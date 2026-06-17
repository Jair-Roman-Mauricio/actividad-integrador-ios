//
//  LocationViews.swift
//  TecStore
//
//  Contiene el módulo de Mapa en SwiftUI.
//

import Combine
import CoreData
import CoreLocation
import MapKit
import SwiftUI
import UIKit



// MÓDULO MAPA (SwiftUI)
// Se abre desde UIKit utilizando UIHostingController.
struct MapaView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.colorScheme) var colorScheme
    
    @FetchRequest(
        entity: Sale.entity(),
        sortDescriptors: [NSSortDescriptor(keyPath: \Sale.date, ascending: false)],
        predicate: NSPredicate(format: "isEnvio == YES")
    ) private var shipments: FetchedResults<Sale>

    @State private var position: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -12.0449, longitude: -76.9526),
        span: MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)
    ))
    
    @State private var selectedShipment: Sale? = nil
    @State private var trackingProgress: Double = 0.0
    @State private var isSimulating: Bool = false
    @State private var showArrivalAlert: Bool = false
    @State private var arrivedCustomerName: String = ""
    @State private var routeCoordinates: [CLLocationCoordinate2D] = []
    @State private var showCallInterface = false
    
    @State private var searchText = ""
    @State private var currentPage = 1
    private let itemsPerPage = 5

    private var filteredShipments: [Sale] {
        if searchText.isEmpty {
            return Array(shipments)
        } else {
            let query = searchText.lowercased()
            return shipments.filter { shipment in
                (shipment.customerName ?? "").lowercased().contains(query) ||
                (shipment.productName ?? "").lowercased().contains(query) ||
                (shipment.origenNombre ?? "").lowercased().contains(query) ||
                (shipment.destinoNombre ?? "").lowercased().contains(query) ||
                (shipment.estadoEnvio ?? "").lowercased().contains(query)
            }
        }
    }

    private var totalPages: Int {
        let count = filteredShipments.count
        return count == 0 ? 1 : Int(ceil(Double(count) / Double(itemsPerPage)))
    }

    var body: some View {
        VStack(spacing: 0) {
            if let shipment = selectedShipment {
                trackingDetailView(for: shipment)
            } else {
                shipmentListContents
            }
        }
        .premiumBackground()
        .alert("¡Envío Entregado!", isPresented: $showArrivalAlert) {
            Button("Aceptar", role: .cancel) { }
        } message: {
            Text("El pedido de \(arrivedCustomerName) ha llegado con éxito a su destino.")
        }
        .fullScreenCover(isPresented: $showCallInterface) {
            LlamadaView(driverName: "Anderson")
        }
        .onChange(of: searchText) {
            currentPage = 1
        }
        .onReceive(Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()) { _ in
            guard isSimulating, let shipment = selectedShipment else { return }
            if trackingProgress < 1.0 {
                trackingProgress += 0.015
                if trackingProgress > 1.0 {
                    trackingProgress = 1.0
                    isSimulating = false
                    shipment.estadoEnvio = "Entregado"
                    shipment.progresoEnvio = 1.0
                    arrivedCustomerName = shipment.customerName ?? "Cliente"
                    showArrivalAlert = true
                } else {
                    shipment.estadoEnvio = "En Camino"
                    shipment.progresoEnvio = trackingProgress
                }
                try? viewContext.save()
            }
        }
    }
    

    private var shipmentListContents: some View {
        VStack(spacing: 0) {
            // Header con Título y Cantidad Total
            HStack {
                Text("Envíos Programados (\(shipments.count))")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 12)
            
            // Buscador Premium
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.textSecondary)
                TextField("Buscar cliente, producto, dirección...", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundStyle(Theme.textPrimary)
                    .font(.system(size: 14))
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Theme.soft)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Theme.glassBorder, lineWidth: 1)
            )
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
            
            // Listado con ScrollView
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    let filtered = filteredShipments
                    if filtered.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "magnifyingglass.circle.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(Theme.textSecondary)
                            Text("No se encontraron envíos")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text("Prueba con otros términos de búsqueda.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                        .cardBackground()
                    } else {
                        let totalPagesCount = totalPages
                        let currentResolvedPage = min(currentPage, totalPagesCount)
                        let startIndex = (currentResolvedPage - 1) * itemsPerPage
                        let endIndex = min(startIndex + itemsPerPage, filtered.count)
                        let pageShipments = Array(filtered[startIndex..<endIndex])
                        
                        ForEach(pageShipments) { shipment in
                            Button(action: {
                                selectedShipment = shipment
                                isSimulating = false
                                if shipment.estadoEnvio != "Entregado" {
                                    trackingProgress = 0.0
                                    shipment.progresoEnvio = 0.0
                                    shipment.estadoEnvio = "Pendiente"
                                    try? viewContext.save()
                                } else {
                                    trackingProgress = 1.0
                                }
                                
                                // Enfocar cámara en la región de origen y destino con un zoom a nivel calles/avenidas
                                let origin = sanitizeCoordinate(lat: shipment.origenLatitud, lon: shipment.origenLongitud, isDestino: false)
                                let destination = sanitizeCoordinate(lat: shipment.destinoLatitud, lon: shipment.destinoLongitud, isDestino: true)
                                
                                var startLat = origin.latitude
                                var startLon = origin.longitude
                                var endLat = destination.latitude
                                var endLon = destination.longitude
                                
                                if startLat == endLat && startLon == endLon {
                                    startLat = -12.046374
                                    startLon = -77.042793
                                    endLat = -12.0225
                                    endLon = -76.9850
                                }
                                
                                let startCoord = CLLocationCoordinate2D(latitude: startLat, longitude: startLon)
                                let endCoord = CLLocationCoordinate2D(latitude: endLat, longitude: endLon)
                                fetchRoute(from: startCoord, to: endCoord)
                                
                                let centerLat = (startLat + endLat) / 2.0
                                let centerLon = (startLon + endLon) / 2.0
                                let deltaLat = abs(startLat - endLat) * 2.2
                                let deltaLon = abs(startLon - endLon) * 2.2
                                
                                position = .region(MKCoordinateRegion(
                                    center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
                                    span: MKCoordinateSpan(
                                        latitudeDelta: max(0.004, min(0.015, deltaLat)),
                                        longitudeDelta: max(0.004, min(0.015, deltaLon))
                                    )
                                ))
                            }) {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(shipment.customerName ?? "Cliente")
                                                .font(.headline)
                                                .foregroundStyle(Theme.textPrimary)
                                                .lineLimit(1)
                                            Text(shipment.productName ?? "Producto")
                                                .font(.subheadline)
                                                .foregroundStyle(Theme.textSecondary)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        
                                        statusBadge(for: shipment.estadoEnvio ?? "Pendiente")
                                    }
                                    
                                    Divider()
                                        .background(Theme.glassBorder)
                                    
                                    HStack(spacing: 8) {
                                        Image(systemName: "mappin.circle.fill")
                                            .foregroundStyle(Theme.accentOrange)
                                        Text("De: \(shipment.origenNombre ?? "Origen")")
                                            .font(.caption)
                                            .foregroundStyle(Theme.textSecondary)
                                            .lineLimit(1)
                                    }
                                    
                                    HStack(spacing: 8) {
                                        Image(systemName: "mappin.and.ellipse.circle.fill")
                                            .foregroundStyle(Theme.accentGreen)
                                        Text("A: \(shipment.destinoNombre ?? "Destino")")
                                            .font(.caption)
                                            .foregroundStyle(Theme.textSecondary)
                                            .lineLimit(1)
                                    }
                                    
                                    if shipment.progresoEnvio > 0 && shipment.progresoEnvio < 1.0 {
                                        ProgressView(value: shipment.progresoEnvio)
                                            .tint(Theme.accentCyan)
                                            .background(Theme.soft)
                                    }
                                }
                                .padding(16)
                                .cardBackground()
                            }
                            .buttonStyle(.plain)
                        }
                        
                        // Barra de paginación
                        if totalPagesCount > 1 {
                            HStack(spacing: 16) {
                                Button(action: {
                                    if currentPage > 1 {
                                        currentPage -= 1
                                    }
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "chevron.left")
                                        Text("Anterior")
                                    }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(currentPage > 1 ? Theme.textPrimary : Theme.textSecondary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(currentPage > 1 ? Theme.soft : Color.clear)
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(currentPage > 1 ? Theme.glassBorder : Color.clear, lineWidth: 1)
                                    )
                                }
                                .disabled(currentPage <= 1)
                                
                                Spacer()
                                
                                Text("Pág. \(currentResolvedPage) de \(totalPagesCount)")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                
                                Spacer()
                                
                                Button(action: {
                                    if currentPage < totalPagesCount {
                                        currentPage += 1
                                    }
                                }) {
                                    HStack(spacing: 4) {
                                        Text("Siguiente")
                                        Image(systemName: "chevron.right")
                                    }
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(currentPage < totalPagesCount ? Theme.textPrimary : Theme.textSecondary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(currentPage < totalPagesCount ? Theme.soft : Color.clear)
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(currentPage < totalPagesCount ? Theme.glassBorder : Color.clear, lineWidth: 1)
                                    )
                                }
                                .disabled(currentPage >= totalPagesCount)
                            }
                            .padding(.top, 10)
                            .padding(.bottom, 20)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 100)
            }
        }
    }
    
    private func trackingDetailView(for shipment: Sale) -> some View {
        var origin = sanitizeCoordinate(lat: shipment.origenLatitud, lon: shipment.origenLongitud, isDestino: false)
        var destination = sanitizeCoordinate(lat: shipment.destinoLatitud, lon: shipment.destinoLongitud, isDestino: true)
        
        if origin.latitude == destination.latitude && origin.longitude == destination.longitude {
            origin = CLLocationCoordinate2D(latitude: -12.046374, longitude: -77.042793)
            destination = CLLocationCoordinate2D(latitude: -12.0225, longitude: -76.9850)
        }
        
        return ZStack(alignment: .bottom) {
            // 1. MAPA OCUPANDO TODO EL FONDO
            Map(position: $position) {
                Marker(shipment.origenNombre ?? "Origen", coordinate: origin)
                    .tint(Theme.accentOrange)
                
                Marker(shipment.destinoNombre ?? "Destino", coordinate: destination)
                    .tint(Theme.accentGreen)
                
                Annotation("Vehículo", coordinate: currentVehicleCoordinate(for: shipment)) {
                    VStack(spacing: 4) {
                        // Tag flotante de tiempo restante
                        Text(etaText(for: trackingProgress))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Theme.glassBg)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 2)
                        
                        // Icono del vehículo
                        Image(systemName: "box.truck.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(Theme.blue)
                            .clipShape(Circle())
                            .shadow(color: Theme.blue.opacity(0.4), radius: 6)
                    }
                }
                
                if !routeCoordinates.isEmpty {
                    MapPolyline(coordinates: routeCoordinates)
                        .stroke(Theme.blue.opacity(0.7), lineWidth: 4)
                } else {
                    MapPolyline(coordinates: [origin, destination])
                        .stroke(Theme.blue.opacity(0.7), lineWidth: 4)
                }
            }
            .id("tracking-map-\(routeCoordinates.count)")
            .ignoresSafeArea(edges: .all)
            
            // 2. FLOATING TOP BAR (CON DIRECCIÓN DE DESTINO Y BOTÓN ATRÁS)
            VStack {
                HStack(spacing: 12) {
                    Button(action: {
                        selectedShipment = nil
                        routeCoordinates = []
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 44, height: 44)
                            .background(Theme.glassBg)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Theme.glassBorder, lineWidth: 1))
                    }
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ENTREGANDO EN")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Theme.textSecondary)
                            Text(shipment.destinoNombre ?? "Dirección de Llegada")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                        }
                        Spacer()
                        
                        statusBadge(for: shipment.estadoEnvio ?? "Pendiente")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Theme.glassBg)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.glassBorder, lineWidth: 1))
                }
                .padding(.horizontal, 20)
                .padding(.top, 50)
                
                Spacer()
            }
            
            // 4. PANEL INFERIOR DE DETALLE DE TRANSPORTE (ESTILO SEGUNDA IMAGEN)
            VStack(spacing: 0) {
                // Cabecera azul del panel (Supervisor-oriented)
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("CONSOLA DE MONITOREO DE DESPACHOS")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Monitoreando estado del despacho y ruta del transportista en tiempo real.")
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    Spacer()
                    
                    Image(systemName: "chart.bar.doc.horizontal.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.blue.opacity(0.85))
                
                // Detalle del Conductor y Vehículo
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        // Avatar del Conductor
                        ZStack(alignment: .bottomTrailing) {
                            Image(systemName: "person.crop.circle.fill")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 48, height: 48)
                                .foregroundStyle(Theme.textPrimary.opacity(0.9))
                                .background(Theme.soft)
                                .clipShape(Circle())
                            
                            // Rating flotante
                            HStack(spacing: 1) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 6))
                                    .foregroundStyle(.yellow)
                                Text("4.8")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 3)
                            .padding(.vertical, 1.5)
                            .background(Color.black)
                            .clipShape(Capsule())
                            .offset(x: 3, y: 3)
                        }
                        
                        // Información
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text("Transportista: Anderson")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            
                            Text("Honda Civic • Plata")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            
                            Text("PLACA: 3M53AF2")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Theme.accentOrange)
                        }
                        
                        Spacer()
                        
                        // Botón de llamar
                        Button(action: {
                            showCallInterface = true
                        }) {
                            Image(systemName: "phone.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textPrimary)
                                .frame(width: 32, height: 32)
                                .background(Theme.soft)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Theme.glassBorder, lineWidth: 1))
                        }
                    }
                    
                    Divider()
                        .background(Theme.glassBorder)
                    
                    // Controles de Simulación y progreso
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            // Carga/Detalles de supervisión real
                            HStack {
                                Image(systemName: "shippingbox.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.textSecondary)
                                Text("Carga: \(shipment.quantity) ud(s) - \(shipment.productName ?? "Producto") (Cliente: \(shipment.customerName ?? "Cliente"))")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Theme.soft)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Theme.glassBorder, lineWidth: 1))
                            
                            // Botón de Simulación de Rastreo (Activo)
                            Button(action: {
                                isSimulating.toggle()
                            }) {
                                Image(systemName: isSimulating ? "pause.fill" : "play.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.black)
                                    .frame(width: 32, height: 32)
                                    .background(shipment.estadoEnvio == "Entregado" ? Color.gray : Theme.accentCyan)
                                    .clipShape(Circle())
                                    .shadow(color: (shipment.estadoEnvio == "Entregado" ? Color.gray : Theme.accentCyan).opacity(0.3), radius: 4)
                            }
                            .disabled(shipment.estadoEnvio == "Entregado")
                        }
                        
                        // Barra de Progreso
                        VStack(spacing: 4) {
                            ProgressView(value: trackingProgress)
                                .tint(Theme.accentCyan)
                                .background(Theme.soft)
                            
                            HStack {
                                Text(String(format: "Progreso de entrega: %.0f%%", trackingProgress * 100))
                                    .font(.system(size: 9))
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                                if isSimulating {
                                    Text("Rastreando en tiempo real...")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(Theme.accentCyan)
                                } else {
                                    Text("Monitoreo pausado")
                                        .font(.system(size: 9))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .background(Theme.glassBg)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.4 : 0.08), radius: 15)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .onAppear {
            isSimulating = false
            if shipment.estadoEnvio != "Entregado" {
                trackingProgress = 0.0
                shipment.progresoEnvio = 0.0
                shipment.estadoEnvio = "Pendiente"
                try? viewContext.save()
            } else {
                trackingProgress = 1.0
            }
            
            let origin = sanitizeCoordinate(lat: shipment.origenLatitud, lon: shipment.origenLongitud, isDestino: false)
            let destination = sanitizeCoordinate(lat: shipment.destinoLatitud, lon: shipment.destinoLongitud, isDestino: true)
            
            var startLat = origin.latitude
            var startLon = origin.longitude
            var endLat = destination.latitude
            var endLon = destination.longitude
            
            if startLat == endLat && startLon == endLon {
                startLat = -12.046374
                startLon = -77.042793
                endLat = -12.0225
                endLon = -76.9850
            }
            
            let startCoord = CLLocationCoordinate2D(latitude: startLat, longitude: startLon)
            let endCoord = CLLocationCoordinate2D(latitude: endLat, longitude: endLon)
            fetchRoute(from: startCoord, to: endCoord)
            
            let centerLat = (startLat + endLat) / 2.0
            let centerLon = (startLon + endLon) / 2.0
            let deltaLat = abs(startLat - endLat) * 2.2
            let deltaLon = abs(startLon - endLon) * 2.2
            
            position = .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
                span: MKCoordinateSpan(
                    latitudeDelta: max(0.004, min(0.015, deltaLat)),
                    longitudeDelta: max(0.004, min(0.015, deltaLon))
                )
            ))
        }
    }
    
    private func etaText(for progress: Double) -> String {
        if progress >= 1.0 {
            return "Llegó"
        }
        let minutes = Int((1.0 - progress) * 8.0) + 1
        return "\(minutes) min"
    }
    
    private func sanitizeCoordinate(lat: Double, lon: Double, isDestino: Bool) -> CLLocationCoordinate2D {
        let limaLatRange = -12.5 ... -11.7
        let limaLonRange = -77.2 ... -76.6
        
        if limaLatRange.contains(lat) && limaLonRange.contains(lon) {
            return CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
        
        if isDestino {
            // Tecsup Santa Anita fallback
            return CLLocationCoordinate2D(latitude: -12.0225, longitude: -76.9850)
        } else {
            // Almacén TecStore fallback
            return CLLocationCoordinate2D(latitude: -12.046374, longitude: -77.042793)
        }
    }

    private func fetchRoute(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination))
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        directions.calculate { response, error in
            guard let route = response?.routes.first else {
                let steps = 50
                var coords: [CLLocationCoordinate2D] = []
                for i in 0...steps {
                    let p = Double(i) / Double(steps)
                    let lat = origin.latitude + (destination.latitude - origin.latitude) * p
                    let lon = origin.longitude + (destination.longitude - origin.longitude) * p
                    coords.append(CLLocationCoordinate2D(latitude: lat, longitude: lon))
                }
                DispatchQueue.main.async {
                    self.routeCoordinates = coords
                }
                return
            }
            
            let pointCount = route.polyline.pointCount
            var coords = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: pointCount)
            route.polyline.getCoordinates(&coords, range: NSRange(location: 0, length: pointCount))
            
            DispatchQueue.main.async {
                self.routeCoordinates = coords
            }
        }
    }

    private func currentVehicleCoordinate(for shipment: Sale) -> CLLocationCoordinate2D {
        var origin = sanitizeCoordinate(lat: shipment.origenLatitud, lon: shipment.origenLongitud, isDestino: false)
        var destination = sanitizeCoordinate(lat: shipment.destinoLatitud, lon: shipment.destinoLongitud, isDestino: true)
        
        if origin.latitude == destination.latitude && origin.longitude == destination.longitude {
            origin = CLLocationCoordinate2D(latitude: -12.046374, longitude: -77.042793)
            destination = CLLocationCoordinate2D(latitude: -12.0225, longitude: -76.9850)
        }
        
        let p = (selectedShipment?.objectID == shipment.objectID) ? trackingProgress : shipment.progresoEnvio
        
        if !routeCoordinates.isEmpty {
            let index = Int(Double(routeCoordinates.count - 1) * p)
            if index >= 0 && index < routeCoordinates.count {
                return routeCoordinates[index]
            }
        }
        
        let lat = origin.latitude + (destination.latitude - origin.latitude) * p
        let lon = origin.longitude + (destination.longitude - origin.longitude) * p
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func statusBadge(for status: String) -> some View {
        let color: Color
        let text: String
        switch status {
        case "Entregado":
            color = Theme.accentGreen
            text = "ENTREGADO"
        case "En Camino":
            color = Theme.blue
            text = "EN CAMINO"
        default:
            color = Theme.accentOrange
            text = "PENDIENTE"
        }
        
        return Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(color.opacity(0.4), lineWidth: 1))
    }

}

// VISTA DE INTERFAZ DE LLAMADA
struct LlamadaView: View {
    @Environment(\.dismiss) private var dismiss
    let driverName: String
    
    @State private var callDuration = 0
    @State private var callStatus = "Llamando..."
    @State private var timer: Timer? = nil
    @State private var isMuted = false
    @State private var isSpeakerOn = false
    
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ZStack {
            // Fondo degradado dinámico premium
            LinearGradient(
                colors: [Theme.backgroundStart, Theme.backgroundEnd],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                // Información de llamada
                VStack(spacing: 8) {
                    Text(driverName)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                    
                    Text(callStatus)
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.textSecondary)
                }
                
                // Foto del conductor (avatar por defecto generado en Assets)
                Image("driver_avatar")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 150, height: 150)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Theme.glassBorder, lineWidth: 4))
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.4 : 0.08), radius: 15)
                    .padding(.vertical, 20)
                
                Spacer()
                
                // Controles de audio
                HStack(spacing: 40) {
                    // Botón de silenciar
                    VStack(spacing: 8) {
                        Button(action: {
                            isMuted.toggle()
                        }) {
                            Image(systemName: isMuted ? "mic.slash.fill" : "mic.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(isMuted ? Color(uiColor: .systemBackground) : Theme.textPrimary)
                                .frame(width: 56, height: 56)
                                .background(isMuted ? Theme.textPrimary : Theme.soft)
                                .clipShape(Circle())
                        }
                        Text("Silenciar")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    
                    // Botón de altavoz
                    VStack(spacing: 8) {
                        Button(action: {
                            isSpeakerOn.toggle()
                        }) {
                            Image(systemName: isSpeakerOn ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(isSpeakerOn ? Color(uiColor: .systemBackground) : Theme.textPrimary)
                                .frame(width: 56, height: 56)
                                .background(isSpeakerOn ? Theme.textPrimary : Theme.soft)
                                .clipShape(Circle())
                        }
                        Text("Altavoz")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                
                Spacer()
                
                // Botón de colgar (rojo)
                Button(action: {
                    timer?.invalidate()
                    dismiss()
                }) {
                    Image(systemName: "phone.down.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 72)
                        .background(Color.red)
                        .clipShape(Circle())
                        .shadow(color: .red.opacity(0.3), radius: 10)
                }
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            // Simular conexión de llamada tras 1.5s
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                callStatus = "Conectado (0:00)"
                timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                    callDuration += 1
                    let min = callDuration / 60
                    let sec = callDuration % 60
                    callStatus = String(format: "Conectado (%d:%02d)", min, sec)
                }
            }
        }
        .onDisappear {
            timer?.invalidate()
        }
    }
}
