//
//  MapaViewController.swift
//  TecStore
//
//  Controlador UIKit que envuelve a MapaView (SwiftUI).
//

import UIKit
import SwiftUI
import CoreData

class MapaViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground
        self.title = "Mapa"
        
        let context = PersistenceController.shared.container.viewContext
        let mapView = MapaView()
            .environment(\.managedObjectContext, context)
            
        let hostingController = UIHostingController(rootView: mapView)
        
        addChild(hostingController)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hostingController.view)
        
        NSLayoutConstraint.activate([
            hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        hostingController.didMove(toParent: self)
    }
}
