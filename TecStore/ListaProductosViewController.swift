//  PANTALLA UIKIT: ListaProductosViewController
//  Listado de Productos en UIKit con UITableView conectado al Storyboard.
//

import UIKit
import SwiftUI
import CoreData

class ListaProductosViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {

    // Outlets de Storyboard
    @IBOutlet weak var searchField: UITextField!
    @IBOutlet weak var stockFilterButton: UIButton!
    @IBOutlet weak var categoryFilterButton: UIButton!
    @IBOutlet weak var tableView: UITableView!

    private var products: [Product] = []
    
    private var query = ""
    private var categoryFilter = "Todas"
    private var stockFilter = "Todos"
    
    private var categories = ["Todas", "Laptops", "Smartphones", "Tablets", "Accesorios", "Monitores", "Componentes"]
    private let gradientLayer = CAGradientLayer()
    
    // Custom Dropdown UI Properties
    private var customDropdownView: UIView?
    private var dropdownOverlay: UIView?
    private var stockTableView: UITableView?
    private var categoryTableView: UITableView?
    private var categorySearchBar: UITextField?
    
    private let stockOptions = ["Todos", "Disponible", "Bajo"]
    private var filteredCategories: [String] = []
    
    // State properties for Edit and Delete Modes
    private var isEditModeEnabled = false
    private var isDeleteModeEnabled = false
    private var editingProductID: UUID?
    private var selectedProductIDsForDeletion = Set<UUID>()
    
    // Header Buttons
    private var actionButtons: HeaderActionButtonsView!

    // Custom Bottom Action Bar for Modes
    private let contextualActionBar = UIView()
    private let contextualTitleLabel = UILabel()
    private let contextualSubtitleLabel = UILabel()
    private let contextualPrimaryButton = UIButton(type: .custom)
    private let contextualSecondaryButton = UIButton(type: .custom)

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        NotificationCenter.default.addObserver(self, selector: #selector(handleProductSaved(_:)), name: NSNotification.Name("ProductSavedNotification"), object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    @objc private func handleProductSaved(_ notification: Notification) {
        loadData()
        
        guard let userInfo = notification.userInfo,
              let productID = userInfo["productID"] as? UUID else { return }
              
        // Find index of product
        guard let index = products.firstIndex(where: { $0.id == productID }) else { return }
        
        let indexPath = IndexPath(row: index, section: 0)
        
        // Scroll smoothly to the product row
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self else { return }
            self.tableView.scrollToRow(at: indexPath, at: .middle, animated: true)
            
            // Perform high-end highlight animation on the cell
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                if let cell = self.tableView.cellForRow(at: indexPath) as? ProductCell {
                    cell.animateHighlight()
                }
            }
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.isNavigationBarHidden = false
        title = "Productos"
        loadFilterCategories()
        loadData()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        if PurchaseFlowManager.shared.shouldReopenPurchaseForm {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.navigationController?.popViewController(animated: true)
            }
            return
        }
        
        if PurchaseFlowManager.shared.isCreatingProductForPurchase {
            PurchaseFlowManager.shared.isCreatingProductForPurchase = false
            PurchaseFlowManager.shared.wasProductSubflowTriggered = true
            self.performSegue(withIdentifier: "ListaProductosToFormularioProducto", sender: nil)
            return
        }
        
        if PurchaseFlowManager.shared.wasProductSubflowTriggered {
            PurchaseFlowManager.shared.clear()
        }
    }
    
    private func loadFilterCategories() {
        let defaultCategories = ["Todas", "Laptops", "Smartphones", "Tablets", "Accesorios", "Monitores", "Componentes"]
        if let saved = UserDefaults.standard.stringArray(forKey: "custom_product_categories") {
            var unique = defaultCategories
            for cat in saved {
                if !unique.contains(cat) && cat != "Todas" {
                    unique.append(cat)
                }
            }
            self.categories = unique
        } else {
            self.categories = defaultCategories
        }
        
        // Re-setup category filter menu since the list of categories changed
        if categoryFilterButton != nil {
            updateCategoryFilter(categoryFilter)
        }
    }
    
    private func setupUI() {
        // Background gradient
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        gradientLayer.frame = view.bounds
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
        
        navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
        navigationController?.navigationBar.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.premiumTextPrimary]
        
        // Header Action Buttons
        actionButtons = HeaderActionButtonsView(showEdit: true, showDelete: true, showRegister: true, registerIconName: "plus")
        actionButtons.onEditTapped = { [weak self] in self?.handleEditButtonTap() }
        actionButtons.onDeleteTapped = { [weak self] in self?.handleTrashButtonTap() }
        actionButtons.onRegisterTapped = { [weak self] in self?.handleAddProduct() }
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: actionButtons)
        
        updateHeaderButtonsState()
        
        // 1. Search Field
        searchField.placeholder = "Buscar producto por nombre..."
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
            string: "Buscar producto por nombre...",
            attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
        )
        
        // Left search icon
        let searchPadding = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 44))
        let searchIcon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        searchIcon.tintColor = UIColor.premiumTextSecondary
        searchIcon.frame = CGRect(x: 12, y: 13, width: 18, height: 18)
        searchPadding.addSubview(searchIcon)
        searchField.leftView = searchPadding
        searchField.leftViewMode = .always
        
        // 2. Filters Setup (Translucent Liquid Crystal Dropdowns)
        stockFilterButton.showsMenuAsPrimaryAction = false
        stockFilterButton.addTarget(self, action: #selector(handleStockFilterTap), for: .touchUpInside)
        updateStockFilter("Todos")
        
        categoryFilterButton.showsMenuAsPrimaryAction = false
        categoryFilterButton.addTarget(self, action: #selector(handleCategoryFilterTap), for: .touchUpInside)
        updateCategoryFilter("Todas")
        
        // 3. UITableView Setup
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = 140
        tableView.register(ProductCell.self, forCellReuseIdentifier: "ProductCell")
        
        setupContextualActionBar()
    }
    
    private func setupContextualActionBar() {
        contextualActionBar.translatesAutoresizingMaskIntoConstraints = false
        contextualActionBar.backgroundColor = UIColor { traits in traits.userInterfaceStyle == .dark ? UIColor(white: 0.1, alpha: 0.95) : UIColor(white: 0.95, alpha: 0.95) }
        contextualActionBar.layer.cornerRadius = 32
        contextualActionBar.layer.borderWidth = 1
        contextualActionBar.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        // Shadow matching floating tab bar
        contextualActionBar.layer.shadowColor = UIColor.black.cgColor
        contextualActionBar.layer.shadowOffset = CGSize(width: 0, height: 8)
        contextualActionBar.layer.shadowRadius = 12
        contextualActionBar.layer.shadowOpacity = 0.4
        
        view.addSubview(contextualActionBar)
        
        // Initial state: hidden and translated down
        contextualActionBar.alpha = 0.0
        contextualActionBar.isHidden = true
        contextualActionBar.transform = CGAffineTransform(translationX: 0, y: 120)
        
        // Safe bottom constraint is identical to Tab Bar: bottom -16, leading 24, trailing -24, height 64
        NSLayoutConstraint.activate([
            contextualActionBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            contextualActionBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            contextualActionBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            contextualActionBar.heightAnchor.constraint(equalToConstant: 64)
        ])
        
        // Info Stack (Title & Subtitle) on the left
        let infoStack = UIStackView()
        infoStack.translatesAutoresizingMaskIntoConstraints = false
        infoStack.axis = .vertical
        infoStack.spacing = 2
        infoStack.alignment = .leading
        contextualActionBar.addSubview(infoStack)
        
        contextualTitleLabel.textColor = UIColor.premiumTextPrimary
        contextualTitleLabel.font = UIFont.systemFont(ofSize: 13, weight: .bold)
        infoStack.addArrangedSubview(contextualTitleLabel)
        
        contextualSubtitleLabel.textColor = UIColor.premiumTextSecondary
        contextualSubtitleLabel.font = UIFont.systemFont(ofSize: 10, weight: .medium)
        infoStack.addArrangedSubview(contextualSubtitleLabel)
        
        // Buttons Stack on the right
        let buttonsStack = UIStackView()
        buttonsStack.translatesAutoresizingMaskIntoConstraints = false
        buttonsStack.axis = .horizontal
        buttonsStack.spacing = 8
        buttonsStack.alignment = .center
        buttonsStack.distribution = .fill
        contextualActionBar.addSubview(buttonsStack)
        
        // Secondary Button (e.g. Cancelar)
        contextualSecondaryButton.translatesAutoresizingMaskIntoConstraints = false
        var secConfig = UIButton.Configuration.plain()
        secConfig.title = "Cancelar"
        secConfig.baseForegroundColor = .white
        secConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
            return outgoing
        }
        secConfig.background.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        secConfig.background.cornerRadius = 18
        secConfig.background.strokeColor = UIColor.white.withAlphaComponent(0.12)
        secConfig.background.strokeWidth = 1
        secConfig.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        contextualSecondaryButton.configuration = secConfig
        contextualSecondaryButton.addTarget(self, action: #selector(handleContextualSecondaryTap), for: .touchUpInside)
        
        // Primary Button (e.g. Eliminar or Finalizar)
        contextualPrimaryButton.translatesAutoresizingMaskIntoConstraints = false
        var priConfig = UIButton.Configuration.filled()
        priConfig.title = "Eliminar"
        priConfig.baseForegroundColor = .white
        priConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 12, weight: .bold)
            return outgoing
        }
        priConfig.background.cornerRadius = 18
        priConfig.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        contextualPrimaryButton.configuration = priConfig
        contextualPrimaryButton.addTarget(self, action: #selector(handleContextualPrimaryTap), for: .touchUpInside)
        
        contextualTitleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        contextualSubtitleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        contextualSecondaryButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        contextualSecondaryButton.setContentHuggingPriority(.required, for: .horizontal)
        
        contextualPrimaryButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        contextualPrimaryButton.setContentHuggingPriority(.required, for: .horizontal)
        
        buttonsStack.addArrangedSubview(contextualSecondaryButton)
        buttonsStack.addArrangedSubview(contextualPrimaryButton)
        
        NSLayoutConstraint.activate([
            infoStack.leadingAnchor.constraint(equalTo: contextualActionBar.leadingAnchor, constant: 20),
            infoStack.centerYAnchor.constraint(equalTo: contextualActionBar.centerYAnchor),
            infoStack.trailingAnchor.constraint(lessThanOrEqualTo: buttonsStack.leadingAnchor, constant: -12),
            
            buttonsStack.trailingAnchor.constraint(equalTo: contextualActionBar.trailingAnchor, constant: -16),
            buttonsStack.centerYAnchor.constraint(equalTo: contextualActionBar.centerYAnchor),
            
            contextualSecondaryButton.heightAnchor.constraint(equalToConstant: 36),
            contextualPrimaryButton.heightAnchor.constraint(equalToConstant: 36)
        ])
    }
    
    @objc private func handleContextualPrimaryTap() {
        if isEditModeEnabled {
            // Exit Edit Mode
            handleEditButtonTap()
        } else if isDeleteModeEnabled {
            // Confirm deletion
            if !selectedProductIDsForDeletion.isEmpty {
                showDeleteConfirmationAlert()
            }
        }
    }
    
    @objc private func handleContextualSecondaryTap() {
        if isDeleteModeEnabled {
            // Cancel Delete Mode
            cancelDeleteMode()
        }
    }
    
    private func cancelDeleteMode() {
        isDeleteModeEnabled = false
        selectedProductIDsForDeletion.removeAll()
        tableView.reloadData()
        updateHeaderButtonsState()
    }
    
    private func updateModeActionBar() {
        let isModeActive = isEditModeEnabled || isDeleteModeEnabled
        
        if isEditModeEnabled {
            // Edit Mode Setup
            contextualActionBar.layer.borderColor = UIColor.premiumAccentCyan.cgColor
            contextualActionBar.layer.shadowColor = UIColor.premiumAccentCyan.cgColor
            contextualActionBar.layer.shadowOpacity = 0.5
            contextualActionBar.layer.shadowRadius = 16
            
            contextualTitleLabel.text = "Modo Edición Activo"
            contextualTitleLabel.textColor = UIColor.premiumAccentCyan
            contextualSubtitleLabel.text = "Toca un producto para modificarlo"
            
            contextualSecondaryButton.isHidden = true
            
            var priConfig = contextualPrimaryButton.configuration ?? UIButton.Configuration.filled()
            priConfig.title = "Finalizar"
            priConfig.baseBackgroundColor = UIColor.premiumAccentCyan
            priConfig.baseForegroundColor = .black
            contextualPrimaryButton.configuration = priConfig
            contextualPrimaryButton.isEnabled = true
            contextualPrimaryButton.alpha = 1.0
            
        } else if isDeleteModeEnabled {
            // Delete Mode Setup
            contextualActionBar.layer.borderColor = UIColor.premiumAccentRed.cgColor
            contextualActionBar.layer.shadowColor = UIColor.premiumAccentRed.cgColor
            contextualActionBar.layer.shadowOpacity = 0.5
            contextualActionBar.layer.shadowRadius = 16
            
            contextualTitleLabel.text = "Modo Eliminación"
            contextualTitleLabel.textColor = UIColor.premiumAccentRed
            
            let count = selectedProductIDsForDeletion.count
            if count == 0 {
                contextualSubtitleLabel.text = "Ningún producto seleccionado"
            } else {
                contextualSubtitleLabel.text = "\(count) \(count == 1 ? "producto seleccionado" : "productos seleccionados")"
            }
            
            contextualSecondaryButton.isHidden = false
            
            var priConfig = contextualPrimaryButton.configuration ?? UIButton.Configuration.filled()
            priConfig.title = count == 0 ? "Eliminar" : "Eliminar (\(count))"
            priConfig.baseBackgroundColor = UIColor.premiumAccentRed
            priConfig.baseForegroundColor = .white
            contextualPrimaryButton.configuration = priConfig
            contextualPrimaryButton.isEnabled = true
            contextualPrimaryButton.alpha = count == 0 ? 0.45 : 1.0
        }
        
        // Transition Animation for the bar
        if isModeActive {
            if contextualActionBar.isHidden {
                contextualActionBar.isHidden = false
                // Hide main Tab Bar
                TabBarManager.shared.hideTabBar(animated: true)
                
                // Add bottom inset to tableView so content is not covered
                tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 90, right: 0)
                tableView.scrollIndicatorInsets = UIEdgeInsets(top: 0, left: 0, bottom: 90, right: 0)
                
                UIView.animate(withDuration: 0.35, delay: 0.0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: .curveEaseInOut, animations: {
                    self.contextualActionBar.alpha = 1.0
                    self.contextualActionBar.transform = .identity
                }, completion: nil)
            } else {
                // Just update layout/values (like the deletion counter)
                UIView.animate(withDuration: 0.25, animations: {
                    self.contextualActionBar.layoutIfNeeded()
                })
            }
        } else {
            if !contextualActionBar.isHidden {
                // Show main Tab Bar
                TabBarManager.shared.showTabBar(animated: true)
                
                // Reset bottom inset of tableView
                tableView.contentInset = .zero
                tableView.scrollIndicatorInsets = .zero
                
                UIView.animate(withDuration: 0.25, delay: 0.0, options: .curveEaseIn, animations: {
                    self.contextualActionBar.alpha = 0.0
                    self.contextualActionBar.transform = CGAffineTransform(translationX: 0, y: 120)
                }) { _ in
                    self.contextualActionBar.isHidden = true
                }
            }
        }
    }
    
    // MARK: - Data Source
    
    private func loadData() {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Product>(entityName: "Product")
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            let all = try context.fetch(request)
            products = all.filter { product in
                let matchesQuery = query.isEmpty || (product.name ?? "").localizedCaseInsensitiveContains(query)
                let matchesCategory = categoryFilter == "Todas" || product.category == categoryFilter
                let matchesStock: Bool
                if stockFilter == "Bajo" {
                    matchesStock = product.stock <= 5
                } else if stockFilter == "Disponible" {
                    matchesStock = product.stock > 5
                } else {
                    matchesStock = true
                }
                return matchesQuery && matchesCategory && matchesStock
            }
            tableView.reloadData()
        } catch {
            print("Error loading products: \(error)")
        }
    }
    
    // MARK: - Actions
    
    @objc private func searchTextChanged() {
        query = searchField.text ?? ""
        loadData()
    }
    
    private func updateStockFilter(_ filter: String) {
        stockFilter = filter
        
        var config = UIButton.Configuration.plain()
        config.title = "Stock: \(filter) ▼"
        config.baseForegroundColor = UIColor.premiumTextPrimary
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            return outgoing
        }
        config.background.backgroundColor = UIColor.premiumGlassBg
        config.background.cornerRadius = 10
        config.background.strokeColor = UIColor.premiumGlassBorder
        config.background.strokeWidth = 1
        stockFilterButton.configuration = config
        
        loadData()
    }
    
    private func updateCategoryFilter(_ filter: String) {
        categoryFilter = filter
        
        var config = UIButton.Configuration.plain()
        config.title = "Categoría: \(filter) ▼"
        config.baseForegroundColor = UIColor.premiumTextPrimary
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            return outgoing
        }
        config.background.backgroundColor = UIColor.premiumGlassBg
        config.background.cornerRadius = 10
        config.background.strokeColor = UIColor.premiumGlassBorder
        config.background.strokeWidth = 1
        categoryFilterButton.configuration = config
        
        loadData()
    }
    
    @objc private func handleAddProduct() {
        self.performSegue(withIdentifier: "ListaProductosToFormularioProducto", sender: nil)
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    // MARK: - UITableViewDataSource & Delegate
    
    // MARK: - UITableViewDataSource & Delegate
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView === self.tableView {
            return products.count
        } else if tableView === self.stockTableView {
            return stockOptions.count
        } else if tableView === self.categoryTableView {
            return filteredCategories.count
        }
        return 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView === self.tableView {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "ProductCell", for: indexPath) as? ProductCell else {
                return UITableViewCell()
            }
            let product = products[indexPath.row]
            let isEditing = isEditModeEnabled && (product.id == editingProductID)
            let isSelectedForDeletion = isDeleteModeEnabled && (product.id != nil && selectedProductIDsForDeletion.contains(product.id!))
            cell.configure(
                with: product,
                isEditMode: isEditModeEnabled,
                isEditing: isEditing,
                isDeleteMode: isDeleteModeEnabled,
                isSelectedForDeletion: isSelectedForDeletion
            )
            return cell
        } else if tableView === self.stockTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "FilterItemCell", for: indexPath)
            let option = stockOptions[indexPath.row]
            cell.textLabel?.text = option
            cell.textLabel?.textColor = UIColor.premiumTextPrimary
            cell.textLabel?.font = UIFont.systemFont(ofSize: 14, weight: option == stockFilter ? .bold : .regular)
            cell.backgroundColor = .clear
            
            let selectedBg = UIView()
            selectedBg.backgroundColor = UIColor { traits in
                return traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.08) : UIColor.black.withAlphaComponent(0.05)
            }
            cell.selectedBackgroundView = selectedBg
            
            if option == stockFilter {
                cell.accessoryType = .checkmark
                cell.tintColor = UIColor.premiumAccentCyan
            } else {
                cell.accessoryType = .none
            }
            return cell
        } else if tableView === self.categoryTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "FilterItemCell", for: indexPath)
            let cat = filteredCategories[indexPath.row]
            cell.textLabel?.text = cat
            cell.textLabel?.textColor = UIColor.premiumTextPrimary
            cell.textLabel?.font = UIFont.systemFont(ofSize: 14, weight: cat == categoryFilter ? .bold : .regular)
            cell.backgroundColor = .clear
            
            let selectedBg = UIView()
            selectedBg.backgroundColor = UIColor { traits in
                return traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.08) : UIColor.black.withAlphaComponent(0.05)
            }
            cell.selectedBackgroundView = selectedBg
            
            if cat == categoryFilter {
                cell.accessoryType = .checkmark
                cell.tintColor = UIColor.premiumAccentCyan
            } else {
                cell.accessoryType = .none
            }
            return cell
        }
        return UITableViewCell()
    }
    
    // INTEGRACIÓN UIKIT -> SWIFTUI CON UIHOSTINGCONTROLLER (Detalle de Producto)
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if tableView === self.tableView {
            let product = products[indexPath.row]
            if isEditModeEnabled {
                // Modo Edición: Resaltar en celeste/cian y abrir formulario como Bottom Sheet
                editingProductID = product.id
                tableView.reloadData()
                
                let storyboard = UIStoryboard(name: "Main", bundle: nil)
                if let formVC = storyboard.instantiateViewController(withIdentifier: "FormularioProductoViewController") as? FormularioProductoViewController {
                    formVC.productToEdit = product
                    if let sheet = formVC.sheetPresentationController {
                        sheet.detents = [.medium(), .large()]
                        sheet.selectedDetentIdentifier = .large
                        sheet.prefersGrabberVisible = true
                    }
                    self.present(formVC, animated: true, completion: nil)
                }
            } else if isDeleteModeEnabled {
                // Modo Eliminación: Alternar selección con borde rojo
                guard let id = product.id else { return }
                if selectedProductIDsForDeletion.contains(id) {
                    selectedProductIDsForDeletion.remove(id)
                } else {
                    selectedProductIDsForDeletion.insert(id)
                }
                tableView.reloadRows(at: [indexPath], with: .none)
                updateModeActionBar()
            } else {
                // Normal Mode: Detalle de Producto
                self.performSegue(withIdentifier: "ListaProductosToDetalleProducto", sender: product)
            }
        } else if tableView === self.stockTableView {
            let option = stockOptions[indexPath.row]
            updateStockFilter(option)
            dismissDropdown()
        } else if tableView === self.categoryTableView {
            let cat = filteredCategories[indexPath.row]
            updateCategoryFilter(cat)
            dismissDropdown()
        }
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard tableView === self.tableView else { return nil }
        let product = products[indexPath.row]
        
        let deleteAction = UIContextualAction(style: .destructive, title: "Eliminar") { [weak self] (_, _, completion) in
            let context = PersistenceController.shared.container.viewContext
            context.delete(product)
            try? context.save()
            self?.loadData()
            completion(true)
        }
        deleteAction.image = UIImage(systemName: "trash")
        
        let editAction = UIContextualAction(style: .normal, title: "Editar") { [weak self] (_, _, completion) in
            self?.performSegue(withIdentifier: "ListaProductosToFormularioProducto", sender: product)
            completion(true)
        }
        editAction.backgroundColor = UIColor(red: 0.02, green: 0.32, blue: 0.65, alpha: 1.0)
        editAction.image = UIImage(systemName: "pencil")
        
        return UISwipeActionsConfiguration(actions: [deleteAction, editAction])
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ListaProductosToFormularioProducto" {
            if let formVC = segue.destination as? FormularioProductoViewController {
                formVC.productToEdit = sender as? Product
                if let sheet = formVC.sheetPresentationController {
                    sheet.detents = [.medium(), .large()]
                    sheet.selectedDetentIdentifier = .large
                    sheet.prefersGrabberVisible = true
                }
            }
        } else if segue.identifier == "ListaProductosToDetalleProducto" {
            if let detailVC = segue.destination as? DetalleProductoViewController {
                detailVC.product = sender as? Product
            }
        }
    }
    
    // MARK: - Custom Sliding Bottom Sheets
    
    @objc private func handleStockFilterTap() {
        showStockFilterBottomSheet()
    }
    
    @objc private func handleCategoryFilterTap() {
        showCategoryFilterBottomSheet()
    }
    
    // MARK: - Edit and Delete Mode Actions
    
    @objc private func handleEditButtonTap() {
        if isEditModeEnabled {
            // Toggle off edit mode
            isEditModeEnabled = false
            editingProductID = nil
            tableView.reloadData()
        } else {
            // Toggle on edit mode
            isEditModeEnabled = true
            isDeleteModeEnabled = false
            selectedProductIDsForDeletion.removeAll()
            tableView.reloadData()
        }
        updateHeaderButtonsState()
    }
    
    @objc private func handleTrashButtonTap() {
        if isDeleteModeEnabled {
            if !selectedProductIDsForDeletion.isEmpty {
                showDeleteConfirmationAlert()
            } else {
                // Toggle off delete mode
                isDeleteModeEnabled = false
                tableView.reloadData()
                updateHeaderButtonsState()
            }
        } else {
            // Toggle on delete mode
            isDeleteModeEnabled = true
            isEditModeEnabled = false
            editingProductID = nil
            selectedProductIDsForDeletion.removeAll()
            tableView.reloadData()
            updateHeaderButtonsState()
        }
    }
    
    private func updateHeaderButtonsState() {
        actionButtons.setEditModeActive(isEditModeEnabled)
        actionButtons.setDeleteModeActive(isDeleteModeEnabled)
        updateModeActionBar()
    }
    
    private func showDeleteConfirmationAlert() {
        let count = selectedProductIDsForDeletion.count
        let alert = UIAlertController(
            title: "Confirmar eliminación",
            message: "¿Estás seguro de que deseas eliminar \(count) \(count == 1 ? "producto" : "productos")?",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { [weak self] _ in
            self?.performDeleteSelectedProducts()
        })
        
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func performDeleteSelectedProducts() {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Product>(entityName: "Product")
        
        do {
            let allProducts = try context.fetch(request)
            for product in allProducts {
                if let id = product.id, selectedProductIDsForDeletion.contains(id) {
                    context.delete(product)
                }
            }
            try context.save()
            
            // Clear selection and exit mode
            selectedProductIDsForDeletion.removeAll()
            isDeleteModeEnabled = false
            updateHeaderButtonsState()
            loadData()
            
            let successAlert = UIAlertController(title: "Éxito", message: "Productos eliminados correctamente.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default))
            present(successAlert, animated: true)
        } catch {
            print("Error deleting products: \(error)")
        }
    }
    
    private func showStockFilterBottomSheet() {
        if customDropdownView != nil {
            dismissDropdown()
            return
        }
        
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = .clear
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissDropdown))
        overlay.addGestureRecognizer(tapGesture)
        view.addSubview(overlay)
        self.dropdownOverlay = overlay
        
        let dropdown = UIView()
        dropdown.backgroundColor = UIColor { traits in
            return traits.userInterfaceStyle == .dark ? UIColor(red: 0.10, green: 0.07, blue: 0.16, alpha: 0.98) : UIColor(red: 0.95, green: 0.96, blue: 0.98, alpha: 0.98)
        }
        dropdown.layer.cornerRadius = 24
        dropdown.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        dropdown.clipsToBounds = true
        dropdown.layer.shadowColor = UIColor.black.cgColor
        dropdown.layer.shadowOffset = CGSize(width: 0, height: -4)
        dropdown.layer.shadowRadius = 16
        dropdown.layer.shadowOpacity = 0.3
        dropdown.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(dropdown)
        self.customDropdownView = dropdown
        
        let titleLabel = UILabel()
        titleLabel.text = "Filtrar por Stock"
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        dropdown.addSubview(titleLabel)
        
        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeButton.tintColor = UIColor.premiumTextSecondary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(dismissDropdown), for: .touchUpInside)
        dropdown.addSubview(closeButton)
        
        let tableView = UITableView()
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = UIColor.premiumGlassBorder
        tableView.rowHeight = 46
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "FilterItemCell")
        dropdown.addSubview(tableView)
        self.stockTableView = tableView
        
        NSLayoutConstraint.activate([
            dropdown.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dropdown.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dropdown.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dropdown.heightAnchor.constraint(equalToConstant: 240),
            
            titleLabel.topAnchor.constraint(equalTo: dropdown.topAnchor, constant: 16),
            titleLabel.centerXAnchor.constraint(equalTo: dropdown.centerXAnchor),
            
            closeButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            closeButton.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor, constant: -16),
            closeButton.widthAnchor.constraint(equalToConstant: 28),
            closeButton.heightAnchor.constraint(equalToConstant: 28),
            
            tableView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 14),
            tableView.bottomAnchor.constraint(equalTo: dropdown.bottomAnchor, constant: -16),
            tableView.leadingAnchor.constraint(equalTo: dropdown.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor)
        ])
        
        view.layoutIfNeeded()
        
        dropdown.transform = CGAffineTransform(translationX: 0, y: view.frame.height)
        overlay.backgroundColor = .clear
        
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut, animations: {
            dropdown.transform = .identity
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        })
        
        TabBarManager.shared.hideTabBar(animated: true)
    }
    
    private func showCategoryFilterBottomSheet() {
        if customDropdownView != nil {
            dismissDropdown()
            return
        }
        
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = .clear
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissDropdown))
        overlay.addGestureRecognizer(tapGesture)
        view.addSubview(overlay)
        self.dropdownOverlay = overlay
        
        let dropdown = UIView()
        dropdown.backgroundColor = UIColor { traits in
            return traits.userInterfaceStyle == .dark ? UIColor(red: 0.10, green: 0.07, blue: 0.16, alpha: 0.98) : UIColor(red: 0.95, green: 0.96, blue: 0.98, alpha: 0.98)
        }
        dropdown.layer.cornerRadius = 24
        dropdown.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        dropdown.clipsToBounds = true
        dropdown.layer.shadowColor = UIColor.black.cgColor
        dropdown.layer.shadowOffset = CGSize(width: 0, height: -4)
        dropdown.layer.shadowRadius = 16
        dropdown.layer.shadowOpacity = 0.3
        dropdown.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(dropdown)
        self.customDropdownView = dropdown
        
        let titleLabel = UILabel()
        titleLabel.text = "Filtrar por Categoría"
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        dropdown.addSubview(titleLabel)
        
        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeButton.tintColor = UIColor.premiumTextSecondary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(dismissDropdown), for: .touchUpInside)
        dropdown.addSubview(closeButton)
        
        let searchBar = UITextField()
        searchBar.textColor = UIColor.premiumTextPrimary
        searchBar.backgroundColor = UIColor { traits in
            return traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.06) : UIColor.black.withAlphaComponent(0.04)
        }
        searchBar.layer.cornerRadius = 10
        searchBar.layer.borderWidth = 1
        searchBar.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        searchBar.font = UIFont.systemFont(ofSize: 13)
        searchBar.disableAutocorrectAndAssistant()
        searchBar.autocapitalizationType = .none
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        searchBar.attributedPlaceholder = NSAttributedString(
            string: "Buscar categoría...",
            attributes: [.foregroundColor: UIColor.premiumTextSecondary]
        )
        
        let searchIconContainer = UIView(frame: CGRect(x: 0, y: 0, width: 30, height: 36))
        let searchIcon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        searchIcon.tintColor = UIColor.premiumTextSecondary
        searchIcon.frame = CGRect(x: 8, y: 11, width: 14, height: 14)
        searchIconContainer.addSubview(searchIcon)
        searchBar.leftView = searchIconContainer
        searchBar.leftViewMode = .always
        
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 8, height: 36))
        searchBar.rightView = paddingView
        searchBar.rightViewMode = .always
        
        searchBar.addTarget(self, action: #selector(categorySearchChanged(_:)), for: .editingChanged)
        dropdown.addSubview(searchBar)
        self.categorySearchBar = searchBar
        
        let tableView = UITableView()
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = UIColor.premiumGlassBorder
        tableView.rowHeight = 46
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "FilterItemCell")
        dropdown.addSubview(tableView)
        self.categoryTableView = tableView
        
        filteredCategories = categories
        
        NSLayoutConstraint.activate([
            dropdown.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dropdown.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dropdown.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dropdown.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.55),
            
            titleLabel.topAnchor.constraint(equalTo: dropdown.topAnchor, constant: 16),
            titleLabel.centerXAnchor.constraint(equalTo: dropdown.centerXAnchor),
            
            closeButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            closeButton.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor, constant: -16),
            closeButton.widthAnchor.constraint(equalToConstant: 28),
            closeButton.heightAnchor.constraint(equalToConstant: 28),
            
            searchBar.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 14),
            searchBar.leadingAnchor.constraint(equalTo: dropdown.leadingAnchor, constant: 16),
            searchBar.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor, constant: -16),
            searchBar.heightAnchor.constraint(equalToConstant: 38),
            
            tableView.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 10),
            tableView.bottomAnchor.constraint(equalTo: dropdown.bottomAnchor, constant: -16),
            tableView.leadingAnchor.constraint(equalTo: dropdown.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor)
        ])
        
        view.layoutIfNeeded()
        
        dropdown.transform = CGAffineTransform(translationX: 0, y: view.frame.height)
        overlay.backgroundColor = .clear
        
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut, animations: {
            dropdown.transform = .identity
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        })
        
        TabBarManager.shared.hideTabBar(animated: true)
        
        searchBar.becomeFirstResponder()
    }
    
    @objc private func dismissDropdown() {
        guard let dropdown = customDropdownView, let overlay = dropdownOverlay else { return }
        categorySearchBar?.resignFirstResponder()
        UIView.animate(withDuration: 0.25, delay: 0, options: .curveEaseIn, animations: {
            dropdown.transform = CGAffineTransform(translationX: 0, y: self.view.frame.height)
            overlay.backgroundColor = .clear
        }) { _ in
            overlay.removeFromSuperview()
            dropdown.removeFromSuperview()
            self.customDropdownView = nil
            self.dropdownOverlay = nil
            self.stockTableView = nil
            self.categoryTableView = nil
            self.categorySearchBar = nil
        }
        
        TabBarManager.shared.showTabBar(animated: true)
    }
    
    @objc private func categorySearchChanged(_ textField: UITextField) {
        let queryStr = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if queryStr.isEmpty {
            filteredCategories = categories
        } else {
            filteredCategories = categories.filter { $0.localizedCaseInsensitiveContains(queryStr) }
        }
        categoryTableView?.reloadData()
    }
    
    private func getDocumentsDirectory() -> URL {
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            gradientLayer.colors = [
                UIColor.premiumDynamicStart.cgColor,
                UIColor.premiumDynamicEnd.cgColor
            ]
            searchField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            contextualActionBar.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
            tableView.reloadData()
            updateStockFilter(stockFilter)
            updateCategoryFilter(categoryFilter)
        }
    }
}

// MARK: - Custom ProductCell for List
class ProductCell: UITableViewCell {
    let cardView = UIView()
    let productImageView = UIImageView()
    let nameLabel = UILabel()
    let descLabel = UILabel()
    let categoryLabel = UILabel()
    
    let rightStack = UIStackView()
    let statusBadgeLabel = UILabel()
    
    let priceCapsule = UIView()
    let priceLabel = UILabel()
    
    let stockCapsule = UIView()
    let stockLabel = UILabel()
    
    // Checkbox and Edit Indicator for UX
    let selectionCheckbox = UIImageView()
    let editIndicator = UIImageView()
    private var imageLeadingConstraint: NSLayoutConstraint?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        UIView.animate(withDuration: 0.15) {
            self.cardView.alpha = highlighted ? 0.7 : 1.0
            self.cardView.transform = highlighted ? CGAffineTransform(scaleX: 0.98, y: 0.98) : .identity
        }
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        UIView.animate(withDuration: 0.15) {
            self.cardView.alpha = selected ? 0.7 : 1.0
            self.cardView.transform = selected ? CGAffineTransform(scaleX: 0.98, y: 0.98) : .identity
        }
    }
    
    private func setupUI() {
        backgroundColor = .clear
        selectionStyle = .none
        
        // Card Container
        cardView.backgroundColor = UIColor.premiumGlassBg
        cardView.layer.cornerRadius = 20
        cardView.layer.borderWidth = 1
        cardView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.clipsToBounds = true
        contentView.addSubview(cardView)
        
        // Selection Checkbox (red circular checkmark)
        selectionCheckbox.translatesAutoresizingMaskIntoConstraints = false
        selectionCheckbox.contentMode = .scaleAspectFit
        selectionCheckbox.clipsToBounds = true
        selectionCheckbox.alpha = 0.0
        selectionCheckbox.isHidden = true
        cardView.addSubview(selectionCheckbox)
        
        // Edit Indicator (pencil circle icon)
        editIndicator.translatesAutoresizingMaskIntoConstraints = false
        editIndicator.contentMode = .scaleAspectFit
        editIndicator.image = UIImage(systemName: "pencil.circle.fill")
        editIndicator.clipsToBounds = true
        editIndicator.alpha = 0.0
        editIndicator.isHidden = true
        cardView.addSubview(editIndicator)
        
        // 1. Image View on the Left (occupies entire height)
        productImageView.translatesAutoresizingMaskIntoConstraints = false
        productImageView.contentMode = .scaleAspectFill
        productImageView.tintColor = UIColor.premiumTextPrimary
        productImageView.clipsToBounds = true
        productImageView.backgroundColor = UIColor.premiumSoft
        cardView.addSubview(productImageView)
        
        // 2. Right side vertical stack of 3 pills (Estado, Precio, Stock)
        rightStack.axis = .vertical
        rightStack.spacing = 6
        rightStack.alignment = .trailing
        rightStack.distribution = .fillEqually
        rightStack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(rightStack)
        
        // Pill 1: Estado (Badge Label)
        statusBadgeLabel.translatesAutoresizingMaskIntoConstraints = false
        statusBadgeLabel.font = UIFont.systemFont(ofSize: 9, weight: .bold)
        statusBadgeLabel.textColor = .white
        statusBadgeLabel.textAlignment = .center
        statusBadgeLabel.layer.cornerRadius = 12
        statusBadgeLabel.clipsToBounds = true
        rightStack.addArrangedSubview(statusBadgeLabel)
        
        // Pill 2: Precio (Price Capsule)
        priceCapsule.backgroundColor = UIColor.premiumAccentGreen.withAlphaComponent(0.12)
        priceCapsule.layer.cornerRadius = 12
        priceCapsule.layer.borderWidth = 1
        priceCapsule.layer.borderColor = UIColor.premiumAccentGreen.withAlphaComponent(0.25).cgColor
        priceCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(priceCapsule)
        
        priceLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        priceLabel.textColor = UIColor.premiumAccentCyan
        priceLabel.translatesAutoresizingMaskIntoConstraints = false
        priceLabel.numberOfLines = 1
        priceLabel.textAlignment = .center
        priceCapsule.addSubview(priceLabel)
        
        // Pill 3: Stock (Stock Capsule)
        stockCapsule.backgroundColor = UIColor.premiumSoft
        stockCapsule.layer.cornerRadius = 12
        stockCapsule.layer.borderWidth = 1
        stockCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        stockCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(stockCapsule)
        
        stockLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        stockLabel.textColor = UIColor.premiumTextSecondary
        stockLabel.translatesAutoresizingMaskIntoConstraints = false
        stockLabel.numberOfLines = 1
        stockLabel.textAlignment = .center
        stockCapsule.addSubview(stockLabel)
        
        // 3. Middle Column Content Stack (nombre, descripción, categoría)
        let middleStack = UIStackView()
        middleStack.axis = .vertical
        middleStack.spacing = 6
        middleStack.alignment = .leading
        middleStack.distribution = .fill
        middleStack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(middleStack)
        
        nameLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        nameLabel.textColor = UIColor.premiumTextPrimary
        nameLabel.numberOfLines = 1
        middleStack.addArrangedSubview(nameLabel)
        
        descLabel.font = UIFont.systemFont(ofSize: 12)
        descLabel.textColor = UIColor.premiumTextSecondary
        descLabel.numberOfLines = 2
        descLabel.lineBreakMode = .byTruncatingTail
        middleStack.addArrangedSubview(descLabel)
        
        categoryLabel.font = UIFont.systemFont(ofSize: 11, weight: .medium)
        categoryLabel.textColor = UIColor.premiumAccentCyan
        middleStack.addArrangedSubview(categoryLabel)
        
        // Dynamic image leading anchor
        let leadingConstraint = productImageView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 0)
        leadingConstraint.isActive = true
        self.imageLeadingConstraint = leadingConstraint
        
        // Layout Constraints for cardView, image, middle, and right columns
        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            selectionCheckbox.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            selectionCheckbox.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            selectionCheckbox.widthAnchor.constraint(equalToConstant: 22),
            selectionCheckbox.heightAnchor.constraint(equalToConstant: 22),
            
            editIndicator.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 4),
            editIndicator.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            editIndicator.widthAnchor.constraint(equalToConstant: 18),
            editIndicator.heightAnchor.constraint(equalToConstant: 18),
            
            productImageView.topAnchor.constraint(equalTo: cardView.topAnchor),
            productImageView.bottomAnchor.constraint(equalTo: cardView.bottomAnchor),
            productImageView.widthAnchor.constraint(equalTo: cardView.heightAnchor),
            
            rightStack.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            rightStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            rightStack.widthAnchor.constraint(equalToConstant: 90),
            
            statusBadgeLabel.widthAnchor.constraint(equalToConstant: 90),
            statusBadgeLabel.heightAnchor.constraint(equalToConstant: 24),
            
            priceCapsule.widthAnchor.constraint(equalToConstant: 90),
            priceCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            stockCapsule.widthAnchor.constraint(equalToConstant: 90),
            stockCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            priceLabel.centerXAnchor.constraint(equalTo: priceCapsule.centerXAnchor),
            priceLabel.centerYAnchor.constraint(equalTo: priceCapsule.centerYAnchor),
            priceLabel.leadingAnchor.constraint(equalTo: priceCapsule.leadingAnchor, constant: 4),
            priceLabel.trailingAnchor.constraint(equalTo: priceCapsule.trailingAnchor, constant: -4),
            
            stockLabel.centerXAnchor.constraint(equalTo: stockCapsule.centerXAnchor),
            stockLabel.centerYAnchor.constraint(equalTo: stockCapsule.centerYAnchor),
            stockLabel.leadingAnchor.constraint(equalTo: stockCapsule.leadingAnchor, constant: 4),
            stockLabel.trailingAnchor.constraint(equalTo: stockCapsule.trailingAnchor, constant: -4),
            
            middleStack.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            middleStack.leadingAnchor.constraint(equalTo: productImageView.trailingAnchor, constant: 14),
            middleStack.trailingAnchor.constraint(equalTo: rightStack.leadingAnchor, constant: -12)
        ])
    }
    
    func configure(with product: Product, isEditMode: Bool, isEditing: Bool, isDeleteMode: Bool, isSelectedForDeletion: Bool) {
        nameLabel.text = product.name ?? "Producto sin nombre"
        descLabel.text = product.details ?? "Sin descripción"
        categoryLabel.text = product.category ?? "Sin categoría"
        stockLabel.text = "Stock: \(product.stock)"
        priceLabel.text = currency(product.price)
        
        // Status badge
        if product.estado == "Activo" {
            statusBadgeLabel.text = "ACTIVO"
            statusBadgeLabel.backgroundColor = UIColor.premiumAccentGreen
        } else {
            statusBadgeLabel.text = "INACTIVO"
            statusBadgeLabel.backgroundColor = UIColor.premiumAccentRed
        }
        
        // Mode Transition Animations
        if isDeleteMode {
            self.imageLeadingConstraint?.constant = 48
            self.selectionCheckbox.alpha = 1.0
            self.selectionCheckbox.isHidden = false
            self.editIndicator.alpha = 0.0
            self.editIndicator.isHidden = true
        } else if isEditMode {
            self.imageLeadingConstraint?.constant = 0
            self.selectionCheckbox.alpha = 0.0
            self.selectionCheckbox.isHidden = true
            self.editIndicator.alpha = 1.0
            self.editIndicator.isHidden = false
        } else {
            self.imageLeadingConstraint?.constant = 0
            self.selectionCheckbox.alpha = 0.0
            self.selectionCheckbox.isHidden = true
            self.editIndicator.alpha = 0.0
            self.editIndicator.isHidden = true
        }
        
        // Checkbox Configuration
        if isDeleteMode {
            if isSelectedForDeletion {
                selectionCheckbox.image = UIImage(systemName: "checkmark.circle.fill")
                selectionCheckbox.tintColor = UIColor.premiumAccentRed
            } else {
                selectionCheckbox.image = UIImage(systemName: "circle")
                selectionCheckbox.tintColor = UIColor.white.withAlphaComponent(0.3)
            }
        }
        
        // Edit Indicator Configuration
        if isEditMode {
            if isEditing {
                editIndicator.image = UIImage(systemName: "pencil.circle.fill")
                editIndicator.tintColor = UIColor.premiumAccentCyan
            } else {
                editIndicator.image = UIImage(systemName: "pencil.circle")
                editIndicator.tintColor = UIColor.white.withAlphaComponent(0.3)
            }
        }
        
        // Apply Border and Background color Logic depending on modes
        if isEditMode && isEditing {
            cardView.layer.borderColor = UIColor.premiumAccentCyan.cgColor
            cardView.layer.borderWidth = 2
            cardView.backgroundColor = UIColor.premiumAccentCyan.withAlphaComponent(0.12)
        } else if isDeleteMode && isSelectedForDeletion {
            cardView.layer.borderColor = UIColor.premiumAccentRed.cgColor
            cardView.layer.borderWidth = 2
            cardView.backgroundColor = UIColor.premiumAccentRed.withAlphaComponent(0.15)
        } else {
            cardView.layer.borderColor = UIColor.white.withAlphaComponent(0.08).cgColor
            cardView.layer.borderWidth = 1
            cardView.backgroundColor = UIColor.white.withAlphaComponent(0.04)
        }
        
        // Image loading
        productImageView.backgroundColor = .clear
        productImageView.isOpaque = false
        if let symbol = product.imageSymbol, symbol.hasPrefix("custom_") {
            let productID = product.id?.uuidString ?? ""
            let filename: URL
            if symbol.hasPrefix("custom_png_") {
                filename = getDocumentsDirectory().appendingPathComponent("\(productID).png")
            } else {
                filename = getDocumentsDirectory().appendingPathComponent("\(productID).jpg")
            }
            if let image = UIImage(contentsOfFile: filename.path) {
                productImageView.image = image
                
                // Si la imagen es alargada horizontalmente (aspectRatio > 1.25), usamos fit para evitar recortar los bordes
                let aspectRatio = image.size.width / image.size.height
                if aspectRatio > 1.25 {
                    productImageView.contentMode = .scaleAspectFit
                } else {
                    productImageView.contentMode = .scaleAspectFill
                }
            } else {
                productImageView.image = UIImage(systemName: "shippingbox")
                productImageView.backgroundColor = UIColor.premiumDarkStart.withAlphaComponent(0.8)
                productImageView.isOpaque = true
                productImageView.contentMode = .scaleAspectFit
            }
        } else {
            let symbol = product.imageSymbol ?? "shippingbox"
            productImageView.image = UIImage(systemName: symbol)
            productImageView.backgroundColor = UIColor.premiumDarkStart.withAlphaComponent(0.8)
            productImageView.isOpaque = true
            productImageView.contentMode = .scaleAspectFit
        }
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            cardView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            stockCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        }
    }
    
    func animateHighlight() {
        cardView.layer.removeAllAnimations()
        
        let originalBorderColor = UIColor.premiumGlassBorder.cgColor
        let originalBgColor = UIColor.premiumGlassBg
        
        let targetBorderColor = UIColor.premiumAccentCyan.cgColor
        let targetBgColor = UIColor.premiumAccentCyan.withAlphaComponent(0.15)
        
        UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseOut], animations: {
            self.cardView.transform = CGAffineTransform(scaleX: 1.03, y: 1.03)
            self.cardView.layer.borderColor = targetBorderColor
            self.cardView.backgroundColor = targetBgColor
        }) { _ in
            UIView.animate(withDuration: 0.55, delay: 0.2, options: [.curveEaseIn], animations: {
                self.cardView.transform = .identity
                self.cardView.layer.borderColor = originalBorderColor
                self.cardView.backgroundColor = originalBgColor
            }, completion: nil)
        }
    }
    
    private func getDocumentsDirectory() -> URL {
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
}
