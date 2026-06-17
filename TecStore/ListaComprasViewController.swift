import UIKit
import CoreData
import SwiftUI

class ListaComprasViewController: UIViewController, UITableViewDelegate, UITableViewDataSource, UITextFieldDelegate {

    @IBOutlet weak var tableView: UITableView!
    
    // UI elements programaticos
    private var actionButtons: HeaderActionButtonsView!
    
    private let searchField = UITextField()
    private let supplierFilterButton = UIButton(type: .system)
    private let dateFilterButton = UIButton(type: .system)
    
    // Data states
    private var allCompras: [Compra] = []
    private var filteredCompras: [Compra] = []
    private let gradientLayer = CAGradientLayer()
    
    // Filtros activos
    private var selectedSupplier: String? = nil
    private var selectedDateFilter: String = "Todos" // "Todos", "Hoy", "Esta Semana", "Este Mes"
    private var isDeleteModeEnabled = false
    private var isEditModeEnabled = false
    private var selectedCompraIDsForDeletion = Set<UUID>()
    private var editingCompraID: UUID? = nil
    
    private let contextualActionBar = UIView()
    private let contextualTitleLabel = UILabel()
    private let contextualSubtitleLabel = UILabel()
    private let contextualPrimaryButton = UIButton(type: .system)
    private let contextualSecondaryButton = UIButton(type: .system)
    
    // Custom Bottom Sheet properties
    private var customDropdownView: UIView?
    private var dropdownOverlay: UIView?
    private var dropdownTableView: UITableView?
    private var activeFilterType: String = "" // "supplier" or "date"
    private var dropdownOptions: [String] = []
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.isNavigationBarHidden = false
        navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
        navigationController?.navigationBar.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.premiumTextPrimary]
        title = "Compras"
        loadData()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        if PurchaseFlowManager.shared.isCreatingProductForPurchase {
            navigationController?.popViewController(animated: true)
            return
        }
        
        if PurchaseFlowManager.shared.shouldReopenPurchaseForm {
            self.performSegue(withIdentifier: "ListaComprasToFormularioCompra", sender: nil)
        }
    }
    
    func triggerProductSubflow() {
        navigationController?.popViewController(animated: true)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBackground()
        setupHeader()
        setupSearchAndFilters()
        setupTableView()
        setupContextualActionBar()
        loadData()
        
        NotificationCenter.default.addObserver(self, selector: #selector(handlePurchaseSaved(_:)), name: NSNotification.Name("PurchaseSavedNotification"), object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func setupBackground() {
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
    }
    
    private func setupHeader() {
        // Header Action Buttons
        actionButtons = HeaderActionButtonsView(showEdit: true, showDelete: true, showRegister: true, registerIconName: "plus")
        actionButtons.onEditTapped = { [weak self] in self?.handleToggleEditMode() }
        actionButtons.onDeleteTapped = { [weak self] in self?.handleToggleDeleteMode() }
        actionButtons.onRegisterTapped = { [weak self] in self?.handleRegisterPurchase() }
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: actionButtons)
    }
    
    private func setupSearchAndFilters() {
        // Search bar (Buscador)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.backgroundColor = UIColor.premiumGlassBg
        searchField.layer.cornerRadius = 14
        searchField.layer.borderWidth = 1
        searchField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        searchField.textColor = UIColor.premiumTextPrimary
        searchField.font = UIFont.systemFont(ofSize: 14)
        searchField.attributedPlaceholder = NSAttributedString(
            string: "Buscar compra por producto o proveedor...",
            attributes: [.foregroundColor: UIColor.premiumTextSecondary]
        )
        searchField.delegate = self
        searchField.disableAutocorrectAndAssistant()
        searchField.addTarget(self, action: #selector(searchTextChanged), for: .editingChanged)
        
        // Search icon on left side
        let leftIconView = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 44))
        let searchIcon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        searchIcon.tintColor = UIColor.premiumTextSecondary
        searchIcon.contentMode = .scaleAspectFit
        searchIcon.frame = CGRect(x: 12, y: 13, width: 18, height: 18)
        leftIconView.addSubview(searchIcon)
        searchField.leftView = leftIconView
        searchField.leftViewMode = .always
        
        view.addSubview(searchField)
        
        // Filter Buttons Stack
        let filterStack = UIStackView()
        filterStack.translatesAutoresizingMaskIntoConstraints = false
        filterStack.axis = .horizontal
        filterStack.spacing = 12
        filterStack.distribution = .fillEqually
        view.addSubview(filterStack)
        
        updateSupplierFilterButtonTitle("Todos")
        updateDateFilterButtonTitle("Todos")
        
        supplierFilterButton.addTarget(self, action: #selector(handleSupplierFilterTap), for: .touchUpInside)
        dateFilterButton.addTarget(self, action: #selector(handleDateFilterTap), for: .touchUpInside)
        
        filterStack.addArrangedSubview(supplierFilterButton)
        filterStack.addArrangedSubview(dateFilterButton)
        
        NSLayoutConstraint.activate([
            searchField.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            searchField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            searchField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            searchField.heightAnchor.constraint(equalToConstant: 44),
            
            filterStack.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 12),
            filterStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            filterStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            filterStack.heightAnchor.constraint(equalToConstant: 38)
        ])
    }
    
    private func setupTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(CompraCell.self, forCellReuseIdentifier: "CompraCell")
        tableView.separatorStyle = .none
        tableView.backgroundColor = .clear
        
        // Deactivate storyboard constraints of leading, trailing, and top for tableView if any to prevent conflicts
        for constraint in view.constraints {
            let isFirst = constraint.firstItem === tableView
            let isSecond = constraint.secondItem === tableView
            if isFirst || isSecond {
                let attr = isFirst ? constraint.firstAttribute : constraint.secondAttribute
                if attr == .leading || attr == .trailing || attr == .top {
                    constraint.isActive = false
                }
            }
        }
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: supplierFilterButton.bottomAnchor, constant: 16),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    // MARK: - Actions
    @objc private func handleBack() {
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func handleToggleEditMode() {
        if isEditModeEnabled {
            isEditModeEnabled = false
            editingCompraID = nil
            tableView.reloadData()
        } else {
            isEditModeEnabled = true
            isDeleteModeEnabled = false
            selectedCompraIDsForDeletion.removeAll()
            tableView.reloadData()
        }
        updateHeaderButtonsState()
    }
    
    @objc private func handleToggleDeleteMode() {
        if isDeleteModeEnabled {
            if !selectedCompraIDsForDeletion.isEmpty {
                showDeleteConfirmationAlert()
            } else {
                isDeleteModeEnabled = false
                tableView.reloadData()
                updateHeaderButtonsState()
            }
        } else {
            isDeleteModeEnabled = true
            isEditModeEnabled = false
            editingCompraID = nil
            selectedCompraIDsForDeletion.removeAll()
            tableView.reloadData()
            updateHeaderButtonsState()
        }
    }
    
    private func updateHeaderButtonsState() {
        actionButtons.setEditModeActive(isEditModeEnabled)
        actionButtons.setDeleteModeActive(isDeleteModeEnabled)
        updateModeActionBar()
    }
    
    private func setupContextualActionBar() {
        contextualActionBar.translatesAutoresizingMaskIntoConstraints = false
        contextualActionBar.backgroundColor = UIColor { traits in traits.userInterfaceStyle == .dark ? UIColor(white: 0.1, alpha: 0.95) : UIColor(white: 0.95, alpha: 0.95) }
        contextualActionBar.layer.cornerRadius = 32
        contextualActionBar.layer.borderWidth = 1
        contextualActionBar.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        contextualActionBar.layer.shadowColor = UIColor.black.cgColor
        contextualActionBar.layer.shadowOffset = CGSize(width: 0, height: 8)
        contextualActionBar.layer.shadowRadius = 12
        contextualActionBar.layer.shadowOpacity = 0.4
        
        view.addSubview(contextualActionBar)
        
        contextualActionBar.alpha = 0.0
        contextualActionBar.isHidden = true
        contextualActionBar.transform = CGAffineTransform(translationX: 0, y: 120)
        
        NSLayoutConstraint.activate([
            contextualActionBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            contextualActionBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            contextualActionBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            contextualActionBar.heightAnchor.constraint(equalToConstant: 64)
        ])
        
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
        
        let buttonsStack = UIStackView()
        buttonsStack.translatesAutoresizingMaskIntoConstraints = false
        buttonsStack.axis = .horizontal
        buttonsStack.spacing = 8
        buttonsStack.alignment = .center
        buttonsStack.distribution = .fill
        contextualActionBar.addSubview(buttonsStack)
        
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
            handleToggleEditMode()
        } else if isDeleteModeEnabled {
            if !selectedCompraIDsForDeletion.isEmpty {
                showDeleteConfirmationAlert()
            }
        }
    }
    
    @objc private func handleContextualSecondaryTap() {
        if isDeleteModeEnabled {
            cancelDeleteMode()
        }
    }
    
    private func cancelDeleteMode() {
        isDeleteModeEnabled = false
        selectedCompraIDsForDeletion.removeAll()
        tableView.reloadData()
        updateHeaderButtonsState()
    }
    
    private func showDeleteConfirmationAlert() {
        let count = selectedCompraIDsForDeletion.count
        let alert = UIAlertController(
            title: "Confirmar eliminación",
            message: "¿Estás seguro de que deseas eliminar \(count) \(count == 1 ? "compra" : "compras")?",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { [weak self] _ in
            self?.performDeleteSelectedCompras()
        })
        
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func performDeleteSelectedCompras() {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Compra>(entityName: "Compra")
        
        do {
            let allCompras = try context.fetch(request)
            for compra in allCompras {
                if let id = compra.id, selectedCompraIDsForDeletion.contains(id) {
                    context.delete(compra)
                }
            }
            try context.save()
            
            selectedCompraIDsForDeletion.removeAll()
            isDeleteModeEnabled = false
            updateHeaderButtonsState()
            loadData()
            
            let successAlert = UIAlertController(title: "Éxito", message: "Compras eliminadas correctamente.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default))
            present(successAlert, animated: true)
        } catch {
            print("Error deleting purchases: \(error)")
        }
    }
    
    private func updateModeActionBar() {
        let isModeActive = isEditModeEnabled || isDeleteModeEnabled
        
        if isEditModeEnabled {
            contextualActionBar.layer.borderColor = UIColor.premiumAccentCyan.cgColor
            contextualActionBar.layer.shadowColor = UIColor.premiumAccentCyan.cgColor
            contextualActionBar.layer.shadowOpacity = 0.5
            contextualActionBar.layer.shadowRadius = 16
            
            contextualTitleLabel.text = "Modo Edición Activo"
            contextualTitleLabel.textColor = UIColor.premiumAccentCyan
            contextualSubtitleLabel.text = "Toca una compra para modificarla"
            
            contextualSecondaryButton.isHidden = true
            
            var priConfig = contextualPrimaryButton.configuration ?? UIButton.Configuration.filled()
            priConfig.title = "Finalizar"
            priConfig.baseBackgroundColor = UIColor.premiumAccentCyan
            priConfig.baseForegroundColor = .black
            contextualPrimaryButton.configuration = priConfig
            contextualPrimaryButton.isEnabled = true
            contextualPrimaryButton.alpha = 1.0
            
        } else if isDeleteModeEnabled {
            contextualActionBar.layer.borderColor = UIColor.premiumAccentRed.cgColor
            contextualActionBar.layer.shadowColor = UIColor.premiumAccentRed.cgColor
            contextualActionBar.layer.shadowOpacity = 0.5
            contextualActionBar.layer.shadowRadius = 16
            
            contextualTitleLabel.text = "Modo Eliminación"
            contextualTitleLabel.textColor = UIColor.premiumAccentRed
            
            let count = selectedCompraIDsForDeletion.count
            if count == 0 {
                contextualSubtitleLabel.text = "Ninguna compra seleccionada"
            } else {
                contextualSubtitleLabel.text = "\(count) \(count == 1 ? "compra seleccionada" : "compras seleccionadas")"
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
        
        if isModeActive {
            if contextualActionBar.isHidden {
                contextualActionBar.isHidden = false
                TabBarManager.shared.hideTabBar(animated: true)
                tableView.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 90, right: 0)
                tableView.scrollIndicatorInsets = UIEdgeInsets(top: 0, left: 0, bottom: 90, right: 0)
                
                UIView.animate(withDuration: 0.35, delay: 0.0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: .curveEaseInOut, animations: {
                    self.contextualActionBar.alpha = 1.0
                    self.contextualActionBar.transform = .identity
                }, completion: nil)
            } else {
                UIView.animate(withDuration: 0.25, animations: {
                    self.contextualActionBar.layoutIfNeeded()
                })
            }
        } else {
            if !contextualActionBar.isHidden {
                TabBarManager.shared.showTabBar(animated: true)
                tableView.contentInset = .zero
                tableView.scrollIndicatorInsets = .zero
                
                UIView.animate(withDuration: 0.28, delay: 0.0, options: .curveEaseInOut, animations: {
                    self.contextualActionBar.alpha = 0.0
                    self.contextualActionBar.transform = CGAffineTransform(translationX: 0, y: 120)
                }) { _ in
                    self.contextualActionBar.isHidden = true
                }
            }
        }
    }

    @objc private func handlePurchaseSaved(_ notification: Notification) {
        loadData()
    }
    
    @objc private func handleRegisterPurchase() {
        self.performSegue(withIdentifier: "ListaComprasToFormularioCompra", sender: nil)
    }
    
    @objc private func searchTextChanged() {
        filterData()
    }
    
    private func updateSupplierFilterButtonTitle(_ filter: String) {
        var config = UIButton.Configuration.plain()
        config.title = "Proveedor: \(filter) ▼"
        config.baseForegroundColor = UIColor.premiumTextPrimary
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
            return outgoing
        }
        config.background.backgroundColor = UIColor.premiumGlassBg
        config.background.cornerRadius = 12
        config.background.strokeColor = UIColor.premiumGlassBorder
        config.background.strokeWidth = 1
        supplierFilterButton.configuration = config
    }
    
    private func updateDateFilterButtonTitle(_ filter: String) {
        var config = UIButton.Configuration.plain()
        config.title = "Fecha: \(filter) ▼"
        config.baseForegroundColor = UIColor.premiumTextPrimary
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
            return outgoing
        }
        config.background.backgroundColor = UIColor.premiumGlassBg
        config.background.cornerRadius = 12
        config.background.strokeColor = UIColor.premiumGlassBorder
        config.background.strokeWidth = 1
        dateFilterButton.configuration = config
    }
    
    // MARK: - Custom Bottom Sheet Filters
    @objc private func handleSupplierFilterTap() {
        let uniqueSuppliers = Array(Set(allCompras.compactMap { $0.proveedor })).sorted()
        var options = ["Todos"]
        options.append(contentsOf: uniqueSuppliers)
        
        showFilterBottomSheet(title: "Filtrar por Proveedor", type: "supplier", options: options)
    }
    
    @objc private func handleDateFilterTap() {
        let options = ["Todos", "Hoy", "Esta Semana", "Este Mes"]
        showFilterBottomSheet(title: "Filtrar por Fecha", type: "date", options: options)
    }
    
    private func showFilterBottomSheet(title: String, type: String, options: [String]) {
        if customDropdownView != nil {
            dismissFilterBottomSheet()
            return
        }
        
        activeFilterType = type
        dropdownOptions = options
        
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = .clear
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissFilterBottomSheet))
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
        titleLabel.text = title
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        dropdown.addSubview(titleLabel)
        
        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeButton.tintColor = UIColor.premiumTextSecondary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(dismissFilterBottomSheet), for: .touchUpInside)
        dropdown.addSubview(closeButton)
        
        let tableView = UITableView()
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = UIColor.premiumGlassBorder
        tableView.rowHeight = 46
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "FilterOptionCell")
        dropdown.addSubview(tableView)
        self.dropdownTableView = tableView
        
        let sheetHeight: CGFloat = min(CGFloat(options.count * 46 + 80), view.frame.height * 0.6)
        
        NSLayoutConstraint.activate([
            dropdown.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dropdown.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dropdown.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dropdown.heightAnchor.constraint(equalToConstant: sheetHeight),
            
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
        
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut, animations: {
            dropdown.transform = .identity
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        }, completion: nil)
        
        TabBarManager.shared.hideTabBar(animated: true)
    }
    
    @objc private func dismissFilterBottomSheet() {
        guard let dropdown = customDropdownView else { return }
        
        UIView.animate(withDuration: 0.25, animations: {
            dropdown.transform = CGAffineTransform(translationX: 0, y: self.view.frame.height)
            self.dropdownOverlay?.backgroundColor = .clear
        }) { _ in
            dropdown.removeFromSuperview()
            self.dropdownOverlay?.removeFromSuperview()
            self.customDropdownView = nil
            self.dropdownOverlay = nil
            self.dropdownTableView = nil
        }
        
        TabBarManager.shared.showTabBar(animated: true)
    }
    
    // MARK: - Data Processing
    private func loadData() {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Compra>(entityName: "Compra")
        request.sortDescriptors = [NSSortDescriptor(key: "fechaCompra", ascending: false)]
        
        allCompras = (try? context.fetch(request)) ?? []
        filterData()
    }
    
    private func filterData() {
        let query = searchField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        filteredCompras = allCompras.filter { compra in
            // Search text query
            let matchesQuery = query.isEmpty ||
                (compra.producto ?? "").localizedCaseInsensitiveContains(query) ||
                (compra.proveedor ?? "").localizedCaseInsensitiveContains(query)
            
            // Supplier filter
            let matchesSupplier = selectedSupplier == nil || compra.proveedor == selectedSupplier
            
            // Date filter
            var matchesDate = true
            if let date = compra.fechaCompra {
                let calendar = Calendar.current
                switch selectedDateFilter {
                case "Hoy":
                    matchesDate = calendar.isDateInToday(date)
                case "Esta Semana":
                    matchesDate = calendar.compare(date, to: Date(), toGranularity: .weekOfYear) == .orderedSame
                case "Este Mes":
                    matchesDate = calendar.compare(date, to: Date(), toGranularity: .month) == .orderedSame
                default:
                    matchesDate = true
                }
            } else {
                matchesDate = selectedDateFilter == "Todos"
            }
            
            return matchesQuery && matchesSupplier && matchesDate
        }
        
        tableView.reloadData()
    }
    
    // MARK: - UITableViewDataSource & Delegate
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == dropdownTableView {
            return dropdownOptions.count
        }
        return filteredCompras.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == dropdownTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "FilterOptionCell", for: indexPath)
            cell.backgroundColor = .clear
            cell.selectionStyle = .none
            
            let option = dropdownOptions[indexPath.row]
            cell.textLabel?.text = option
            cell.textLabel?.textColor = UIColor.premiumTextPrimary
            cell.textLabel?.font = UIFont.systemFont(ofSize: 14)
            
            let isSelected: Bool
            if activeFilterType == "supplier" {
                isSelected = (option == "Todos" && selectedSupplier == nil) || (selectedSupplier == option)
            } else {
                isSelected = (option == selectedDateFilter)
            }
            
            if isSelected {
                cell.textLabel?.textColor = UIColor.premiumAccentCyan
                cell.accessoryType = .checkmark
                cell.tintColor = UIColor.premiumAccentCyan
            } else {
                cell.accessoryType = .none
            }
            
            return cell
        }
        
        let cell = tableView.dequeueReusableCell(withIdentifier: "CompraCell", for: indexPath) as! CompraCell
        let compra = filteredCompras[indexPath.row]
        let isEditing = (editingCompraID != nil && editingCompraID == compra.id)
        let isSelectedForDeletion = isDeleteModeEnabled && (compra.id != nil && selectedCompraIDsForDeletion.contains(compra.id!))
        cell.configure(
            with: compra,
            isEditMode: isEditModeEnabled,
            isEditing: isEditing,
            isDeleteMode: isDeleteModeEnabled,
            isSelectedForDeletion: isSelectedForDeletion
        )
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if tableView == dropdownTableView {
            return 46
        }
        return 90
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        if tableView == dropdownTableView {
            let option = dropdownOptions[indexPath.row]
            if activeFilterType == "supplier" {
                selectedSupplier = (option == "Todos" ? nil : option)
                updateSupplierFilterButtonTitle(option)
            } else {
                selectedDateFilter = option
                updateDateFilterButtonTitle(option)
            }
            filterData()
            dismissFilterBottomSheet()
            return
        }
        
        let compra = filteredCompras[indexPath.row]
        if isEditModeEnabled {
            editingCompraID = compra.id
            tableView.reloadData()
            self.performSegue(withIdentifier: "ListaComprasToFormularioCompra", sender: compra)
            isEditModeEnabled = false
            editingCompraID = nil
            updateHeaderButtonsState()
        } else if isDeleteModeEnabled {
            guard let id = compra.id else { return }
            if selectedCompraIDsForDeletion.contains(id) {
                selectedCompraIDsForDeletion.remove(id)
            } else {
                selectedCompraIDsForDeletion.insert(id)
            }
            tableView.reloadRows(at: [indexPath], with: .none)
            updateModeActionBar()
        } else {
            self.performSegue(withIdentifier: "ListaComprasToDetalleCompra", sender: compra)
        }
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        if isEditModeEnabled || isDeleteModeEnabled {
            return nil
        }
        
        if tableView == dropdownTableView {
            return nil
        }
        
        let compra = filteredCompras[indexPath.row]
        
        let deleteAction = UIContextualAction(style: .destructive, title: "Eliminar") { [weak self] (_, _, completion) in
            let context = PersistenceController.shared.container.viewContext
            context.delete(compra)
            try? context.save()
            self?.loadData()
            
            let successAlert = UIAlertController(title: "Éxito", message: "Compra eliminada correctamente.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(successAlert, animated: true)
            
            completion(true)
        }
        deleteAction.image = UIImage(systemName: "trash")
        
        let editAction = UIContextualAction(style: .normal, title: "Editar") { [weak self] (_, _, completion) in
            self?.performSegue(withIdentifier: "ListaComprasToFormularioCompra", sender: compra)
            completion(true)
        }
        editAction.backgroundColor = UIColor(red: 0.02, green: 0.32, blue: 0.65, alpha: 1.0)
        editAction.image = UIImage(systemName: "pencil")
        
        return UISwipeActionsConfiguration(actions: [deleteAction, editAction])
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "ListaComprasToFormularioCompra" {
            if let formVC = segue.destination as? FormularioCompraViewController {
                if let sheet = formVC.sheetPresentationController {
                    sheet.detents = [.medium(), .large()]
                    sheet.selectedDetentIdentifier = .large
                    sheet.prefersGrabberVisible = true
                }
                if let compra = sender as? Compra {
                    formVC.compraToEdit = compra
                }
            }
        } else if segue.identifier == "ListaComprasToDetalleCompra" {
            if let detailVC = segue.destination as? DetalleCompraViewController,
               let compra = sender as? Compra {
                detailVC.compra = compra
            }
        }
    }
    
    // MARK: - UITextFieldDelegate
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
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
            tableView.reloadData()
            updateSupplierFilterButtonTitle(selectedSupplier ?? "Todos")
            updateDateFilterButtonTitle(selectedDateFilter)
        }
    }
}

// MARK: - Custom Glassmorphic TableViewCell
class CompraCell: UITableViewCell {
    
    private let glassContainer = UIView()
    private let productLabel = UILabel()
    private let supplierLabel = UILabel()
    private let dateLabel = UILabel()
    private let totalLabel = InsetLabel()
    private let qtyBadge = InsetLabel()
    private let boxIcon = UIImageView()
    
    // Edit & Delete Mode UI Components
    private let selectionCheckbox = UIImageView()
    private let editIndicator = UIImageView()
    private var boxIconLeadingConstraint: NSLayoutConstraint?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupViews() {
        backgroundColor = .clear
        selectionStyle = .none
        
        glassContainer.translatesAutoresizingMaskIntoConstraints = false
        glassContainer.backgroundColor = UIColor.premiumGlassBg
        glassContainer.layer.cornerRadius = 16
        glassContainer.layer.borderWidth = 1
        glassContainer.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        glassContainer.clipsToBounds = true
        contentView.addSubview(glassContainer)
        
        // Checkbox for Delete Mode
        selectionCheckbox.translatesAutoresizingMaskIntoConstraints = false
        selectionCheckbox.contentMode = .scaleAspectFit
        selectionCheckbox.alpha = 0.0
        selectionCheckbox.isHidden = true
        glassContainer.addSubview(selectionCheckbox)
        
        // Edit Indicator
        editIndicator.translatesAutoresizingMaskIntoConstraints = false
        editIndicator.contentMode = .scaleAspectFit
        editIndicator.alpha = 0.0
        editIndicator.isHidden = true
        glassContainer.addSubview(editIndicator)
        
        boxIcon.translatesAutoresizingMaskIntoConstraints = false
        boxIcon.image = UIImage(systemName: "building.2.fill")
        boxIcon.tintColor = UIColor.premiumAccentPurple
        boxIcon.contentMode = .scaleAspectFit
        glassContainer.addSubview(boxIcon)
        
        productLabel.translatesAutoresizingMaskIntoConstraints = false
        productLabel.textColor = UIColor.premiumTextSecondary
        productLabel.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        glassContainer.addSubview(productLabel)
        
        supplierLabel.translatesAutoresizingMaskIntoConstraints = false
        supplierLabel.textColor = UIColor.premiumTextPrimary
        supplierLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        glassContainer.addSubview(supplierLabel)
        
        dateLabel.translatesAutoresizingMaskIntoConstraints = false
        dateLabel.textColor = UIColor.premiumTextSecondary
        dateLabel.font = UIFont.systemFont(ofSize: 11, weight: .regular)
        glassContainer.addSubview(dateLabel)
        
        qtyBadge.translatesAutoresizingMaskIntoConstraints = false
        qtyBadge.textColor = UIColor.premiumAccentCyan
        qtyBadge.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        qtyBadge.textAlignment = .center
        qtyBadge.backgroundColor = UIColor.premiumAccentCyan.withAlphaComponent(0.12)
        qtyBadge.layer.cornerRadius = 8
        qtyBadge.layer.masksToBounds = true
        qtyBadge.leftInset = 8
        qtyBadge.rightInset = 8
        qtyBadge.topInset = 3
        qtyBadge.bottomInset = 3
        qtyBadge.setContentHuggingPriority(.required, for: .horizontal)
        qtyBadge.setContentCompressionResistancePriority(.required, for: .horizontal)
        glassContainer.addSubview(qtyBadge)
        
        totalLabel.translatesAutoresizingMaskIntoConstraints = false
        totalLabel.textColor = UIColor.premiumTextPrimary
        totalLabel.font = UIFont.systemFont(ofSize: 13, weight: .bold)
        totalLabel.textAlignment = .center
        totalLabel.backgroundColor = UIColor.premiumSoft
        totalLabel.layer.cornerRadius = 8
        totalLabel.layer.borderWidth = 1
        totalLabel.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        totalLabel.layer.masksToBounds = true
        totalLabel.leftInset = 8
        totalLabel.rightInset = 8
        totalLabel.topInset = 3
        totalLabel.bottomInset = 3
        totalLabel.setContentHuggingPriority(.required, for: .horizontal)
        totalLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        glassContainer.addSubview(totalLabel)
        
        let leadingConstraint = boxIcon.leadingAnchor.constraint(equalTo: glassContainer.leadingAnchor, constant: 12)
        leadingConstraint.isActive = true
        self.boxIconLeadingConstraint = leadingConstraint
        
        NSLayoutConstraint.activate([
            glassContainer.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            glassContainer.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            glassContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            glassContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            
            selectionCheckbox.leadingAnchor.constraint(equalTo: glassContainer.leadingAnchor, constant: 14),
            selectionCheckbox.centerYAnchor.constraint(equalTo: glassContainer.centerYAnchor),
            selectionCheckbox.widthAnchor.constraint(equalToConstant: 22),
            selectionCheckbox.heightAnchor.constraint(equalToConstant: 22),
            
            editIndicator.topAnchor.constraint(equalTo: glassContainer.topAnchor, constant: 8),
            editIndicator.trailingAnchor.constraint(equalTo: glassContainer.trailingAnchor, constant: -12),
            editIndicator.widthAnchor.constraint(equalToConstant: 18),
            editIndicator.heightAnchor.constraint(equalToConstant: 18),
            
            boxIcon.centerYAnchor.constraint(equalTo: glassContainer.centerYAnchor),
            boxIcon.widthAnchor.constraint(equalToConstant: 60),
            boxIcon.heightAnchor.constraint(equalToConstant: 60),
            
            supplierLabel.leadingAnchor.constraint(equalTo: boxIcon.trailingAnchor, constant: 12),
            supplierLabel.topAnchor.constraint(equalTo: glassContainer.topAnchor, constant: 12),
            supplierLabel.trailingAnchor.constraint(lessThanOrEqualTo: qtyBadge.leadingAnchor, constant: -8),
            
            productLabel.leadingAnchor.constraint(equalTo: supplierLabel.leadingAnchor),
            productLabel.topAnchor.constraint(equalTo: supplierLabel.bottomAnchor, constant: 4),
            productLabel.trailingAnchor.constraint(equalTo: totalLabel.leadingAnchor, constant: -8),
            
            dateLabel.leadingAnchor.constraint(equalTo: supplierLabel.leadingAnchor),
            dateLabel.topAnchor.constraint(equalTo: productLabel.bottomAnchor, constant: 4),
            
            qtyBadge.trailingAnchor.constraint(equalTo: glassContainer.trailingAnchor, constant: -16),
            qtyBadge.topAnchor.constraint(equalTo: glassContainer.topAnchor, constant: 12),
            qtyBadge.heightAnchor.constraint(equalToConstant: 20),
            
            totalLabel.trailingAnchor.constraint(equalTo: glassContainer.trailingAnchor, constant: -16),
            totalLabel.bottomAnchor.constraint(equalTo: glassContainer.bottomAnchor, constant: -12)
        ])
    }
    
    func configure(with compra: Compra, isEditMode: Bool, isEditing: Bool, isDeleteMode: Bool, isSelectedForDeletion: Bool) {
        productLabel.text = compra.producto ?? "Producto"
        supplierLabel.text = compra.proveedor ?? "Proveedor"
        qtyBadge.text = "\(compra.cantidad) ud"
        totalLabel.text = currency(compra.total)
        
        if let logoData = compra.logoProveedor, let logoImage = UIImage(data: logoData) {
            boxIcon.image = logoImage
            boxIcon.contentMode = .scaleAspectFill
            boxIcon.layer.cornerRadius = 10
            boxIcon.layer.masksToBounds = true
            boxIcon.tintColor = nil
        } else {
            boxIcon.image = UIImage(systemName: "building.2.fill")
            boxIcon.tintColor = UIColor.premiumAccentPurple
            boxIcon.contentMode = .scaleAspectFit
            boxIcon.layer.cornerRadius = 0
            boxIcon.layer.masksToBounds = false
        }
        
        if let fecha = compra.fechaCompra {
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            formatter.timeStyle = .none
            dateLabel.text = formatter.string(from: fecha)
        } else {
            dateLabel.text = ""
        }
        
        // Mode Transition layouts
        if isDeleteMode {
            self.boxIconLeadingConstraint?.constant = 48
            self.selectionCheckbox.alpha = 1.0
            self.selectionCheckbox.isHidden = false
            self.editIndicator.alpha = 0.0
            self.editIndicator.isHidden = true
        } else if isEditMode {
            self.boxIconLeadingConstraint?.constant = 12
            self.selectionCheckbox.alpha = 0.0
            self.selectionCheckbox.isHidden = true
            self.editIndicator.alpha = 1.0
            self.editIndicator.isHidden = false
        } else {
            self.boxIconLeadingConstraint?.constant = 12
            self.selectionCheckbox.alpha = 0.0
            self.selectionCheckbox.isHidden = true
            self.editIndicator.alpha = 0.0
            self.editIndicator.isHidden = true
        }
        
        // Checkbox image & tint
        if isDeleteMode {
            if isSelectedForDeletion {
                selectionCheckbox.image = UIImage(systemName: "checkmark.circle.fill")
                selectionCheckbox.tintColor = UIColor.premiumAccentRed
            } else {
                selectionCheckbox.image = UIImage(systemName: "circle")
                selectionCheckbox.tintColor = UIColor.white.withAlphaComponent(0.3)
            }
        }
        
        // Edit image & tint
        if isEditMode {
            if isEditing {
                editIndicator.image = UIImage(systemName: "pencil.circle.fill")
                editIndicator.tintColor = UIColor.premiumAccentCyan
            } else {
                editIndicator.image = UIImage(systemName: "pencil.circle")
                editIndicator.tintColor = UIColor.white.withAlphaComponent(0.3)
            }
        }
        
        // Highlight states: colored border and transparent background fill
        if isEditMode && isEditing {
            glassContainer.layer.borderColor = UIColor.premiumAccentCyan.cgColor
            glassContainer.layer.borderWidth = 2
            glassContainer.backgroundColor = UIColor.premiumAccentCyan.withAlphaComponent(0.12)
        } else if isDeleteMode && isSelectedForDeletion {
            glassContainer.layer.borderColor = UIColor.premiumAccentRed.cgColor
            glassContainer.layer.borderWidth = 2
            glassContainer.backgroundColor = UIColor.premiumAccentRed.withAlphaComponent(0.15)
        } else {
            glassContainer.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            glassContainer.layer.borderWidth = 1
            glassContainer.backgroundColor = UIColor.premiumGlassBg
        }
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            glassContainer.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            totalLabel.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        }
    }
}

// MARK: - InsetLabel Helper
class InsetLabel: UILabel {
    var topInset: CGFloat = 2
    var bottomInset: CGFloat = 2
    var leftInset: CGFloat = 6
    var rightInset: CGFloat = 6

    override func drawText(in rect: CGRect) {
        let insets = UIEdgeInsets(top: topInset, left: leftInset, bottom: bottomInset, right: rightInset)
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + leftInset + rightInset,
                      height: size.height + topInset + bottomInset)
    }
}
