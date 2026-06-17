//  PANTALLA UIKIT: ListaClientesViewController
//  Listado de Clientes en UIKit con UITableView conectado al Storyboard.
//

import UIKit
import CoreData

class ListaClientesViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {

    // Outlets de Storyboard
    @IBOutlet weak var searchField: UITextField!
    @IBOutlet weak var statusSegmented: UISegmentedControl!
    @IBOutlet weak var tableView: UITableView!

    private var customers: [Customer] = []
    
    private var query = ""
    private var statusFilter = "Todos"
    private let gradientLayer = CAGradientLayer()
    
    // Edit & Delete Mode States
    private var isEditModeEnabled = false
    private var isDeleteModeEnabled = false
    private var editingCustomerID: UUID?
    private var selectedCustomerIDsForDeletion = Set<UUID>()
    
    // Contextual Action Bar components
    private let contextualActionBar = UIView()
    private let contextualTitleLabel = UILabel()
    private let contextualSubtitleLabel = UILabel()
    private let contextualPrimaryButton = UIButton(type: .system)
    private let contextualSecondaryButton = UIButton(type: .system)
    
    // Navigation bar buttons stack
    private var actionButtons: HeaderActionButtonsView!

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        NotificationCenter.default.addObserver(self, selector: #selector(handleCustomerSaved(_:)), name: NSNotification.Name("CustomerSavedNotification"), object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.isNavigationBarHidden = false
        title = "Clientes"
        loadData()
    }
    
    private func setupUI() {
        // Background gradient
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
        
        navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
        navigationController?.navigationBar.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.premiumTextPrimary]
        
        // Header Action Buttons
        actionButtons = HeaderActionButtonsView(showEdit: true, showDelete: true, showRegister: true, registerIconName: "person.crop.circle.badge.plus")
        actionButtons.onEditTapped = { [weak self] in self?.handleEditButtonTap() }
        actionButtons.onDeleteTapped = { [weak self] in self?.handleTrashButtonTap() }
        actionButtons.onRegisterTapped = { [weak self] in self?.handleAddCustomer() }
        
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: actionButtons)
        updateHeaderButtonsState()
        setupContextualActionBar()
        
        // 1. Search Field
        searchField.placeholder = "Buscar cliente por DNI o nombre..."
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
            string: "Buscar cliente por DNI o nombre...",
            attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
        )
        
        let searchPadding = UIView(frame: CGRect(x: 0, y: 0, width: 38, height: 44))
        let searchIcon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        searchIcon.tintColor = UIColor.premiumTextSecondary
        searchIcon.frame = CGRect(x: 12, y: 13, width: 18, height: 18)
        searchPadding.addSubview(searchIcon)
        searchField.leftView = searchPadding
        searchField.leftViewMode = .always
        
        // 2. Status Segmented
        statusSegmented.selectedSegmentIndex = 0
        statusSegmented.selectedSegmentTintColor = UIColor.premiumAccentCyan
        statusSegmented.setTitleTextAttributes([.foregroundColor: UIColor.premiumTextPrimary], for: .selected)
        statusSegmented.setTitleTextAttributes([.foregroundColor: UIColor.premiumTextSecondary], for: .normal)
        statusSegmented.backgroundColor = UIColor.premiumGlassBg
        statusSegmented.addTarget(self, action: #selector(statusFilterChanged), for: .valueChanged)
        
        // 3. UITableView Setup
        tableView.delegate = self
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.rowHeight = 140
        tableView.register(CustomerCell.self, forCellReuseIdentifier: "CustomerCell")
    }
    
    // MARK: - Data Loading
    
    private func loadData() {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Customer>(entityName: "Customer")
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            let all = try context.fetch(request)
            customers = all.filter { customer in
                let text = "\(customer.name ?? "") \(customer.dni ?? "")"
                let matchesQuery = query.isEmpty || text.localizedCaseInsensitiveContains(query)
                let matchesStatus = statusFilter == "Todos" || customer.status == statusFilter
                return matchesQuery && matchesStatus
            }
            tableView.reloadData()
        } catch {
            print("Error loading customers: \(error)")
        }
    }
    
    // MARK: - Actions
    
    @objc private func searchTextChanged() {
        query = searchField.text ?? ""
        loadData()
    }
    
    @objc private func statusFilterChanged() {
        switch statusSegmented.selectedSegmentIndex {
        case 0: statusFilter = "Todos"
        case 1: statusFilter = "Activo"
        case 2: statusFilter = "Pendiente"
        case 3: statusFilter = "Inactivo"
        default: break
        }
        loadData()
    }
    
    @objc private func handleAddCustomer() {
        presentCustomerForm(with: nil)
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    // MARK: - UITableViewDataSource & Delegate
    
    func tableView(_ tableView: UITableView, numberOfParagraphsInSection section: Int) -> Int {
        return customers.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return customers.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomerCell", for: indexPath) as? CustomerCell else {
            return UITableViewCell()
        }
        let customer = customers[indexPath.row]
        let isEditing = isEditModeEnabled && (customer.id == editingCustomerID)
        let isSelectedForDeletion = isDeleteModeEnabled && (customer.id != nil && selectedCustomerIDsForDeletion.contains(customer.id!))
        cell.configure(
            with: customer,
            isEditMode: isEditModeEnabled,
            isEditing: isEditing,
            isDeleteMode: isDeleteModeEnabled,
            isSelectedForDeletion: isSelectedForDeletion
        )
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let customer = customers[indexPath.row]
        
        if isEditModeEnabled {
            editingCustomerID = customer.id
            tableView.reloadData()
            presentCustomerForm(with: customer)
        } else if isDeleteModeEnabled {
            guard let id = customer.id else { return }
            if selectedCustomerIDsForDeletion.contains(id) {
                selectedCustomerIDsForDeletion.remove(id)
            } else {
                selectedCustomerIDsForDeletion.insert(id)
            }
            tableView.reloadRows(at: [indexPath], with: .none)
            updateModeActionBar()
        } else {
            let detailVC = DetalleClienteViewController()
            detailVC.customer = customer
            self.navigationController?.pushViewController(detailVC, animated: true)
        }
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let customer = customers[indexPath.row]
        
        let deleteAction = UIContextualAction(style: .destructive, title: "Eliminar") { [weak self] (_, _, completion) in
            let context = PersistenceController.shared.container.viewContext
            context.delete(customer)
            try? context.save()
            self?.loadData()
            completion(true)
        }
        deleteAction.image = UIImage(systemName: "trash")
        
        let editAction = UIContextualAction(style: .normal, title: "Editar") { [weak self] (_, _, completion) in
            self?.presentCustomerForm(with: customer)
            completion(true)
        }
        editAction.backgroundColor = UIColor(red: 0.02, green: 0.32, blue: 0.65, alpha: 1.0)
        editAction.image = UIImage(systemName: "pencil")
        
        return UISwipeActionsConfiguration(actions: [deleteAction, editAction])
    }
    
    private func presentCustomerForm(with customer: Customer?) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let formVC = storyboard.instantiateViewController(withIdentifier: "FormularioClienteViewController") as? FormularioClienteViewController {
            formVC.customerToEdit = customer
            if let sheet = formVC.sheetPresentationController {
                sheet.detents = [.medium(), .large()]
                sheet.selectedDetentIdentifier = .large
                sheet.prefersGrabberVisible = true
            }
            self.present(formVC, animated: true, completion: nil)
        }
    }
    
    @objc private func handleCustomerSaved(_ notification: Notification) {
        loadData()
        
        guard let userInfo = notification.userInfo,
              let customerID = userInfo["customerID"] as? UUID else { return }
              
        // Find index of customer
        guard let index = customers.firstIndex(where: { $0.id == customerID }) else { return }
        let indexPath = IndexPath(row: index, section: 0)
        
        // Scroll smoothly to the customer row
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self else { return }
            self.tableView.scrollToRow(at: indexPath, at: .middle, animated: true)
            
            // Perform high-end highlight animation on the cell
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                if let cell = self.tableView.cellForRow(at: indexPath) as? CustomerCell {
                    cell.animateHighlight()
                }
            }
        }
    }
    
    // MARK: - Edit & Delete Modes setup
    
    @objc private func handleEditButtonTap() {
        if isEditModeEnabled {
            isEditModeEnabled = false
            editingCustomerID = nil
            tableView.reloadData()
        } else {
            isEditModeEnabled = true
            isDeleteModeEnabled = false
            selectedCustomerIDsForDeletion.removeAll()
            tableView.reloadData()
        }
        updateHeaderButtonsState()
    }
    
    @objc private func handleTrashButtonTap() {
        if isDeleteModeEnabled {
            if !selectedCustomerIDsForDeletion.isEmpty {
                showDeleteConfirmationAlert()
            } else {
                isDeleteModeEnabled = false
                tableView.reloadData()
                updateHeaderButtonsState()
            }
        } else {
            isDeleteModeEnabled = true
            isEditModeEnabled = false
            editingCustomerID = nil
            selectedCustomerIDsForDeletion.removeAll()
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
            handleEditButtonTap()
        } else if isDeleteModeEnabled {
            if !selectedCustomerIDsForDeletion.isEmpty {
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
        selectedCustomerIDsForDeletion.removeAll()
        tableView.reloadData()
        updateHeaderButtonsState()
    }
    
    private func showDeleteConfirmationAlert() {
        let count = selectedCustomerIDsForDeletion.count
        let alert = UIAlertController(
            title: "Confirmar eliminación",
            message: "¿Estás seguro de que deseas eliminar \(count) \(count == 1 ? "cliente" : "clientes")?",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Eliminar", style: .destructive) { [weak self] _ in
            self?.performDeleteSelectedCustomers()
        })
        
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func performDeleteSelectedCustomers() {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Customer>(entityName: "Customer")
        
        do {
            let allCustomers = try context.fetch(request)
            for customer in allCustomers {
                if let id = customer.id, selectedCustomerIDsForDeletion.contains(id) {
                    context.delete(customer)
                }
            }
            try context.save()
            
            selectedCustomerIDsForDeletion.removeAll()
            isDeleteModeEnabled = false
            updateHeaderButtonsState()
            loadData()
            
            let successAlert = UIAlertController(title: "Éxito", message: "Clientes eliminados correctamente.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default))
            present(successAlert, animated: true)
        } catch {
            print("Error deleting customers: \(error)")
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
            contextualSubtitleLabel.text = "Toca un cliente para modificarlo"
            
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
            
            let count = selectedCustomerIDsForDeletion.count
            if count == 0 {
                contextualSubtitleLabel.text = "Ningún cliente seleccionado"
            } else {
                contextualSubtitleLabel.text = "\(count) \(count == 1 ? "cliente seleccionado" : "clientes seleccionados")"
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
        }
    }
}

// MARK: - Custom CustomerCell for List
class CustomerCell: UITableViewCell {
    let cardView = UIView()
    let customerImageView = UIImageView()
    let namesLabel = UILabel()
    let apellidosLabel = UILabel()
    let correoLabel = UILabel()
    let direccionLabel = UILabel()
    
    let rightStack = UIStackView()
    let statusBadgeLabel = UILabel()
    let dniCapsule = UIView()
    let dniLabel = UILabel()
    let phoneCapsule = UIView()
    let phoneLabel = UILabel()
    
    // Edit & Delete Mode UI Components
    let selectionCheckbox = UIImageView()
    let editIndicator = UIImageView()
    var imageLeadingConstraint: NSLayoutConstraint?
    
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
        
        // Checkbox for Delete Mode
        selectionCheckbox.translatesAutoresizingMaskIntoConstraints = false
        selectionCheckbox.contentMode = .scaleAspectFit
        selectionCheckbox.alpha = 0.0
        selectionCheckbox.isHidden = true
        cardView.addSubview(selectionCheckbox)
        
        // Edit Indicator
        editIndicator.translatesAutoresizingMaskIntoConstraints = false
        editIndicator.contentMode = .scaleAspectFit
        editIndicator.alpha = 0.0
        editIndicator.isHidden = true
        cardView.addSubview(editIndicator)
        
        // 1. Circular Image View on the Left (Inset)
        customerImageView.translatesAutoresizingMaskIntoConstraints = false
        customerImageView.contentMode = .scaleAspectFill
        customerImageView.tintColor = UIColor.premiumAccentCyan
        customerImageView.layer.cornerRadius = 48
        customerImageView.clipsToBounds = true
        customerImageView.backgroundColor = UIColor.premiumSoft
        cardView.addSubview(customerImageView)
        
        // 2. Right side vertical stack of 3 pills (Estado, DNI, Número)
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
        
        // Pill 2: DNI (Capsule)
        dniCapsule.backgroundColor = UIColor.premiumSoft
        dniCapsule.layer.cornerRadius = 12
        dniCapsule.layer.borderWidth = 1
        dniCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        dniCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(dniCapsule)
        
        dniLabel.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        dniLabel.textColor = UIColor.premiumAccentCyan
        dniLabel.translatesAutoresizingMaskIntoConstraints = false
        dniLabel.numberOfLines = 1
        dniLabel.textAlignment = .center
        dniCapsule.addSubview(dniLabel)
        
        // Pill 3: Número (Capsule)
        phoneCapsule.backgroundColor = UIColor.premiumSoft
        phoneCapsule.layer.cornerRadius = 12
        phoneCapsule.layer.borderWidth = 1
        phoneCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        phoneCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(phoneCapsule)
        
        phoneLabel.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        phoneLabel.textColor = UIColor.premiumTextSecondary
        phoneLabel.translatesAutoresizingMaskIntoConstraints = false
        phoneLabel.numberOfLines = 1
        phoneLabel.textAlignment = .center
        phoneCapsule.addSubview(phoneLabel)
        
        // 3. Middle Column Content Stack (Nombres, Apellidos, Correo, Dirección)
        let middleStack = UIStackView()
        middleStack.axis = .vertical
        middleStack.spacing = 3
        middleStack.alignment = .leading
        middleStack.distribution = .fill
        middleStack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(middleStack)
        
        namesLabel.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        namesLabel.textColor = UIColor.premiumTextPrimary
        namesLabel.numberOfLines = 1
        middleStack.addArrangedSubview(namesLabel)
        
        apellidosLabel.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        apellidosLabel.textColor = UIColor.premiumTextPrimary
        apellidosLabel.numberOfLines = 1
        middleStack.addArrangedSubview(apellidosLabel)
        
        correoLabel.font = UIFont.systemFont(ofSize: 11)
        correoLabel.textColor = UIColor.premiumTextSecondary
        correoLabel.numberOfLines = 1
        correoLabel.lineBreakMode = .byTruncatingTail
        middleStack.addArrangedSubview(correoLabel)
        
        direccionLabel.font = UIFont.systemFont(ofSize: 11)
        direccionLabel.textColor = UIColor.premiumTextSecondary
        direccionLabel.numberOfLines = 1
        direccionLabel.lineBreakMode = .byTruncatingTail
        middleStack.addArrangedSubview(direccionLabel)
        
        // Layout Constraints
        let leadingConstraint = customerImageView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16)
        leadingConstraint.isActive = true
        self.imageLeadingConstraint = leadingConstraint
        
        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            selectionCheckbox.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            selectionCheckbox.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            selectionCheckbox.widthAnchor.constraint(equalToConstant: 22),
            selectionCheckbox.heightAnchor.constraint(equalToConstant: 22),
            
            editIndicator.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 8),
            editIndicator.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -12),
            editIndicator.widthAnchor.constraint(equalToConstant: 18),
            editIndicator.heightAnchor.constraint(equalToConstant: 18),
            
            customerImageView.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            customerImageView.widthAnchor.constraint(equalToConstant: 96),
            customerImageView.heightAnchor.constraint(equalToConstant: 96),
            
            rightStack.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            rightStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            rightStack.widthAnchor.constraint(equalToConstant: 90),
            
            statusBadgeLabel.widthAnchor.constraint(equalToConstant: 90),
            statusBadgeLabel.heightAnchor.constraint(equalToConstant: 24),
            
            dniCapsule.widthAnchor.constraint(equalToConstant: 90),
            dniCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            phoneCapsule.widthAnchor.constraint(equalToConstant: 90),
            phoneCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            dniLabel.centerXAnchor.constraint(equalTo: dniCapsule.centerXAnchor),
            dniLabel.centerYAnchor.constraint(equalTo: dniCapsule.centerYAnchor),
            dniLabel.leadingAnchor.constraint(equalTo: dniCapsule.leadingAnchor, constant: 4),
            dniLabel.trailingAnchor.constraint(equalTo: dniCapsule.trailingAnchor, constant: -4),
            
            phoneLabel.centerXAnchor.constraint(equalTo: phoneCapsule.centerXAnchor),
            phoneLabel.centerYAnchor.constraint(equalTo: phoneCapsule.centerYAnchor),
            phoneLabel.leadingAnchor.constraint(equalTo: phoneCapsule.leadingAnchor, constant: 4),
            phoneLabel.trailingAnchor.constraint(equalTo: phoneCapsule.trailingAnchor, constant: -4),
            
            middleStack.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            middleStack.leadingAnchor.constraint(equalTo: customerImageView.trailingAnchor, constant: 16),
            middleStack.trailingAnchor.constraint(equalTo: rightStack.leadingAnchor, constant: -12)
        ])
    }
    
    func configure(with customer: Customer, isEditMode: Bool, isEditing: Bool, isDeleteMode: Bool, isSelectedForDeletion: Bool) {
        namesLabel.text = customer.nombres ?? "Nombres"
        apellidosLabel.text = customer.apellidos ?? "Apellidos"
        
        let email = customer.email ?? customer.correo ?? ""
        correoLabel.text = email.isEmpty ? "Sin correo" : email
        
        let address = customer.address ?? customer.direccion ?? ""
        direccionLabel.text = address.isEmpty ? "Sin dirección" : address
        
        let dni = customer.dni ?? ""
        dniLabel.text = dni.isEmpty ? "DNI: -" : "DNI: \(dni)"
        
        let phone = customer.phone ?? customer.telefono ?? ""
        phoneLabel.text = phone.isEmpty ? "Tel: -" : "Tel: \(phone)"
        
        let status = customer.status ?? "Activo"
        statusBadgeLabel.text = status.uppercased()
        
        switch status {
        case "Activo":
            statusBadgeLabel.backgroundColor = UIColor.premiumAccentGreen
        case "Pendiente":
            statusBadgeLabel.backgroundColor = UIColor.premiumAccentOrange
        case "Inactivo":
            statusBadgeLabel.backgroundColor = UIColor.premiumAccentRed
        default:
            statusBadgeLabel.backgroundColor = UIColor.premiumAccentCyan
        }
        
        // Mode Transition Animations
        if isDeleteMode {
            self.imageLeadingConstraint?.constant = 52
            self.selectionCheckbox.alpha = 1.0
            self.selectionCheckbox.isHidden = false
            self.editIndicator.alpha = 0.0
            self.editIndicator.isHidden = true
        } else if isEditMode {
            self.imageLeadingConstraint?.constant = 16
            self.selectionCheckbox.alpha = 0.0
            self.selectionCheckbox.isHidden = true
            self.editIndicator.alpha = 1.0
            self.editIndicator.isHidden = false
        } else {
            self.imageLeadingConstraint?.constant = 16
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
        customerImageView.backgroundColor = .clear
        customerImageView.isOpaque = false
        if let symbol = customer.imageSymbol, symbol.hasPrefix("custom_") {
            let customerID = customer.id?.uuidString ?? ""
            let filename: URL
            if symbol.hasPrefix("custom_png_") {
                filename = getDocumentsDirectory().appendingPathComponent("\(customerID).png")
            } else {
                filename = getDocumentsDirectory().appendingPathComponent("\(customerID).jpg")
            }
            
            if let image = UIImage(contentsOfFile: filename.path) {
                customerImageView.image = image
                customerImageView.contentMode = .scaleAspectFill
            } else {
                customerImageView.image = UIImage(systemName: "person.crop.circle.fill")
                customerImageView.backgroundColor = UIColor.premiumDarkStart.withAlphaComponent(0.8)
                customerImageView.isOpaque = true
                customerImageView.contentMode = .scaleAspectFit
            }
        } else {
            customerImageView.image = UIImage(systemName: "person.crop.circle.fill")
            customerImageView.backgroundColor = UIColor.premiumDarkStart.withAlphaComponent(0.8)
            customerImageView.isOpaque = true
            customerImageView.contentMode = .scaleAspectFit
        }
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            cardView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            dniCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            phoneCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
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
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0]
    }
}
