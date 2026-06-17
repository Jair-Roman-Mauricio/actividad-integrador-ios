//
//  RegistroVentaViewController.swift
//  TecStore
//
//  Controlador UIKit que envuelve a RegistroVentaView (SwiftUI).
//

import UIKit
import SwiftUI
import CoreData

class RegistroVentaViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground
        self.title = "Nueva venta"
        
        let context = PersistenceController.shared.container.viewContext
        
        let prodReq = NSFetchRequest<Product>(entityName: "Product")
        let products = (try? context.fetch(prodReq)) ?? []
        
        let cliReq = NSFetchRequest<Customer>(entityName: "Customer")
        let customers = (try? context.fetch(cliReq)) ?? []
        
        let registroView = RegistroVentaView(products: products, customers: customers)
            .environment(\.managedObjectContext, context)
            
        let hostingController = UIHostingController(rootView: registroView)
        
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
