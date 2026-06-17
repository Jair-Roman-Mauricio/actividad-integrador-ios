//  PANTALLA UIKIT: BusquedasViewController
//  Pantalla de Búsqueda Unificada en UIKit con UITableView conectado al Storyboard.
//

import UIKit
import CoreData
import SwiftUI

class BusquedasViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {

    // Outlets de Storyboard
    @IBOutlet weak var searchField: UITextField!
    @IBOutlet weak var tableView: UITableView!

    private var matchingProducts: [Product] = []
    private var matchingCustomers: [Customer] = []
    
    private var query = ""
    private let gradientLayer = CAGradientLayer()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.isNavigationBarHidden = false
        title = "Búsquedas"
        loadData()
    }
    
    private func setupUI() {
        // 1. Fondo Degradado Premium
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
        
        navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
        navigationController?.navigationBar.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.premiumTextPrimary]
        
        // 1. Search Field Glassmorphic
        searchField.placeholder = "Buscar productos, clientes o DNI..."
        searchField.borderStyle = .none
        searchField.backgroundColor = UIColor.premiumGlassBg
        searchField.layer.cornerRadius = 14
        searchField.layer.borderWidth = 1
        searchField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        searchField.textColor = UIColor.premiumTextPrimary
        searchField.autocapitalizationType = .none
        searchField.disableAutocorrectAndAssistant()
        searchField.delegate = self
        searchField.addTarget(self, action: #selector(searchTextChanged), for: .editingChanged)
        
        searchField.attributedPlaceholder = NSAttributedString(
            string: "Buscar productos, clientes o DNI...",
            attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
        )
        
        let searchPadding = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 44))
        let searchIcon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        searchIcon.tintColor = UIColor.premiumTextSecondary
        searchIcon.frame = CGRect(x: 12, y: 13, width: 18, height: 18)
        searchPadding.addSubview(searchIcon)
        searchField.leftView = searchPadding
        searchField.leftViewMode = .always
        
        // 2. TableView Setup
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = UIColor.premiumGlassBorder
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "SearchCell")
    }
    
    private func loadData() {
        let context = PersistenceController.shared.container.viewContext
        
        // Fetch products matching query
        let prodReq = NSFetchRequest<Product>(entityName: "Product")
        prodReq.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        if !query.isEmpty {
            prodReq.predicate = NSPredicate(format: "name CONTAINS[cd] %@", query)
        }
        
        // Fetch customers matching query
        let cliReq = NSFetchRequest<Customer>(entityName: "Customer")
        cliReq.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        if !query.isEmpty {
            cliReq.predicate = NSPredicate(format: "name CONTAINS[cd] %@ OR dni CONTAINS[cd] %@", query, query)
        }
        
        do {
            matchingProducts = try context.fetch(prodReq)
            matchingCustomers = try context.fetch(cliReq)
            tableView.reloadData()
        } catch {
            print("Error performing unified search: \(error)")
        }
    }
    
    @objc private func searchTextChanged() {
        query = searchField.text ?? ""
        loadData()
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    // MARK: - UITableViewDataSource & Delegate
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 2
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 0 ? matchingProducts.count : matchingCustomers.count
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if section == 0 {
            return matchingProducts.isEmpty ? nil : "Productos (\(matchingProducts.count))"
        } else {
            return matchingCustomers.isEmpty ? nil : "Clientes (\(matchingCustomers.count))"
        }
    }
    
    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        if let header = view as? UITableViewHeaderFooterView {
            header.textLabel?.textColor = UIColor.premiumTextPrimary
            header.textLabel?.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            header.contentView.backgroundColor = UIColor.premiumGlassBg
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SearchCell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        
        config.textProperties.color = UIColor.premiumTextPrimary
        config.secondaryTextProperties.color = UIColor.premiumTextSecondary
        
        if indexPath.section == 0 {
            let product = matchingProducts[indexPath.row]
            config.text = product.name ?? "Producto"
            config.secondaryText = "\(product.category ?? "") • \(currency(product.price)) • Stock: \(product.stock)"
            config.image = UIImage(systemName: product.imageSymbol ?? "shippingbox")
            config.imageProperties.tintColor = UIColor.premiumAccentCyan
        } else {
            let customer = matchingCustomers[indexPath.row]
            config.text = customer.name ?? "Cliente"
            config.secondaryText = "DNI: \(customer.dni ?? "") • \(customer.email ?? "")"
            config.image = UIImage(systemName: "person.crop.circle")
            config.imageProperties.tintColor = UIColor.premiumAccentPurple
        }
        
        cell.contentConfiguration = config
        cell.backgroundColor = UIColor.premiumGlassBg
        cell.textLabel?.textColor = UIColor.premiumTextPrimary
        
        let selBg = UIView()
        selBg.backgroundColor = UIColor.premiumGlassBorder
        cell.selectedBackgroundView = selBg
        
        return cell
    }
    
    // INTEGRACIÓN UIKIT -> SWIFTUI CON UIHOSTINGCONTROLLER (Detalle de Producto)
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        if indexPath.section == 0 {
            let product = matchingProducts[indexPath.row]
            self.performSegue(withIdentifier: "BusquedasToDetalleProducto", sender: product)
        } else {
            let customer = matchingCustomers[indexPath.row]
            self.performSegue(withIdentifier: "BusquedasToFormularioCliente", sender: customer)
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "BusquedasToDetalleProducto" {
            if let detailVC = segue.destination as? DetalleProductoViewController {
                detailVC.product = sender as? Product
            }
        } else if segue.identifier == "BusquedasToFormularioCliente" {
            if let formVC = segue.destination as? FormularioClienteViewController {
                formVC.customerToEdit = sender as? Customer
            }
        }
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            gradientLayer.colors = [
                UIColor.premiumDynamicStart.cgColor,
                UIColor.premiumDynamicEnd.cgColor
            ]
            searchField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
        }
    }
}
