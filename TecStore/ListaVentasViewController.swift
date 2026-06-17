//
//  ListaVentasViewController.swift
//  TecStore
//
//  Controlador UIKit que envuelve a ListaVentasView (SwiftUI).
//

import UIKit
import SwiftUI
import CoreData

class ListaVentasViewController: UIViewController {
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.navigationController?.setNavigationBarHidden(false, animated: animated)
        self.navigationController?.navigationBar.barStyle = .black
        self.navigationController?.navigationBar.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.white]
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemBackground
        self.title = "Ventas"
        
        setupNavigationButton()
        
        let context = PersistenceController.shared.container.viewContext
        let listView = ListaVentasView(onSelectSale: { [weak self] sale in
            let detailVC = DetalleVentaViewController()
            detailVC.sale = sale
            self?.navigationController?.pushViewController(detailVC, animated: true)
        })
        .environment(\.managedObjectContext, context)
            
        let hostingController = UIHostingController(rootView: listView)
        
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
    
    private func setupNavigationButton() {
        let actionButtons = HeaderActionButtonsView(showEdit: false, showDelete: false, showRegister: true, registerIconName: "cart.badge.plus")
        actionButtons.onRegisterTapped = { [weak self] in self?.handleRegisterSale() }
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: actionButtons)
    }
    
    @objc private func handleRegisterSale() {
        let registroVC = RegistroVentaViewController()
        if let sheet = registroVC.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.selectedDetentIdentifier = .large
            sheet.prefersGrabberVisible = true
        }
        self.present(registroVC, animated: true, completion: nil)
    }
}
