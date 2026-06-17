import UIKit
import CoreData

class FormularioCompraViewController: UIViewController, UITextFieldDelegate {

    // Programmatic UI
    var compraToEdit: Compra?
    private let scrollView = UIScrollView()
    private let stackView = UIStackView()
    
    // Canvas Preview
    private let previewCardView = UIView()
    private let logoImageView = UIImageView()
    private let cameraOverlay = UIImageView()
    private let previewProductLabel = UILabel()
    private let previewSupplierLabel = UILabel()
    private let previewInvoiceLabel = UILabel()
    
    private let previewPriceCapsule = UIView()
    private let previewPriceLabel = UILabel()
    
    private let previewQuantityCapsule = UIView()
    private let previewQuantityLabel = UILabel()
    
    private let previewTotalCapsule = UIView()
    private let previewTotalLabel = UILabel()
    private var selectedLogoImage: UIImage? {
        didSet {
            updateLogoUI()
        }
    }
    
    // Form Inputs
    private let productSelectButton = UIButton(type: .custom)
    private let addProductButton = UIButton(type: .custom)
    private var selectedProductName: String? {
        didSet {
            updateProductSelectionUI()
            inputsChanged()
        }
    }
    private var availableProducts: [Product] = []
    
    // Custom Dropdown Properties
    private var customDropdownView: UIView?
    private var dropdownOverlay: UIView?
    private var productTableView: UITableView?
    private var productSearchBar: UITextField?
    private var filteredProducts: [Product] = []
    
    private let proveedorField = UITextField()
    private let cantidadField = UITextField()
    private let precioUnitarioField = UITextField()
    private let facturaField = UITextField()
    private let notasField = UITextField()
    
    private let saveButton = UIButton(type: .custom)
    private let gradientLayer = CAGradientLayer()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupLayout()
        restorePreservedInputsIfNeeded()
        loadCompraDataIfNeeded()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
    }
    
    private func setupUI() {
        // Background
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
        
        title = "Registrar Compra"
        
        // Scroll & Stack Views
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .vertical
        stackView.spacing = 16
        
        view.addSubview(scrollView)
        scrollView.addSubview(stackView)
        
        // Setup Canvas Preview View
        setupPreviewCanvas()
        
        // Setup Input Fields
        styleProductSelectButton()
        styleAddProductButton()
        styleField(proveedorField, placeholder: "Nombre del Proveedor", keyboardType: .default)
        styleField(cantidadField, placeholder: "Cantidad de unidades", keyboardType: .numberPad)
        styleField(precioUnitarioField, placeholder: "Precio Unitario (S/)", keyboardType: .decimalPad)
        styleField(facturaField, placeholder: "Número de Factura (Opcional)", keyboardType: .default)
        styleField(notasField, placeholder: "Notas o Comentarios (Opcional)", keyboardType: .default)
        
        proveedorField.addTarget(self, action: #selector(inputsChanged), for: .editingChanged)
        cantidadField.addTarget(self, action: #selector(inputsChanged), for: .editingChanged)
        precioUnitarioField.addTarget(self, action: #selector(inputsChanged), for: .editingChanged)
        facturaField.addTarget(self, action: #selector(inputsChanged), for: .editingChanged)
        
        // Save Button
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.setTitle("Registrar Abastecimiento", for: .normal)
        saveButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.backgroundColor = UIColor.premiumAccentGreen
        saveButton.layer.cornerRadius = 14
        saveButton.addTarget(self, action: #selector(handleSave), for: .touchUpInside)
        
        // Button glow
        saveButton.layer.shadowColor = UIColor.premiumAccentGreen.cgColor
        saveButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        saveButton.layer.shadowRadius = 8
        saveButton.layer.shadowOpacity = 0.3
        
        let productStack = UIStackView()
        productStack.axis = .horizontal
        productStack.spacing = 12
        productStack.translatesAutoresizingMaskIntoConstraints = false
        productStack.addArrangedSubview(productSelectButton)
        productStack.addArrangedSubview(addProductButton)
        
        stackView.addArrangedSubview(previewCardView)
        stackView.addArrangedSubview(productStack)
        stackView.addArrangedSubview(proveedorField)
        
        let rowStack = UIStackView()
        rowStack.axis = .horizontal
        rowStack.spacing = 12
        rowStack.distribution = .fillEqually
        rowStack.addArrangedSubview(cantidadField)
        rowStack.addArrangedSubview(precioUnitarioField)
        stackView.addArrangedSubview(rowStack)
        
        stackView.addArrangedSubview(facturaField)
        stackView.addArrangedSubview(notasField)
        
        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: 8).isActive = true
        stackView.addArrangedSubview(spacer)
        
        stackView.addArrangedSubview(saveButton)
    }
    
    private func setupLayout() {
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            stackView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            stackView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            stackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            stackView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            
            saveButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }
    
    private func setupPreviewCanvas() {
        previewCardView.backgroundColor = UIColor.premiumGlassBg
        previewCardView.layer.cornerRadius = 18
        previewCardView.layer.borderWidth = 1
        previewCardView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        previewCardView.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.heightAnchor.constraint(equalToConstant: 120).isActive = true
        
        // Logo image view setup
        logoImageView.layer.cornerRadius = 18
        logoImageView.layer.borderWidth = 1
        logoImageView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        logoImageView.backgroundColor = UIColor.premiumGlassBg
        logoImageView.clipsToBounds = true
        logoImageView.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(logoImageView)
        
        // Make logo image view interactive
        logoImageView.isUserInteractionEnabled = true
        let logoTapGesture = UITapGestureRecognizer(target: self, action: #selector(handleSelectLogoTap))
        logoImageView.addGestureRecognizer(logoTapGesture)
        
        // Camera Overlay indicator
        cameraOverlay.image = UIImage(systemName: "camera.circle.fill")
        cameraOverlay.tintColor = .white
        cameraOverlay.backgroundColor = UIColor.premiumAccentPurple
        cameraOverlay.layer.cornerRadius = 12
        cameraOverlay.clipsToBounds = true
        cameraOverlay.isUserInteractionEnabled = false
        cameraOverlay.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(cameraOverlay)
        
        // Left Info Stack
        let infoStack = UIStackView()
        infoStack.axis = .vertical
        infoStack.alignment = .leading
        infoStack.spacing = 4
        infoStack.translatesAutoresizingMaskIntoConstraints = false
        
        previewSupplierLabel.text = "No asignado"
        previewSupplierLabel.textColor = UIColor.premiumTextPrimary
        previewSupplierLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        
        previewProductLabel.text = "Producto"
        previewProductLabel.textColor = UIColor.premiumTextSecondary
        previewProductLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        
        previewInvoiceLabel.textColor = UIColor.premiumTextSecondary
        previewInvoiceLabel.font = UIFont.systemFont(ofSize: 11, weight: .regular)
        previewInvoiceLabel.isHidden = true
        
        infoStack.addArrangedSubview(previewSupplierLabel)
        infoStack.addArrangedSubview(previewProductLabel)
        infoStack.addArrangedSubview(previewInvoiceLabel)
        previewCardView.addSubview(infoStack)
        
        // Right Values Stack (containing Capsules/Pills)
        let valuesStack = UIStackView()
        valuesStack.axis = .vertical
        valuesStack.alignment = .trailing
        valuesStack.spacing = 6
        valuesStack.translatesAutoresizingMaskIntoConstraints = false
        
        // Price Capsule
        previewPriceCapsule.backgroundColor = UIColor.premiumAccentGreen.withAlphaComponent(0.12)
        previewPriceCapsule.layer.cornerRadius = 12
        previewPriceCapsule.layer.borderWidth = 1
        previewPriceCapsule.layer.borderColor = UIColor.premiumAccentGreen.withAlphaComponent(0.25).cgColor
        previewPriceCapsule.translatesAutoresizingMaskIntoConstraints = false
        
        previewPriceLabel.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        previewPriceLabel.textColor = UIColor.premiumAccentGreen
        previewPriceLabel.text = "S/ 0.00"
        previewPriceLabel.textAlignment = .center
        previewPriceLabel.adjustsFontSizeToFitWidth = true
        previewPriceLabel.minimumScaleFactor = 0.7
        previewPriceLabel.translatesAutoresizingMaskIntoConstraints = false
        previewPriceCapsule.addSubview(previewPriceLabel)
        
        // Quantity Capsule
        previewQuantityCapsule.backgroundColor = UIColor.premiumGlassBg
        previewQuantityCapsule.layer.cornerRadius = 12
        previewQuantityCapsule.layer.borderWidth = 1
        previewQuantityCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        previewQuantityCapsule.translatesAutoresizingMaskIntoConstraints = false
        
        previewQuantityLabel.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        previewQuantityLabel.textColor = UIColor.premiumTextPrimary
        previewQuantityLabel.text = "0 ud"
        previewQuantityLabel.textAlignment = .center
        previewQuantityLabel.adjustsFontSizeToFitWidth = true
        previewQuantityLabel.minimumScaleFactor = 0.7
        previewQuantityLabel.translatesAutoresizingMaskIntoConstraints = false
        previewQuantityCapsule.addSubview(previewQuantityLabel)
        
        // Total Capsule
        previewTotalCapsule.backgroundColor = UIColor.premiumAccentCyan.withAlphaComponent(0.15)
        previewTotalCapsule.layer.cornerRadius = 12
        previewTotalCapsule.layer.borderWidth = 1
        previewTotalCapsule.layer.borderColor = UIColor.premiumAccentCyan.withAlphaComponent(0.3).cgColor
        previewTotalCapsule.translatesAutoresizingMaskIntoConstraints = false
        
        previewTotalLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        previewTotalLabel.textColor = UIColor.premiumAccentCyan
        previewTotalLabel.text = "S/ 0.00"
        previewTotalLabel.textAlignment = .center
        previewTotalLabel.adjustsFontSizeToFitWidth = true
        previewTotalLabel.minimumScaleFactor = 0.7
        previewTotalLabel.translatesAutoresizingMaskIntoConstraints = false
        previewTotalCapsule.addSubview(previewTotalLabel)
        
        valuesStack.addArrangedSubview(previewPriceCapsule)
        valuesStack.addArrangedSubview(previewQuantityCapsule)
        valuesStack.addArrangedSubview(previewTotalCapsule)
        previewCardView.addSubview(valuesStack)
        
        NSLayoutConstraint.activate([
            logoImageView.leadingAnchor.constraint(equalTo: previewCardView.leadingAnchor, constant: 16),
            logoImageView.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            logoImageView.widthAnchor.constraint(equalToConstant: 80),
            logoImageView.heightAnchor.constraint(equalToConstant: 80),
            
            cameraOverlay.trailingAnchor.constraint(equalTo: logoImageView.trailingAnchor, constant: 4),
            cameraOverlay.bottomAnchor.constraint(equalTo: logoImageView.bottomAnchor, constant: 4),
            cameraOverlay.widthAnchor.constraint(equalToConstant: 24),
            cameraOverlay.heightAnchor.constraint(equalToConstant: 24),
            
            infoStack.leadingAnchor.constraint(equalTo: logoImageView.trailingAnchor, constant: 16),
            infoStack.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            infoStack.trailingAnchor.constraint(lessThanOrEqualTo: valuesStack.leadingAnchor, constant: -8),
            
            valuesStack.trailingAnchor.constraint(equalTo: previewCardView.trailingAnchor, constant: -16),
            valuesStack.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            
            // Price Capsule Content
            previewPriceLabel.centerXAnchor.constraint(equalTo: previewPriceCapsule.centerXAnchor),
            previewPriceLabel.centerYAnchor.constraint(equalTo: previewPriceCapsule.centerYAnchor),
            previewPriceLabel.leadingAnchor.constraint(equalTo: previewPriceCapsule.leadingAnchor, constant: 6),
            previewPriceLabel.trailingAnchor.constraint(equalTo: previewPriceCapsule.trailingAnchor, constant: -6),
            previewPriceCapsule.widthAnchor.constraint(equalToConstant: 100),
            previewPriceCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            // Quantity Capsule Content
            previewQuantityLabel.centerXAnchor.constraint(equalTo: previewQuantityCapsule.centerXAnchor),
            previewQuantityLabel.centerYAnchor.constraint(equalTo: previewQuantityCapsule.centerYAnchor),
            previewQuantityLabel.leadingAnchor.constraint(equalTo: previewQuantityCapsule.leadingAnchor, constant: 6),
            previewQuantityLabel.trailingAnchor.constraint(equalTo: previewQuantityCapsule.trailingAnchor, constant: -6),
            previewQuantityCapsule.widthAnchor.constraint(equalToConstant: 100),
            previewQuantityCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            // Total Capsule Content
            previewTotalLabel.centerXAnchor.constraint(equalTo: previewTotalCapsule.centerXAnchor),
            previewTotalLabel.centerYAnchor.constraint(equalTo: previewTotalCapsule.centerYAnchor),
            previewTotalLabel.leadingAnchor.constraint(equalTo: previewTotalCapsule.leadingAnchor, constant: 6),
            previewTotalLabel.trailingAnchor.constraint(equalTo: previewTotalCapsule.trailingAnchor, constant: -6),
            previewTotalCapsule.widthAnchor.constraint(equalToConstant: 100),
            previewTotalCapsule.heightAnchor.constraint(equalToConstant: 24)
        ])
        
        updateLogoUI()
    }
    
    private func styleField(_ field: UITextField, placeholder: String, keyboardType: UIKeyboardType) {
        field.translatesAutoresizingMaskIntoConstraints = false
        field.backgroundColor = UIColor.premiumGlassBg
        field.layer.cornerRadius = 12
        field.layer.borderWidth = 1
        field.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        field.textColor = UIColor.premiumTextPrimary
        field.font = UIFont.systemFont(ofSize: 14)
        field.keyboardType = keyboardType
        field.delegate = self
        field.disableAutocorrectAndAssistant()
        field.heightAnchor.constraint(equalToConstant: 46).isActive = true
        
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: UIColor.premiumTextSecondary]
        )
        
        let padding = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 46))
        field.leftView = padding
        field.leftViewMode = .always
    }
    
    @objc private func inputsChanged() {
        let name = selectedProductName ?? ""
        let supplier = proveedorField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let invoice = facturaField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        previewProductLabel.text = name.isEmpty ? "Producto" : name
        previewSupplierLabel.text = supplier.isEmpty ? "No asignado" : supplier
        
        if invoice.isEmpty {
            previewInvoiceLabel.isHidden = true
        } else {
            previewInvoiceLabel.text = "Factura: \(invoice)"
            previewInvoiceLabel.isHidden = false
        }
        
        let qtyText = cantidadField.text ?? ""
        let qty = Double(qtyText) ?? 0
        previewQuantityLabel.text = qty > 0 ? "\(Int(qty)) ud" : "0 ud"
        
        let priceText = precioUnitarioField.text ?? ""
        let price = Double(priceText) ?? 0
        previewPriceLabel.text = price > 0 ? String(format: "S/ %.2f", price) : "S/ 0.00"
        
        let total = qty * price
        previewTotalLabel.text = total > 0 ? String(format: "S/ %.2f", total) : "S/ 0.00"
    }
    
    @objc private func handleSave() {
        guard let producto = selectedProductName, !producto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            showError("Debe seleccionar un producto.")
            return
        }
        guard let proveedor = proveedorField.text, !proveedor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            showError("El nombre del proveedor es obligatorio.")
            return
        }
        
        let qtyText = cantidadField.text ?? ""
        guard let qty = Int32(qtyText), qty > 0 else {
            showError("La cantidad debe ser un número entero mayor a cero.")
            return
        }
        
        let priceText = precioUnitarioField.text ?? ""
        guard let price = Double(priceText), price > 0 else {
            showError("El precio unitario debe ser mayor a cero.")
            return
        }
        
        let context = PersistenceController.shared.container.viewContext
        let compra = compraToEdit ?? Compra(context: context)
        if compraToEdit == nil {
            compra.id = UUID()
            compra.fechaCompra = Date()
        }
        compra.producto = producto
        compra.proveedor = proveedor
        compra.cantidad = qty
        compra.precioUnitario = price
        compra.total = Double(qty) * price
        compra.numeroFactura = facturaField.text?.isEmpty == false ? facturaField.text : nil
        compra.notas = notasField.text?.isEmpty == false ? notasField.text : nil
        
        if let logo = selectedLogoImage {
            compra.logoProveedor = logo.jpegData(compressionQuality: 0.8)
        } else {
            compra.logoProveedor = nil
        }
        
        do {
            try context.save()
            AuditLogger.shared.log(action: "Registro de Compra", details: "Compra registrada: \(qty)x \(producto) de \(proveedor) por un total de \(currency(Double(qty) * price))", username: SessionManager.shared.currentUsername, context: context)
            NotificationCenter.default.post(name: NSNotification.Name("PurchaseSavedNotification"), object: nil)
            
            let successAlert = UIAlertController(title: "Éxito", message: "Compra guardada correctamente.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                self?.dismiss(animated: true)
            })
            present(successAlert, animated: true)
        } catch {
            showError("Error al guardar: \(error.localizedDescription)")
        }
    }
    
    private func loadCompraDataIfNeeded() {
        guard let compra = compraToEdit else { return }
        
        title = "Editar Compra"
        selectedProductName = compra.producto
        proveedorField.text = compra.proveedor
        cantidadField.text = "\(compra.cantidad)"
        precioUnitarioField.text = String(format: "%.2f", compra.precioUnitario)
        facturaField.text = compra.numeroFactura
        notasField.text = compra.notas
        
        if let data = compra.logoProveedor, let image = UIImage(data: data) {
            selectedLogoImage = image
        } else {
            selectedLogoImage = nil
        }
        
        previewProductLabel.text = compra.producto
        previewSupplierLabel.text = compra.proveedor
        previewTotalLabel.text = currency(compra.total)
        
        saveButton.setTitle("Guardar Cambios", for: .normal)
        saveButton.backgroundColor = UIColor.premiumAccentCyan
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.layer.shadowColor = UIColor.premiumAccentCyan.cgColor
    }
    
    private func styleProductSelectButton() {
        productSelectButton.translatesAutoresizingMaskIntoConstraints = false
        productSelectButton.backgroundColor = UIColor.premiumGlassBg
        productSelectButton.layer.cornerRadius = 12
        productSelectButton.layer.borderWidth = 1
        productSelectButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        productSelectButton.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        
        let chevronConfig = UIImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        let chevronImage = UIImage(systemName: "chevron.down", withConfiguration: chevronConfig)
        productSelectButton.setImage(chevronImage, for: .normal)
        productSelectButton.tintColor = UIColor.premiumTextSecondary
        
        productSelectButton.contentHorizontalAlignment = .fill
        
        if #available(iOS 15.0, *) {
            var config = UIButton.Configuration.plain()
            config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 14)
            config.imagePlacement = .trailing
            productSelectButton.configuration = config
        } else {
            productSelectButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 14)
            productSelectButton.imageEdgeInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        }
        
        productSelectButton.heightAnchor.constraint(equalToConstant: 46).isActive = true
        productSelectButton.addTarget(self, action: #selector(handleProductSelectTap), for: .touchUpInside)
        
        updateProductSelectionUI()
    }
    
    private func styleAddProductButton() {
        addProductButton.translatesAutoresizingMaskIntoConstraints = false
        addProductButton.backgroundColor = UIColor.premiumGlassBg
        addProductButton.layer.cornerRadius = 23
        addProductButton.layer.borderWidth = 1
        addProductButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        addProductButton.tintColor = UIColor.premiumTextPrimary
        
        let plusConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)
        addProductButton.setImage(UIImage(systemName: "plus", withConfiguration: plusConfig), for: .normal)
        addProductButton.addTarget(self, action: #selector(handleAddProductTap), for: .touchUpInside)
        
        NSLayoutConstraint.activate([
            addProductButton.widthAnchor.constraint(equalToConstant: 46),
            addProductButton.heightAnchor.constraint(equalToConstant: 46)
        ])
    }
    
    private func updateLogoUI() {
        if let image = selectedLogoImage {
            logoImageView.image = image
            logoImageView.contentMode = .scaleAspectFill
            logoImageView.tintColor = nil
        } else {
            let config = UIImage.SymbolConfiguration(pointSize: 32, weight: .regular)
            logoImageView.image = UIImage(systemName: "building.2.fill", withConfiguration: config)
            logoImageView.contentMode = .center
            logoImageView.tintColor = UIColor.premiumTextSecondary
        }
    }
    
    @objc private func handleSelectLogoTap() {
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        present(picker, animated: true, completion: nil)
    }
    
    private func loadAvailableProducts() {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Product>(entityName: "Product")
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            availableProducts = try context.fetch(request)
        } catch {
            print("Error loading products: \(error)")
            availableProducts = []
        }
    }
    
    private func updateProductSelectionUI() {
        let title = selectedProductName ?? "Seleccionar Producto"
        let color = selectedProductName == nil ? UIColor.premiumTextSecondary : UIColor.premiumTextPrimary
        
        productSelectButton.setTitle(title, for: .normal)
        productSelectButton.setTitleColor(color, for: .normal)
    }
    
    @objc private func handleProductSelectTap() {
        showProductDropdown()
    }
    
    private func showProductDropdown() {
        if customDropdownView != nil {
            dismissProductDropdown()
            return
        }
        
        loadAvailableProducts()
        filteredProducts = availableProducts
        
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = .clear
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissProductDropdown))
        overlay.addGestureRecognizer(tapGesture)
        view.addSubview(overlay)
        self.dropdownOverlay = overlay
        
        let dropdown = UIView()
        dropdown.backgroundColor = UIColor.premiumSoft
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
        titleLabel.text = "Seleccionar Producto"
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        dropdown.addSubview(titleLabel)
        
        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeButton.tintColor = UIColor.premiumTextSecondary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(dismissProductDropdown), for: .touchUpInside)
        dropdown.addSubview(closeButton)
        
        let searchBar = UITextField()
        searchBar.placeholder = "Buscar producto..."
        searchBar.textColor = UIColor.premiumTextPrimary
        searchBar.backgroundColor = UIColor.premiumGlassBg
        searchBar.layer.cornerRadius = 10
        searchBar.layer.borderWidth = 1
        searchBar.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        searchBar.font = UIFont.systemFont(ofSize: 13)
        searchBar.disableAutocorrectAndAssistant()
        searchBar.autocapitalizationType = .none
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        
        searchBar.attributedPlaceholder = NSAttributedString(
            string: "Buscar producto...",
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
        
        searchBar.addTarget(self, action: #selector(productSearchChanged(_:)), for: .editingChanged)
        dropdown.addSubview(searchBar)
        self.productSearchBar = searchBar
        
        let tableView = UITableView()
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = UIColor.premiumGlassBorder
        tableView.rowHeight = 46
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "ProductSelectCell")
        dropdown.addSubview(tableView)
        self.productTableView = tableView
        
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
        
        dropdown.transform = CGAffineTransform(translationX: 0, y: view.frame.height * 0.55)
        UIView.animate(withDuration: 0.25, delay: 0, options: .curveEaseOut, animations: {
            dropdown.transform = .identity
        }, completion: nil)
    }
    
    @objc private func dismissProductDropdown() {
        guard let dropdown = customDropdownView else { return }
        
        UIView.animate(withDuration: 0.2, animations: {
            dropdown.transform = CGAffineTransform(translationX: 0, y: self.view.frame.height * 0.55)
        }) { _ in
            dropdown.removeFromSuperview()
            self.dropdownOverlay?.removeFromSuperview()
            self.customDropdownView = nil
            self.dropdownOverlay = nil
            self.productTableView = nil
            self.productSearchBar = nil
        }
    }
    
    @objc private func productSearchChanged(_ textField: UITextField) {
        let query = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if query.isEmpty {
            filteredProducts = availableProducts
        } else {
            filteredProducts = availableProducts.filter { product in
                (product.name ?? "").localizedCaseInsensitiveContains(query)
            }
        }
        productTableView?.reloadData()
    }
    
    @objc private func handleAddProductTap() {
        PurchaseFlowManager.shared.isCreatingProductForPurchase = true
        PurchaseFlowManager.shared.preservedProveedor = proveedorField.text
        PurchaseFlowManager.shared.preservedCantidad = cantidadField.text
        PurchaseFlowManager.shared.preservedPrecioUnitario = precioUnitarioField.text
        PurchaseFlowManager.shared.preservedFactura = facturaField.text
        PurchaseFlowManager.shared.preservedNotas = notasField.text
        PurchaseFlowManager.shared.preservedLogoImage = selectedLogoImage
        
        let presentingVC = self.presentingViewController
        dismiss(animated: true) {
            if let nav = presentingVC as? UINavigationController {
                if let listaComprasVC = nav.viewControllers.last as? ListaComprasViewController {
                    listaComprasVC.triggerProductSubflow()
                } else if let listaComprasVC = nav.topViewController as? ListaComprasViewController {
                    listaComprasVC.triggerProductSubflow()
                }
            } else if let listaComprasVC = presentingVC as? ListaComprasViewController {
                listaComprasVC.triggerProductSubflow()
            } else if let tab = presentingVC as? UITabBarController,
                      let nav = tab.selectedViewController as? UINavigationController,
                      let listaComprasVC = nav.viewControllers.last as? ListaComprasViewController {
                listaComprasVC.triggerProductSubflow()
            }
        }
    }
    
    private func restorePreservedInputsIfNeeded() {
        if PurchaseFlowManager.shared.isCreatingProductForPurchase || PurchaseFlowManager.shared.shouldReopenPurchaseForm {
            if let prov = PurchaseFlowManager.shared.preservedProveedor {
                proveedorField.text = prov
            }
            if let cant = PurchaseFlowManager.shared.preservedCantidad {
                cantidadField.text = cant
            }
            if let prec = PurchaseFlowManager.shared.preservedPrecioUnitario {
                precioUnitarioField.text = prec
            }
            if let fact = PurchaseFlowManager.shared.preservedFactura {
                facturaField.text = fact
            }
            if let not = PurchaseFlowManager.shared.preservedNotas {
                notasField.text = not
            }
            if let logo = PurchaseFlowManager.shared.preservedLogoImage {
                selectedLogoImage = logo
            }
            
            if let newlyCreated = PurchaseFlowManager.shared.newlyCreatedProductName {
                selectedProductName = newlyCreated
            }
            
            PurchaseFlowManager.shared.clear()
            
            inputsChanged()
        }
    }
    
    private func showError(_ message: String) {
        let alert = UIAlertController(title: "Formulario Inválido", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Entendido", style: .default))
        present(alert, animated: true)
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if #available(iOS 13.0, *), traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            updateDynamicColors()
        }
    }
    
    private func updateDynamicColors() {
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        
        previewCardView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        logoImageView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        previewQuantityCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        productSelectButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        addProductButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        proveedorField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        cantidadField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        precioUnitarioField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        facturaField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        notasField.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        if let dropdown = customDropdownView {
            dropdown.backgroundColor = UIColor.premiumSoft
        }
        if let searchBar = productSearchBar {
            searchBar.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        }
        productTableView?.separatorColor = UIColor.premiumGlassBorder
        productTableView?.reloadData()
        
        // Re-trigger layout/setup modifications for placeholder styling in fields
        let fields = [proveedorField, cantidadField, precioUnitarioField, facturaField, notasField]
        let placeholders = [
            "Nombre del Proveedor",
            "Cantidad de unidades",
            "Precio Unitario (S/)",
            "Número de Factura (Opcional)",
            "Notas o Comentarios (Opcional)"
        ]
        for (i, field) in fields.enumerated() {
            field.attributedPlaceholder = NSAttributedString(
                string: placeholders[i],
                attributes: [.foregroundColor: UIColor.premiumTextSecondary]
            )
        }
        
        updateProductSelectionUI()
        updateLogoUI()
    }
}

extension FormularioCompraViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredProducts.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ProductSelectCell", for: indexPath)
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        
        let product = filteredProducts[indexPath.row]
        let name = product.name ?? ""
        
        cell.textLabel?.text = name
        cell.textLabel?.textColor = UIColor.premiumTextPrimary
        cell.textLabel?.font = UIFont.systemFont(ofSize: 14)
        
        if selectedProductName == name {
            cell.textLabel?.textColor = UIColor.premiumAccentCyan
            cell.accessoryType = .checkmark
            cell.tintColor = UIColor.premiumAccentCyan
        } else {
            cell.accessoryType = .none
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let selectedProduct = filteredProducts[indexPath.row]
        self.selectedProductName = selectedProduct.name
        dismissProductDropdown()
    }
}

extension FormularioCompraViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        if let editedImage = info[.editedImage] as? UIImage {
            self.selectedLogoImage = editedImage
        } else if let originalImage = info[.originalImage] as? UIImage {
            self.selectedLogoImage = originalImage
        }
        picker.dismiss(animated: true, completion: nil)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
    }
}
