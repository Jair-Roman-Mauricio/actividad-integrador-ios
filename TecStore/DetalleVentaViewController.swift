//
//  DetalleVentaViewController.swift
//  TecStore
//
//  Controlador UIKit que envuelve a DetalleVentaView (SwiftUI).
//

import UIKit
import SwiftUI
import CoreData

class DetalleVentaViewController: UIViewController {
    var sale: Sale!
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.setNavigationBarHidden(true, animated: animated)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.navigationController?.setNavigationBarHidden(false, animated: animated)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground
        
        guard sale != nil else {
            return
        }
        
        self.title = "Detalle de Venta"
        
        let context = PersistenceController.shared.container.viewContext
        let detailView = DetalleVentaView(sale: sale)
            .environment(\.managedObjectContext, context)
            
        let hostingController = UIHostingController(rootView: detailView)
        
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
