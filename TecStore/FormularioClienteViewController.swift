//  PANTALLA UIKIT: FormularioClienteViewController
//  Formulario de Creación/Edición de Clientes en UIKit conectado al Storyboard.
//

import UIKit
import CoreData

class FormularioClienteViewController: UIViewController, UITextFieldDelegate {

    var customerToEdit: Customer?
    
    // Outlets de Storyboard
    @IBOutlet weak var namesField: UITextField!
    @IBOutlet weak var lastNamesField: UITextField!
    @IBOutlet weak var dniField: UITextField!
    @IBOutlet weak var phoneField: UITextField!
    @IBOutlet weak var emailField: UITextField!
    @IBOutlet weak var addressField: UITextField!
    @IBOutlet weak var statusSegmented: UISegmentedControl!
    @IBOutlet weak var saveButton: UIButton!
    
    private let statuses = ["Activo", "Pendiente", "Inactivo"]
    private let gradientLayer = CAGradientLayer()

    // Programmatic UI Container Views
    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    // Card Preview Components (Canvas)
    private let previewCardView = UIView()
    private let previewImageView = UIImageView()
    private let previewNamesLabel = UILabel()
    private let previewApellidosLabel = UILabel()
    private let previewCorreoLabel = UILabel()
    private let previewDireccionLabel = UILabel()
    
    private let previewStatusBadgeLabel = UILabel()
    private let previewDniCapsule = UIView()
    private let previewDniLabel = UILabel()
    private let previewPhoneCapsule = UIView()
    private let previewPhoneLabel = UILabel()
    private let imageProcessingSpinner = UIActivityIndicatorView(style: .medium)

    // Image Selection States
    private var selectedImage: UIImage?
    private var pickedImageExtension = "jpg"
    private var temporarilyPickedImage: UIImage?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupLayout()
        loadCustomerDataIfNeeded()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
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
        
        title = customerToEdit == nil ? "Nuevo Cliente" : "Editar Cliente"
        navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
        navigationController?.navigationBar.titleTextAttributes = [NSAttributedString.Key.foregroundColor: UIColor.premiumTextPrimary]
        
        // Estilizar campos de Storyboard
        styleField(namesField, placeholder: "Nombres", keyboardType: .default)
        styleField(lastNamesField, placeholder: "Apellidos", keyboardType: .default)
        styleField(dniField, placeholder: "DNI (8 dígitos)", keyboardType: .numberPad)
        styleField(phoneField, placeholder: "Teléfono", keyboardType: .phonePad)
        styleField(emailField, placeholder: "Correo Electrónico", keyboardType: .emailAddress)
        styleField(addressField, placeholder: "Dirección", keyboardType: .default)
        
        // Estilizar Segmented Control
        statusSegmented.selectedSegmentTintColor = UIColor.premiumAccentCyan
        statusSegmented.setTitleTextAttributes([.foregroundColor: UIColor.premiumTextPrimary], for: .selected)
        statusSegmented.setTitleTextAttributes([.foregroundColor: UIColor.premiumTextSecondary], for: .normal)
        statusSegmented.backgroundColor = UIColor.premiumGlassBg
        
        // Botón Guardar
        saveButton.setTitle(customerToEdit == nil ? "Registrar Cliente" : "Guardar Cambios", for: .normal)
        saveButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.backgroundColor = UIColor.premiumAccentCyan
        saveButton.layer.cornerRadius = 14
        
        // Glowing shadow
        saveButton.layer.shadowColor = UIColor.premiumAccentCyan.cgColor
        saveButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        saveButton.layer.shadowRadius = 8
        saveButton.layer.shadowOpacity = 0.25
        
        saveButton.addTarget(self, action: #selector(handleSave), for: .touchUpInside)

        // Listeners for real-time preview updates
        namesField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        lastNamesField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        dniField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        phoneField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        emailField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        addressField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        statusSegmented.addTarget(self, action: #selector(updatePreviewCard), for: .valueChanged)
        
        // Buscar todas las etiquetas y hacerlas blancas
        styleLabelsInView(view)
    }
    
    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        view.addSubview(scrollView)
        
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .vertical
        stackView.spacing = 14
        stackView.alignment = .fill
        stackView.distribution = .fill
        scrollView.addSubview(stackView)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: presentingViewController != nil ? 44 : 16),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            
            stackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stackView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])
        
        // 1. Add Canvas
        setupPreviewCard()
        stackView.addArrangedSubview(previewCardView)
        
        // Spacer between Canvas and Inputs
        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.heightAnchor.constraint(equalToConstant: 6).isActive = true
        stackView.addArrangedSubview(spacer)
        
        // 2. Add text fields
        stackView.addArrangedSubview(namesField)
        stackView.addArrangedSubview(lastNamesField)
        stackView.addArrangedSubview(dniField)
        stackView.addArrangedSubview(phoneField)
        stackView.addArrangedSubview(emailField)
        stackView.addArrangedSubview(addressField)
        
        // 3. Add Status Segmented Row
        let statusTitleLabel = UILabel()
        statusTitleLabel.text = "Estado del Cliente"
        statusTitleLabel.textColor = UIColor.premiumTextPrimary
        statusTitleLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        statusTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        stackView.addArrangedSubview(statusTitleLabel)
        
        statusSegmented.translatesAutoresizingMaskIntoConstraints = false
        statusSegmented.clearConstraints()
        NSLayoutConstraint.activate([
            statusSegmented.heightAnchor.constraint(equalToConstant: 36)
        ])
        stackView.addArrangedSubview(statusSegmented)
        
        // Spacer before Save button
        let buttonSpacer = UIView()
        buttonSpacer.translatesAutoresizingMaskIntoConstraints = false
        buttonSpacer.heightAnchor.constraint(equalToConstant: 12).isActive = true
        stackView.addArrangedSubview(buttonSpacer)
        
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.clearConstraints()
        NSLayoutConstraint.activate([
            saveButton.heightAnchor.constraint(equalToConstant: 50)
        ])
        stackView.addArrangedSubview(saveButton)
        
        // Hide other storyboard elements to avoid duplicates
        for subview in view.subviews {
            if subview !== scrollView {
                subview.isHidden = true
            }
        }
    }

    private func setupPreviewCard() {
        previewCardView.backgroundColor = UIColor.premiumGlassBg
        previewCardView.layer.cornerRadius = 20
        previewCardView.layer.borderWidth = 1
        previewCardView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        previewCardView.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.clipsToBounds = true
        
        previewCardView.heightAnchor.constraint(equalToConstant: 128).isActive = true
        
        // 1. Circular Image View on the Left (Inset from boundaries)
        previewImageView.translatesAutoresizingMaskIntoConstraints = false
        previewImageView.contentMode = .scaleAspectFill
        previewImageView.tintColor = UIColor.premiumAccentCyan
        previewImageView.layer.cornerRadius = 48
        previewImageView.clipsToBounds = true
        previewImageView.backgroundColor = UIColor.premiumSoft
        previewCardView.addSubview(previewImageView)
        
        // Camera Overlay (Red edit circle indicator at bottom-right of image)
        let cameraOverlay = UIImageView(image: UIImage(systemName: "camera.circle.fill"))
        cameraOverlay.tintColor = .white
        cameraOverlay.backgroundColor = UIColor.premiumAccentRed
        cameraOverlay.layer.cornerRadius = 12
        cameraOverlay.clipsToBounds = true
        cameraOverlay.isUserInteractionEnabled = false
        cameraOverlay.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(cameraOverlay)
        
        // 2. Right side vertical stack of 3 pills (Estado, DNI, Número)
        let rightStack = UIStackView()
        rightStack.axis = .vertical
        rightStack.spacing = 6
        rightStack.alignment = .trailing
        rightStack.distribution = .fillEqually
        rightStack.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(rightStack)
        
        // Pill 1: Estado (Badge Label)
        previewStatusBadgeLabel.translatesAutoresizingMaskIntoConstraints = false
        previewStatusBadgeLabel.font = UIFont.systemFont(ofSize: 9, weight: .bold)
        previewStatusBadgeLabel.textColor = .white
        previewStatusBadgeLabel.textAlignment = .center
        previewStatusBadgeLabel.layer.cornerRadius = 12
        previewStatusBadgeLabel.clipsToBounds = true
        rightStack.addArrangedSubview(previewStatusBadgeLabel)
        
        // Pill 2: DNI (Capsule)
        previewDniCapsule.backgroundColor = UIColor.premiumSoft
        previewDniCapsule.layer.cornerRadius = 12
        previewDniCapsule.layer.borderWidth = 1
        previewDniCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        previewDniCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(previewDniCapsule)
        
        previewDniLabel.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        previewDniLabel.textColor = UIColor.premiumAccentCyan
        previewDniLabel.translatesAutoresizingMaskIntoConstraints = false
        previewDniLabel.numberOfLines = 1
        previewDniLabel.textAlignment = .center
        previewDniCapsule.addSubview(previewDniLabel)
        
        // Pill 3: Número (Capsule)
        previewPhoneCapsule.backgroundColor = UIColor.premiumSoft
        previewPhoneCapsule.layer.cornerRadius = 12
        previewPhoneCapsule.layer.borderWidth = 1
        previewPhoneCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        previewPhoneCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(previewPhoneCapsule)
        
        previewPhoneLabel.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        previewPhoneLabel.textColor = UIColor.premiumTextSecondary
        previewPhoneLabel.translatesAutoresizingMaskIntoConstraints = false
        previewPhoneLabel.numberOfLines = 1
        previewPhoneLabel.textAlignment = .center
        previewPhoneCapsule.addSubview(previewPhoneLabel)
        
        // 3. Middle Column Content Stack (Nombres, Apellidos, Correo, Dirección)
        let middleStack = UIStackView()
        middleStack.axis = .vertical
        middleStack.spacing = 3
        middleStack.alignment = .leading
        middleStack.distribution = .fill
        middleStack.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(middleStack)
        
        previewNamesLabel.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        previewNamesLabel.textColor = UIColor.premiumTextPrimary
        previewNamesLabel.text = "Nombres"
        previewNamesLabel.translatesAutoresizingMaskIntoConstraints = false
        previewNamesLabel.numberOfLines = 1
        middleStack.addArrangedSubview(previewNamesLabel)
        
        previewApellidosLabel.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        previewApellidosLabel.textColor = UIColor.premiumTextPrimary
        previewApellidosLabel.text = "Apellidos"
        previewApellidosLabel.translatesAutoresizingMaskIntoConstraints = false
        previewApellidosLabel.numberOfLines = 1
        middleStack.addArrangedSubview(previewApellidosLabel)
        
        previewCorreoLabel.font = UIFont.systemFont(ofSize: 11)
        previewCorreoLabel.textColor = UIColor.premiumTextSecondary
        previewCorreoLabel.text = "Correo"
        previewCorreoLabel.numberOfLines = 1
        previewCorreoLabel.lineBreakMode = .byTruncatingTail
        previewCorreoLabel.translatesAutoresizingMaskIntoConstraints = false
        middleStack.addArrangedSubview(previewCorreoLabel)
        
        previewDireccionLabel.font = UIFont.systemFont(ofSize: 11)
        previewDireccionLabel.textColor = UIColor.premiumTextSecondary
        previewDireccionLabel.text = "Dirección"
        previewDireccionLabel.numberOfLines = 1
        previewDireccionLabel.lineBreakMode = .byTruncatingTail
        previewDireccionLabel.translatesAutoresizingMaskIntoConstraints = false
        middleStack.addArrangedSubview(previewDireccionLabel)
        
        // Constraints
        NSLayoutConstraint.activate([
            previewImageView.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            previewImageView.leadingAnchor.constraint(equalTo: previewCardView.leadingAnchor, constant: 16),
            previewImageView.widthAnchor.constraint(equalToConstant: 96),
            previewImageView.heightAnchor.constraint(equalToConstant: 96),
            
            cameraOverlay.trailingAnchor.constraint(equalTo: previewImageView.trailingAnchor, constant: 2),
            cameraOverlay.bottomAnchor.constraint(equalTo: previewImageView.bottomAnchor, constant: 2),
            cameraOverlay.widthAnchor.constraint(equalToConstant: 24),
            cameraOverlay.heightAnchor.constraint(equalToConstant: 24),
            
            rightStack.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            rightStack.trailingAnchor.constraint(equalTo: previewCardView.trailingAnchor, constant: -16),
            rightStack.widthAnchor.constraint(equalToConstant: 90),
            
            previewStatusBadgeLabel.widthAnchor.constraint(equalToConstant: 90),
            previewStatusBadgeLabel.heightAnchor.constraint(equalToConstant: 24),
            
            previewDniCapsule.widthAnchor.constraint(equalToConstant: 90),
            previewDniCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            previewPhoneCapsule.widthAnchor.constraint(equalToConstant: 90),
            previewPhoneCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            previewDniLabel.centerXAnchor.constraint(equalTo: previewDniCapsule.centerXAnchor),
            previewDniLabel.centerYAnchor.constraint(equalTo: previewDniCapsule.centerYAnchor),
            previewDniLabel.leadingAnchor.constraint(equalTo: previewDniCapsule.leadingAnchor, constant: 4),
            previewDniLabel.trailingAnchor.constraint(equalTo: previewDniCapsule.trailingAnchor, constant: -4),
            
            previewPhoneLabel.centerXAnchor.constraint(equalTo: previewPhoneCapsule.centerXAnchor),
            previewPhoneLabel.centerYAnchor.constraint(equalTo: previewPhoneCapsule.centerYAnchor),
            previewPhoneLabel.leadingAnchor.constraint(equalTo: previewPhoneCapsule.leadingAnchor, constant: 4),
            previewPhoneLabel.trailingAnchor.constraint(equalTo: previewPhoneCapsule.trailingAnchor, constant: -4),
            
            middleStack.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            middleStack.leadingAnchor.constraint(equalTo: previewImageView.trailingAnchor, constant: 16),
            middleStack.trailingAnchor.constraint(equalTo: rightStack.leadingAnchor, constant: -12)
        ])
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handlePickImage))
        previewImageView.isUserInteractionEnabled = true
        previewImageView.addGestureRecognizer(tapGesture)
        
        // Spinner for image processing
        imageProcessingSpinner.translatesAutoresizingMaskIntoConstraints = false
        imageProcessingSpinner.color = .white
        imageProcessingSpinner.hidesWhenStopped = true
        previewCardView.addSubview(imageProcessingSpinner)
        
        NSLayoutConstraint.activate([
            imageProcessingSpinner.centerXAnchor.constraint(equalTo: previewImageView.centerXAnchor),
            imageProcessingSpinner.centerYAnchor.constraint(equalTo: previewImageView.centerYAnchor)
        ])
    }

    @objc private func updatePreviewCard() {
        let names = namesField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewNamesLabel.text = names.isEmpty ? "Nombres" : names
        
        let lastNames = lastNamesField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewApellidosLabel.text = lastNames.isEmpty ? "Apellidos" : lastNames
        
        let email = emailField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewCorreoLabel.text = email.isEmpty ? "Correo" : email
        
        let address = addressField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewDireccionLabel.text = address.isEmpty ? "Dirección" : address
        
        let dni = dniField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewDniLabel.text = dni.isEmpty ? "DNI: -" : "DNI: \(dni)"
        
        let phone = phoneField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewPhoneLabel.text = phone.isEmpty ? "Tel: -" : "Tel: \(phone)"
        
        // Badge Colors based on segmented control
        let selectedIndex = statusSegmented.selectedSegmentIndex
        let statusText = (selectedIndex >= 0 && selectedIndex < statuses.count) ? statuses[selectedIndex] : "Activo"
        previewStatusBadgeLabel.text = statusText.uppercased()
        
        switch statusText {
        case "Activo":
            previewStatusBadgeLabel.backgroundColor = UIColor.premiumAccentGreen
        case "Pendiente":
            previewStatusBadgeLabel.backgroundColor = UIColor.premiumAccentOrange
        case "Inactivo":
            previewStatusBadgeLabel.backgroundColor = UIColor.premiumAccentRed
        default:
            previewStatusBadgeLabel.backgroundColor = UIColor.premiumAccentCyan
        }
        
        // Image
        if let img = selectedImage {
            previewImageView.image = img
            previewImageView.backgroundColor = .clear
            previewImageView.isOpaque = false
            previewImageView.contentMode = .scaleAspectFill
        } else {
            previewImageView.image = UIImage(systemName: "person.crop.circle.fill")
            previewImageView.backgroundColor = UIColor.premiumDarkStart.withAlphaComponent(0.8)
            previewImageView.isOpaque = true
            previewImageView.contentMode = .scaleAspectFit
        }
    }
    
    private func styleLabelsInView(_ targetView: UIView) {
        for subview in targetView.subviews {
            if let label = subview as? UILabel {
                label.textColor = .white
            } else {
                styleLabelsInView(subview)
            }
        }
    }
    
    private func styleField(_ field: UITextField, placeholder: String, keyboardType: UIKeyboardType) {
        field.translatesAutoresizingMaskIntoConstraints = false
        field.clearConstraints()
        
        NSLayoutConstraint.activate([
            field.heightAnchor.constraint(equalToConstant: 46)
        ])
        
        field.placeholder = placeholder
        field.keyboardType = keyboardType
        field.borderStyle = .none
        field.backgroundColor = UIColor.premiumGlassBg
        field.layer.cornerRadius = 14
        field.layer.borderWidth = 1
        field.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        field.textColor = UIColor.premiumTextPrimary
        field.autocapitalizationType = .none
        field.disableAutocorrectAndAssistant()
        
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
        )
        
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 46))
        field.leftView = paddingView
        field.leftViewMode = .always
    }
    
    private func loadCustomerDataIfNeeded() {
        guard let customer = customerToEdit else {
            updatePreviewCard()
            return
        }
        namesField.text = customer.nombres
        lastNamesField.text = customer.apellidos
        dniField.text = customer.dni
        phoneField.text = customer.phone ?? customer.telefono
        emailField.text = customer.email ?? customer.correo
        addressField.text = customer.address ?? customer.direccion
        
        let status = customer.status ?? "Activo"
        if let index = statuses.firstIndex(of: status) {
            statusSegmented.selectedSegmentIndex = index
        }

        // Load custom image if exists
        if let symbol = customer.imageSymbol, symbol.hasPrefix("custom_") {
            let customerID = customer.id?.uuidString ?? ""
            if symbol.hasPrefix("custom_png_") {
                let filename = getDocumentsDirectory().appendingPathComponent("\(customerID).png")
                if let img = UIImage(contentsOfFile: filename.path) {
                    selectedImage = img
                    pickedImageExtension = "png"
                }
            } else {
                let filename = getDocumentsDirectory().appendingPathComponent("\(customerID).jpg")
                if let img = UIImage(contentsOfFile: filename.path) {
                    selectedImage = img
                    pickedImageExtension = "jpg"
                }
            }
        }
        
        updatePreviewCard()
    }
    
    @objc private func handleSave() {
        let names = namesField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let lastNames = lastNamesField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let dni = dniField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let phone = phoneField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let email = emailField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let address = addressField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        // 1. Campos obligatorios
        guard !names.isEmpty, !lastNames.isEmpty, !dni.isEmpty, !email.isEmpty else {
            showAlert(message: "Nombres, apellidos, DNI y correo son obligatorios.")
            return
        }
        
        // 2. DNI con longitud válida (8 dígitos y numérico)
        guard dni.count == 8, dni.allSatisfy(\.isNumber) else {
            showAlert(message: "El DNI debe tener exactamente 8 dígitos numéricos.")
            return
        }
        
        // 3. Correo con formato básico
        guard isValidEmail(email) else {
            showAlert(message: "Ingresa un correo electrónico válido.")
            return
        }
        
        let context = PersistenceController.shared.container.viewContext
        let customer = customerToEdit ?? Customer(context: context)
        
        if customer.id == nil {
            customer.id = UUID()
            customer.idCliente = customer.id
            customer.createdAt = Date()
        }
        
        customer.nombres = names
        customer.apellidos = lastNames
        customer.name = "\(names) \(lastNames)"
        customer.dni = dni
        customer.phone = phone
        customer.telefono = phone
        customer.email = email
        customer.correo = email
        customer.address = address
        customer.direccion = address
        
        let status = statuses[statusSegmented.selectedSegmentIndex]
        customer.status = status
        customer.estado = status
        
        // Handle image saving
        let customerIDString = customer.id?.uuidString ?? UUID().uuidString
        let pngFilename = getDocumentsDirectory().appendingPathComponent("\(customerIDString).png")
        let jpgFilename = getDocumentsDirectory().appendingPathComponent("\(customerIDString).jpg")
        
        // Clean up both potential extensions first to avoid stale images
        try? FileManager.default.removeItem(at: pngFilename)
        try? FileManager.default.removeItem(at: jpgFilename)
        
        if let img = selectedImage {
            if pickedImageExtension == "png" {
                if let data = img.pngData() {
                    try? data.write(to: pngFilename)
                    customer.imageSymbol = "custom_png_\(customerIDString)"
                } else {
                    customer.imageSymbol = nil
                }
            } else {
                if let data = img.jpegData(compressionQuality: 0.8) {
                    try? data.write(to: jpgFilename)
                    customer.imageSymbol = "custom_jpg_\(customerIDString)"
                } else {
                    customer.imageSymbol = nil
                }
            }
        } else {
            customer.imageSymbol = nil
        }
        
        do {
            try context.save()
            AuditLogger.shared.log(action: "Registro de Cliente", details: "Cliente guardado: \(names) \(lastNames) - DNI: \(dni) - Email: \(email)", username: SessionManager.shared.currentUsername, context: context)
            if let customerID = customer.id {
                NotificationCenter.default.post(name: NSNotification.Name("CustomerSavedNotification"), object: nil, userInfo: ["customerID": customerID])
            }
            
            let successAlert = UIAlertController(title: "Éxito", message: "Cliente guardado correctamente.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                if let nav = self?.navigationController {
                    nav.popViewController(animated: true)
                } else {
                    self?.dismiss(animated: true, completion: nil)
                }
            })
            present(successAlert, animated: true)
        } catch {
            showAlert(message: "Error al guardar el cliente.")
        }
    }
    
    private func getDocumentsDirectory() -> URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0]
    }
    
    private func showAlert(message: String) {
        let alert = UIAlertController(title: "Validación", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Entendido", style: .default))
        present(alert, animated: true)
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - UIImagePickerControllerDelegate & UINavigationControllerDelegate
extension FormularioClienteViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    @objc private func handlePickImage() {
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        present(picker, animated: true)
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        var pickedImg: UIImage?
        if let edited = info[.editedImage] as? UIImage {
            pickedImg = edited
        } else if let original = info[.originalImage] as? UIImage {
            pickedImg = original
        }
        
        var pickedExt = "jpg"
        if let imageURL = info[.imageURL] as? URL {
            pickedExt = imageURL.pathExtension.lowercased()
        } else if let cgImage = pickedImg?.cgImage {
            let alpha = cgImage.alphaInfo
            let hasAlpha = alpha == .first || alpha == .last || alpha == .premultipliedFirst || alpha == .premultipliedLast
            pickedExt = hasAlpha ? "png" : "jpg"
        }
        
        picker.dismiss(animated: true) { [weak self] in
            guard let self = self, let img = pickedImg else { return }
            self.selectedImage = img
            self.pickedImageExtension = pickedExt
            self.updatePreviewCard()
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            gradientLayer.colors = [
                UIColor.premiumDynamicStart.cgColor,
                UIColor.premiumDynamicEnd.cgColor
            ]
            previewCardView.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            previewDniCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            previewPhoneCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            
            for field in [namesField, lastNamesField, dniField, phoneField, emailField, addressField] {
                field?.layer.borderColor = UIColor.premiumGlassBorder.cgColor
            }
            
            navigationController?.navigationBar.barStyle = traitCollection.userInterfaceStyle == .dark ? .black : .default
        }
    }
}
