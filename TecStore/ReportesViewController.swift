//
//  ReportesViewController.swift
//  TecStore
//
//  Controlador UIKit que envuelve a ReportesView (SwiftUI).
//

import UIKit
import SwiftUI
import CoreData

class ReportesViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground
        self.title = "Reportes"
        
        let context = PersistenceController.shared.container.viewContext
        let reportesView = ReportesView()
            .environment(\.managedObjectContext, context)
        let hostingController = UIHostingController(rootView: reportesView)
        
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
