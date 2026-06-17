//  PANTALLA UIKIT: FormularioProductoViewController
//  Formulario de Creación/Edición de Productos en UIKit conectado al Storyboard.
//

import UIKit
import CoreData
import Vision
import CoreImage

class FormularioProductoViewController: UIViewController, UITextFieldDelegate {

    var productToEdit: Product?
    
    // Outlets de Storyboard
    @IBOutlet weak var codeField: UITextField!
    @IBOutlet weak var nameField: UITextField!
    @IBOutlet weak var categoryButton: UIButton!
    @IBOutlet weak var categoryLabel: UILabel!
    @IBOutlet weak var priceField: UITextField!
    @IBOutlet weak var stockField: UITextField!
    @IBOutlet weak var descField: UITextField!
    @IBOutlet weak var statusSwitch: UISwitch!
    @IBOutlet weak var saveButton: UIButton!
    
    private var categories = ["Laptops", "Smartphones", "Tablets", "Accesorios", "Monitores", "Componentes"]
    private var selectedCategory = "Laptops"
    private var selectedImage: UIImage?
    private var pickedImageExtension: String?
    private let gradientLayer = CAGradientLayer()
    
    private var temporarilyPickedImage: UIImage?
    private let imageProcessingSpinner = UIActivityIndicatorView(style: .medium)
    private var optionsDropdownView: UIView?
    private var optionsDropdownOverlay: UIView?
    
    // Category custom views and dropdown properties
    private var dropdownStack = UIStackView()
    private var inputStack = UIStackView()
    private var newCategoryField = UITextField()
    private var saveCategoryButton = UIButton()
    private var customDropdownView: UIView?
    private var dropdownOverlay: UIView?
    private var filteredCategories: [String] = []
    
    // Componentes del Canvas de Previsualización
    private let previewCardView = UIView()
    private let previewImageView = UIImageView()
    private let previewBadgeLabel = UILabel()
    private let previewNameLabel = UILabel()
    private let previewDescLabel = UILabel()
    private let previewPriceLabel = UILabel()
    private let previewPriceCapsule = UIView()
    private let previewCategoryStockLabel = UILabel()
    private let previewStockLabel = UILabel()
    private let previewStockCapsule = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadProductDataIfNeeded()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
    }
    
    private func loadPersistedCategories() {
        let defaultCategories = ["Laptops", "Smartphones", "Tablets", "Accesorios", "Monitores", "Componentes"]
        if let saved = UserDefaults.standard.stringArray(forKey: "custom_product_categories") {
            var unique = defaultCategories
            for cat in saved {
                if !unique.contains(cat) {
                    unique.append(cat)
                }
            }
            self.categories = unique
        } else {
            self.categories = defaultCategories
        }
    }

    private func setupUI() {
        loadPersistedCategories()
        // 1. Fondo Degradado Premium
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
        
        title = productToEdit == nil ? "Nuevo Producto" : "Editar Producto"
        
        // Estilizar campos de Storyboard (limpia restricciones viejas del Storyboard primero)
        styleField(codeField, placeholder: "Código del Producto", keyboardType: .default)
        codeField.isEnabled = false
        codeField.textColor = UIColor.premiumTextSecondary
        styleField(nameField, placeholder: "Nombre", keyboardType: .default)
        styleField(priceField, placeholder: "Precio", keyboardType: .decimalPad)
        styleField(stockField, placeholder: "Stock", keyboardType: .numberPad)
        styleField(descField, placeholder: "Descripción", keyboardType: .default)
        
        // Listeners for real-time preview updates
        codeField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        nameField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        priceField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        stockField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        descField.addTarget(self, action: #selector(updatePreviewCard), for: .editingChanged)
        statusSwitch.addTarget(self, action: #selector(updatePreviewCard), for: .valueChanged)
        
        // Category Dropdown Button (styled like text fields)
        categoryButton.translatesAutoresizingMaskIntoConstraints = false
        categoryButton.clearConstraints()
        categoryButton.heightAnchor.constraint(equalToConstant: 46).isActive = true
        categoryButton.addTarget(self, action: #selector(handleCategoryTap), for: .touchUpInside)
        updateCategoryButtonMenu("Laptops")
        
        // Estilizar Switch (limpiar restricciones viejas de storyboard)
        statusSwitch.translatesAutoresizingMaskIntoConstraints = false
        statusSwitch.clearConstraints()
        statusSwitch.onTintColor = UIColor.premiumAccentGreen
        statusSwitch.thumbTintColor = .white
        statusSwitch.layer.cornerRadius = 15.5
        statusSwitch.clipsToBounds = false
        NSLayoutConstraint.activate([
            statusSwitch.widthAnchor.constraint(equalToConstant: 51),
            statusSwitch.heightAnchor.constraint(equalToConstant: 31)
        ])
        
        // Botón Guardar (Eliminar configuración para que aplique el color de fondo verde en iOS 15+)
        saveButton.configuration = nil
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        saveButton.clearConstraints()
        saveButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        
        saveButton.setTitle(productToEdit == nil ? "Crear Producto" : "Guardar Cambios", for: .normal)
        saveButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.backgroundColor = UIColor.premiumAccentGreen
        saveButton.layer.cornerRadius = 14
        
        // Glowing shadow (Green)
        saveButton.layer.shadowColor = UIColor.premiumAccentGreen.cgColor
        saveButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        saveButton.layer.shadowRadius = 8
        saveButton.layer.shadowOpacity = 0.25
        
        saveButton.addTarget(self, action: #selector(handleSave), for: .touchUpInside)
        
        // Setup programmatically rearranged layout
        setupLayout()
        
        // Agregar botón de cerrar en presentación modal (rojo)
        if presentingViewController != nil {
            let closeButton = UIButton(type: .system)
            closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
            closeButton.tintColor = UIColor.premiumAccentRed
            closeButton.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(closeButton)
            
            NSLayoutConstraint.activate([
                closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
                closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
                closeButton.widthAnchor.constraint(equalToConstant: 36),
                closeButton.heightAnchor.constraint(equalToConstant: 36)
            ])
            closeButton.addTarget(self, action: #selector(handleClose), for: .touchUpInside)
        }
        
        // Buscar todas las etiquetas y hacerlas del color primario
        styleLabelsInView(view)
    }
    
    private func setupLayout() {
        categoryLabel?.isHidden = true
        
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        view.addSubview(scrollView)
        
        let stackView = UIStackView()
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .vertical
        stackView.spacing = 14
        stackView.alignment = .fill
        stackView.distribution = .fill
        scrollView.addSubview(stackView)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: presentingViewController != nil ? 64 : 16),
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
        stackView.addArrangedSubview(codeField)
        stackView.addArrangedSubview(nameField)
        
        // Category Container row wrapping both stacks
        let categoryRow = UIStackView()
        categoryRow.axis = .vertical
        categoryRow.alignment = .fill
        categoryRow.distribution = .fill
        categoryRow.translatesAutoresizingMaskIntoConstraints = false
        
        // Dropdown Mode Stack
        let dropdownStack = UIStackView()
        dropdownStack.axis = .horizontal
        dropdownStack.spacing = 10
        dropdownStack.alignment = .center
        dropdownStack.distribution = .fill
        dropdownStack.translatesAutoresizingMaskIntoConstraints = false
        
        categoryButton.translatesAutoresizingMaskIntoConstraints = false
        dropdownStack.addArrangedSubview(categoryButton)
        
        let addCategoryButton = UIButton(type: .custom)
        addCategoryButton.translatesAutoresizingMaskIntoConstraints = false
        addCategoryButton.layer.cornerRadius = 23
        addCategoryButton.layer.borderWidth = 1
        addCategoryButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        addCategoryButton.backgroundColor = UIColor.premiumGlassBg
        addCategoryButton.tintColor = UIColor.premiumTextPrimary
        addCategoryButton.setImage(UIImage(systemName: "plus"), for: .normal)
        addCategoryButton.addTarget(self, action: #selector(handleAddCategoryTap), for: .touchUpInside)
        dropdownStack.addArrangedSubview(addCategoryButton)
        
        NSLayoutConstraint.activate([
            addCategoryButton.widthAnchor.constraint(equalToConstant: 46),
            addCategoryButton.heightAnchor.constraint(equalToConstant: 46)
        ])
        
        categoryRow.addArrangedSubview(dropdownStack)
        self.dropdownStack = dropdownStack
        
        // Input Mode Stack
        let inputStack = UIStackView()
        inputStack.axis = .horizontal
        inputStack.spacing = 10
        inputStack.alignment = .center
        inputStack.distribution = .fill
        inputStack.translatesAutoresizingMaskIntoConstraints = false
        inputStack.isHidden = true
        inputStack.alpha = 0
        
        let newCategoryField = UITextField()
        newCategoryField.translatesAutoresizingMaskIntoConstraints = false
        newCategoryField.heightAnchor.constraint(equalToConstant: 46).isActive = true
        styleField(newCategoryField, placeholder: "Nueva categoría", keyboardType: .default)
        newCategoryField.textColor = UIColor.premiumTextPrimary
        newCategoryField.addTarget(self, action: #selector(handleSaveNewCategory), for: .editingDidEndOnExit)
        inputStack.addArrangedSubview(newCategoryField)
        self.newCategoryField = newCategoryField
        
        let saveCategoryButton = UIButton(type: .custom)
        saveCategoryButton.translatesAutoresizingMaskIntoConstraints = false
        saveCategoryButton.layer.cornerRadius = 23
        saveCategoryButton.layer.borderWidth = 1
        saveCategoryButton.layer.borderColor = UIColor.premiumAccentGreen.withAlphaComponent(0.3).cgColor
        saveCategoryButton.backgroundColor = UIColor.premiumAccentGreen.withAlphaComponent(0.12)
        saveCategoryButton.tintColor = UIColor.premiumAccentGreen
        saveCategoryButton.setImage(UIImage(systemName: "checkmark"), for: .normal)
        saveCategoryButton.addTarget(self, action: #selector(handleSaveNewCategory), for: .touchUpInside)
        inputStack.addArrangedSubview(saveCategoryButton)
        self.saveCategoryButton = saveCategoryButton
        
        let cancelCategoryButton = UIButton(type: .custom)
        cancelCategoryButton.translatesAutoresizingMaskIntoConstraints = false
        cancelCategoryButton.layer.cornerRadius = 23
        cancelCategoryButton.layer.borderWidth = 1
        cancelCategoryButton.layer.borderColor = UIColor.premiumAccentRed.withAlphaComponent(0.3).cgColor
        cancelCategoryButton.backgroundColor = UIColor.premiumAccentRed.withAlphaComponent(0.12)
        cancelCategoryButton.tintColor = UIColor.premiumAccentRed
        cancelCategoryButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        cancelCategoryButton.addTarget(self, action: #selector(handleCancelCategoryTap), for: .touchUpInside)
        inputStack.addArrangedSubview(cancelCategoryButton)
        
        NSLayoutConstraint.activate([
            saveCategoryButton.widthAnchor.constraint(equalToConstant: 46),
            saveCategoryButton.heightAnchor.constraint(equalToConstant: 46),
            cancelCategoryButton.widthAnchor.constraint(equalToConstant: 46),
            cancelCategoryButton.heightAnchor.constraint(equalToConstant: 46)
        ])
        
        categoryRow.addArrangedSubview(inputStack)
        self.inputStack = inputStack
        
        stackView.addArrangedSubview(categoryRow)
        stackView.addArrangedSubview(priceField)
        stackView.addArrangedSubview(stockField)
        stackView.addArrangedSubview(descField)
        
        // 3. Add Status Switch Row
        let statusRow = UIStackView()
        statusRow.axis = .horizontal
        statusRow.alignment = .center
        statusRow.distribution = .equalSpacing
        statusRow.isLayoutMarginsRelativeArrangement = true
        statusRow.layoutMargins = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 20)
        
        let statusTitleLabel = UILabel()
        statusTitleLabel.text = "Estado del Producto"
        statusTitleLabel.textColor = UIColor.premiumTextPrimary
        statusTitleLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        
        statusRow.addArrangedSubview(statusTitleLabel)
        
        statusSwitch.translatesAutoresizingMaskIntoConstraints = false
        statusRow.addArrangedSubview(statusSwitch)
        
        stackView.addArrangedSubview(statusRow)
        
        // 4. Add Save Button
        saveButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            saveButton.heightAnchor.constraint(equalToConstant: 50)
        ])
        stackView.addArrangedSubview(saveButton)
        
        // Ocultar cualquier elemento residual del storyboard que no esté dentro del scroll view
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
        
        // 1. Image View on the Left (occupies entire height)
        previewImageView.translatesAutoresizingMaskIntoConstraints = false
        previewImageView.contentMode = .scaleAspectFill
        previewImageView.tintColor = UIColor.premiumTextSecondary
        previewImageView.clipsToBounds = true
        previewImageView.backgroundColor = UIColor.premiumSoft
        previewCardView.addSubview(previewImageView)
        
        // Camera Overlay (Red edit circle indicator at bottom-right of image)
        let cameraOverlay = UIImageView(image: UIImage(systemName: "camera.circle.fill"))
        cameraOverlay.tintColor = .white
        cameraOverlay.backgroundColor = UIColor.premiumAccentRed
        cameraOverlay.layer.cornerRadius = 11
        cameraOverlay.clipsToBounds = true
        cameraOverlay.isUserInteractionEnabled = false
        cameraOverlay.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(cameraOverlay)
        
        // 2. Right side vertical stack of 3 pills (Estado, Precio, Stock)
        let rightStack = UIStackView()
        rightStack.axis = .vertical
        rightStack.spacing = 6
        rightStack.alignment = .trailing
        rightStack.distribution = .fillEqually
        rightStack.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(rightStack)
        
        // Pill 1: Estado (Badge Label)
        previewBadgeLabel.translatesAutoresizingMaskIntoConstraints = false
        previewBadgeLabel.font = UIFont.systemFont(ofSize: 9, weight: .bold)
        previewBadgeLabel.textColor = .white
        previewBadgeLabel.textAlignment = .center
        previewBadgeLabel.layer.cornerRadius = 12
        previewBadgeLabel.clipsToBounds = true
        rightStack.addArrangedSubview(previewBadgeLabel)
        
        // Pill 2: Precio (Price Capsule)
        previewPriceCapsule.backgroundColor = UIColor.premiumAccentGreen.withAlphaComponent(0.12)
        previewPriceCapsule.layer.cornerRadius = 12
        previewPriceCapsule.layer.borderWidth = 1
        previewPriceCapsule.layer.borderColor = UIColor.premiumAccentGreen.withAlphaComponent(0.25).cgColor
        previewPriceCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(previewPriceCapsule)
        
        // Price label inside capsule: keep static green/cyan color but readable. S/ 0.00 will be premiumAccentCyan.
        previewPriceLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        previewPriceLabel.textColor = UIColor.premiumAccentCyan
        previewPriceLabel.text = "S/ 0.00"
        previewPriceLabel.translatesAutoresizingMaskIntoConstraints = false
        previewPriceLabel.numberOfLines = 1
        previewPriceLabel.textAlignment = .center
        previewPriceCapsule.addSubview(previewPriceLabel)
        
        // Pill 3: Stock (Stock Capsule)
        previewStockCapsule.backgroundColor = UIColor.premiumGlassBg
        previewStockCapsule.layer.cornerRadius = 12
        previewStockCapsule.layer.borderWidth = 1
        previewStockCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        previewStockCapsule.translatesAutoresizingMaskIntoConstraints = false
        rightStack.addArrangedSubview(previewStockCapsule)
        
        previewStockLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        previewStockLabel.textColor = UIColor.premiumTextPrimary
        previewStockLabel.text = "Stock: 0"
        previewStockLabel.translatesAutoresizingMaskIntoConstraints = false
        previewStockLabel.numberOfLines = 1
        previewStockLabel.textAlignment = .center
        previewStockCapsule.addSubview(previewStockLabel)
        
        // Constraints for right side labels inside capsules
        NSLayoutConstraint.activate([
            previewPriceLabel.centerXAnchor.constraint(equalTo: previewPriceCapsule.centerXAnchor),
            previewPriceLabel.centerYAnchor.constraint(equalTo: previewPriceCapsule.centerYAnchor),
            previewPriceLabel.leadingAnchor.constraint(equalTo: previewPriceCapsule.leadingAnchor, constant: 6),
            previewPriceLabel.trailingAnchor.constraint(equalTo: previewPriceCapsule.trailingAnchor, constant: -6),
            
            previewStockLabel.centerXAnchor.constraint(equalTo: previewStockCapsule.centerXAnchor),
            previewStockLabel.centerYAnchor.constraint(equalTo: previewStockCapsule.centerYAnchor),
            previewStockLabel.leadingAnchor.constraint(equalTo: previewStockCapsule.leadingAnchor, constant: 6),
            previewStockLabel.trailingAnchor.constraint(equalTo: previewStockCapsule.trailingAnchor, constant: -6),
            
            previewBadgeLabel.widthAnchor.constraint(equalToConstant: 90),
            previewBadgeLabel.heightAnchor.constraint(equalToConstant: 24),
            
            previewPriceCapsule.widthAnchor.constraint(equalToConstant: 90),
            previewPriceCapsule.heightAnchor.constraint(equalToConstant: 24),
            
            previewStockCapsule.widthAnchor.constraint(equalToConstant: 90),
            previewStockCapsule.heightAnchor.constraint(equalToConstant: 24)
        ])
        
        // 3. Middle Column Content Stack (nombre, descripción, categoría)
        let middleStack = UIStackView()
        middleStack.axis = .vertical
        middleStack.spacing = 6
        middleStack.alignment = .leading
        middleStack.distribution = .fill
        middleStack.translatesAutoresizingMaskIntoConstraints = false
        previewCardView.addSubview(middleStack)
        
        previewNameLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        previewNameLabel.textColor = UIColor.premiumTextPrimary
        previewNameLabel.text = "Nombre"
        previewNameLabel.translatesAutoresizingMaskIntoConstraints = false
        previewNameLabel.numberOfLines = 1
        middleStack.addArrangedSubview(previewNameLabel)
        
        previewDescLabel.font = UIFont.systemFont(ofSize: 12)
        previewDescLabel.textColor = UIColor.premiumTextSecondary
        previewDescLabel.text = "Breve descripción..."
        previewDescLabel.numberOfLines = 2
        previewDescLabel.lineBreakMode = .byTruncatingTail
        previewDescLabel.translatesAutoresizingMaskIntoConstraints = false
        middleStack.addArrangedSubview(previewDescLabel)
        
        previewCategoryStockLabel.font = UIFont.systemFont(ofSize: 11, weight: .medium)
        previewCategoryStockLabel.textColor = UIColor.premiumAccentCyan
        previewCategoryStockLabel.text = "Laptops"
        previewCategoryStockLabel.translatesAutoresizingMaskIntoConstraints = false
        middleStack.addArrangedSubview(previewCategoryStockLabel)
        
        // Layout Constraints for image, middle, and right columns
        NSLayoutConstraint.activate([
            previewImageView.topAnchor.constraint(equalTo: previewCardView.topAnchor),
            previewImageView.bottomAnchor.constraint(equalTo: previewCardView.bottomAnchor),
            previewImageView.leadingAnchor.constraint(equalTo: previewCardView.leadingAnchor),
            previewImageView.widthAnchor.constraint(equalTo: previewCardView.heightAnchor),
            
            cameraOverlay.trailingAnchor.constraint(equalTo: previewImageView.trailingAnchor, constant: -6),
            cameraOverlay.bottomAnchor.constraint(equalTo: previewImageView.bottomAnchor, constant: -6),
            cameraOverlay.widthAnchor.constraint(equalToConstant: 22),
            cameraOverlay.heightAnchor.constraint(equalToConstant: 22),
            
            rightStack.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            rightStack.trailingAnchor.constraint(equalTo: previewCardView.trailingAnchor, constant: -16),
            rightStack.widthAnchor.constraint(equalToConstant: 90),
            
            middleStack.centerYAnchor.constraint(equalTo: previewCardView.centerYAnchor),
            middleStack.leadingAnchor.constraint(equalTo: previewImageView.trailingAnchor, constant: 14),
            middleStack.trailingAnchor.constraint(equalTo: rightStack.leadingAnchor, constant: -12)
        ])
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handlePickImage))
        previewImageView.isUserInteractionEnabled = true
        previewImageView.addGestureRecognizer(tapGesture)
        
        // Configurar spinner de procesamiento de imagen
        imageProcessingSpinner.translatesAutoresizingMaskIntoConstraints = false
        imageProcessingSpinner.color = UIColor.premiumTextPrimary
        imageProcessingSpinner.hidesWhenStopped = true
        previewCardView.addSubview(imageProcessingSpinner)
        
        NSLayoutConstraint.activate([
            imageProcessingSpinner.centerXAnchor.constraint(equalTo: previewImageView.centerXAnchor),
            imageProcessingSpinner.centerYAnchor.constraint(equalTo: previewImageView.centerYAnchor)
        ])
    }
    
    @objc private func updatePreviewCard() {
        let name = nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewNameLabel.text = name.isEmpty ? "Nombre" : name
        
        let desc = descField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        previewDescLabel.text = desc.isEmpty ? "Breve descripción..." : desc
        
        let stock = stockField.text ?? "0"
        previewStockLabel.text = "Stock: \(stock.isEmpty ? "0" : stock)"
        
        previewCategoryStockLabel.text = selectedCategory
        
        let priceText = priceField.text?.replacingOccurrences(of: ",", with: ".") ?? ""
        if let priceVal = Double(priceText), priceVal >= 0 {
            previewPriceLabel.text = currency(priceVal)
        } else {
            previewPriceLabel.text = "S/ 0.00"
        }
        
        // Badge & Switch Colors
        if statusSwitch.isOn {
            previewBadgeLabel.text = "ACTIVO"
            previewBadgeLabel.backgroundColor = UIColor.premiumAccentGreen
        } else {
            previewBadgeLabel.text = "INACTIVO"
            previewBadgeLabel.backgroundColor = UIColor.premiumAccentRed
        }
        
        statusSwitch.backgroundColor = statusSwitch.isOn ? .clear : UIColor.premiumAccentRed
        
        // Image
        if let img = selectedImage {
            previewImageView.image = img
            previewImageView.backgroundColor = .clear
            previewImageView.isOpaque = false
            
            let aspectRatio = img.size.width / img.size.height
            if aspectRatio > 1.25 {
                previewImageView.contentMode = .scaleAspectFit
            } else {
                previewImageView.contentMode = .scaleAspectFill
            }
        } else {
            let symbol: String
            switch selectedCategory {
            case "Laptops": symbol = "laptopcomputer"
            case "Smartphones": symbol = "iphone"
            case "Tablets": symbol = "ipad"
            case "Monitores": symbol = "display"
            case "Componentes": symbol = "cpu"
            case "Accesorios": symbol = "keyboard"
            default: symbol = "shippingbox"
            }
            previewImageView.image = UIImage(systemName: symbol)
            previewImageView.backgroundColor = UIColor.premiumSoft
            previewImageView.isOpaque = true
            previewImageView.contentMode = .scaleAspectFit
        }
    }
    
    private func updateCategoryButtonMenu(_ category: String) {
        selectedCategory = category
        var config = UIButton.Configuration.plain()
        config.title = "Categoría: \(category) ▼"
        config.baseForegroundColor = UIColor.premiumTextPrimary
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            return outgoing
        }
        config.background.backgroundColor = UIColor.premiumGlassBg
        config.background.cornerRadius = 14
        config.background.strokeColor = UIColor.premiumGlassBorder
        config.background.strokeWidth = 1
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 14)
        categoryButton.configuration = config
        categoryButton.contentHorizontalAlignment = .left
    }
    
    @objc private func handleCategoryTap() {
        showCategoryDropdown()
    }
    
    private func showCategoryDropdown() {
        if customDropdownView != nil {
            dismissCategoryDropdown()
            return
        }
        
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = .clear
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissCategoryDropdown))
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
        titleLabel.text = "Seleccionar Categoría"
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        dropdown.addSubview(titleLabel)
        
        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeButton.tintColor = UIColor.premiumTextSecondary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(dismissCategoryDropdown), for: .touchUpInside)
        dropdown.addSubview(closeButton)
        
        let searchBar = UITextField()
        searchBar.placeholder = "Buscar categoría..."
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
            string: "Buscar categoría...",
            attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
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
        
        let tableView = UITableView()
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = UIColor.premiumGlassBorder
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "CategoryItemCell")
        dropdown.addSubview(tableView)
        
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
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        })
        
        searchBar.becomeFirstResponder()
    }
    
    @objc private func dismissCategoryDropdown() {
        guard let dropdown = customDropdownView, let overlay = dropdownOverlay else { return }
        UIView.animate(withDuration: 0.25, delay: 0, options: .curveEaseIn, animations: {
            dropdown.transform = CGAffineTransform(translationX: 0, y: self.view.frame.height)
            overlay.backgroundColor = .clear
        }) { _ in
            overlay.removeFromSuperview()
            dropdown.removeFromSuperview()
            self.customDropdownView = nil
            self.dropdownOverlay = nil
        }
    }
    
    @objc private func categorySearchChanged(_ textField: UITextField) {
        let query = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if query.isEmpty {
            filteredCategories = categories
        } else {
            filteredCategories = categories.filter { $0.localizedCaseInsensitiveContains(query) }
        }
        if let tableView = customDropdownView?.subviews.first(where: { $0 is UITableView }) as? UITableView {
            tableView.reloadData()
        }
    }
    
    @objc private func handleAddCategoryTap() {
        self.newCategoryField.text = ""
        UIView.animate(withDuration: 0.3, animations: {
            self.dropdownStack.alpha = 0
            self.inputStack.alpha = 1
        }) { _ in
            self.dropdownStack.isHidden = true
            self.inputStack.isHidden = false
            self.newCategoryField.becomeFirstResponder()
        }
    }
    
    @objc private func handleCancelCategoryTap() {
        self.newCategoryField.resignFirstResponder()
        UIView.animate(withDuration: 0.3, animations: {
            self.inputStack.alpha = 0
            self.dropdownStack.alpha = 1
        }) { _ in
            self.inputStack.isHidden = true
            self.dropdownStack.isHidden = false
        }
    }
    
    @objc private func handleSaveNewCategory() {
        let newCat = newCategoryField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !newCat.isEmpty {
            if !categories.contains(newCat) {
                categories.append(newCat)
                UserDefaults.standard.set(categories, forKey: "custom_product_categories")
            }
            updateCategoryButtonMenu(newCat)
            updatePreviewCard()
        }
        handleCancelCategoryTap()
    }
    
    @objc private func handleClose() {
        dismiss(animated: true)
    }
    
    private func styleLabelsInView(_ targetView: UIView) {
        for subview in targetView.subviews {
            if let label = subview as? UILabel {
                if label !== previewBadgeLabel && label !== previewPriceLabel && label !== previewStockLabel {
                    label.textColor = UIColor.premiumTextPrimary
                }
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
        field.delegate = self
        field.disableAutocorrectAndAssistant()
        
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
        )
        
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 46))
        field.leftView = paddingView
        field.leftViewMode = .always
    }
    
    private func loadProductDataIfNeeded() {
        guard let product = productToEdit else {
            codeField.text = "PRD-\(Int.random(in: 10000...99999))"
            updatePreviewCard()
            return
        }
        codeField.text = product.codigo
        nameField.text = product.name
        priceField.text = String(format: "%.2f", product.price)
        stockField.text = "\(product.stock)"
        descField.text = product.details
        
        let category = product.category ?? "Laptops"
        updateCategoryButtonMenu(category)
        
        let isActive = product.estado == "Activo"
        statusSwitch.isOn = isActive
        
        // Load custom image if exists
        if let symbol = product.imageSymbol, symbol.hasPrefix("custom_") {
            let productID = product.id?.uuidString ?? ""
            if symbol.hasPrefix("custom_png_") {
                let filename = getDocumentsDirectory().appendingPathComponent("\(productID).png")
                if let img = UIImage(contentsOfFile: filename.path) {
                    selectedImage = img
                    pickedImageExtension = "png"
                }
            } else {
                let filename = getDocumentsDirectory().appendingPathComponent("\(productID).jpg")
                if let img = UIImage(contentsOfFile: filename.path) {
                    selectedImage = img
                    pickedImageExtension = "jpg"
                }
            }
        }
        
        updatePreviewCard()
    }
    
    @objc private func handleSave() {
        let code = codeField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let name = nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let priceText = priceField.text?.replacingOccurrences(of: ",", with: ".") ?? ""
        let stockText = stockField.text ?? ""
        let desc = descField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        // 1. Campos obligatorios
        guard !code.isEmpty, !name.isEmpty, !priceText.isEmpty, !stockText.isEmpty else {
            showAlert(message: "Código, nombre, precio y stock son obligatorios.")
            return
        }
        
        // 2. Validar precio mayor a 0
        guard let price = Double(priceText), price > 0 else {
            showAlert(message: "El precio debe ser un número mayor a 0.")
            return
        }
        
        // 3. Validar stock mayor o igual a 0
        guard let stock = Int32(stockText), stock >= 0 else {
            showAlert(message: "El stock debe ser un número mayor o igual a 0.")
            return
        }
        
        let context = PersistenceController.shared.container.viewContext
        let product = productToEdit ?? Product(context: context)
        
        if product.id == nil {
            product.id = UUID()
            product.idProducto = product.id
            product.createdAt = Date()
            product.fechaRegistro = Date()
        }
        
        product.codigo = code
        product.name = name
        product.nombre = name
        product.price = price
        product.precio = price
        product.stock = stock
        product.details = desc
        
        product.category = selectedCategory
        product.categoria = selectedCategory
        product.estado = statusSwitch.isOn ? "Activo" : "Inactivo"
        
        // Handle image saving
        let productIDString = product.id?.uuidString ?? UUID().uuidString
        let pngFilename = getDocumentsDirectory().appendingPathComponent("\(productIDString).png")
        let jpgFilename = getDocumentsDirectory().appendingPathComponent("\(productIDString).jpg")
        
        // Clean up both potential extensions first to avoid stale images
        try? FileManager.default.removeItem(at: pngFilename)
        try? FileManager.default.removeItem(at: jpgFilename)
        
        if let img = selectedImage {
            if pickedImageExtension == "png" {
                if let data = img.pngData() {
                    try? data.write(to: pngFilename)
                    product.imageSymbol = "custom_png_\(productIDString)"
                } else {
                    setDefaultImageSymbol(for: selectedCategory, product: product)
                }
            } else {
                if let data = img.jpegData(compressionQuality: 0.8) {
                    try? data.write(to: jpgFilename)
                    product.imageSymbol = "custom_jpg_\(productIDString)"
                } else {
                    setDefaultImageSymbol(for: selectedCategory, product: product)
                }
            }
        } else {
            setDefaultImageSymbol(for: selectedCategory, product: product)
        }
        
        do {
            try context.save()
            AuditLogger.shared.log(action: "Registro de Producto", details: "Producto guardado: \(name) - Stock: \(stock) - Precio: \(currency(price))", username: SessionManager.shared.currentUsername, context: context)
            let productID = product.id ?? UUID()
            
            if PurchaseFlowManager.shared.wasProductSubflowTriggered {
                PurchaseFlowManager.shared.newlyCreatedProductName = product.name
                PurchaseFlowManager.shared.shouldReopenPurchaseForm = true
                PurchaseFlowManager.shared.wasProductSubflowTriggered = false
            }
            
            NotificationCenter.default.post(
                name: NSNotification.Name("ProductSavedNotification"),
                object: nil,
                userInfo: ["productID": productID]
            )
            
            let successAlert = UIAlertController(title: "Éxito", message: "Producto guardado correctamente.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                if self?.presentingViewController != nil || self?.navigationController == nil {
                    self?.dismiss(animated: true)
                } else {
                    self?.navigationController?.popViewController(animated: true)
                }
            })
            present(successAlert, animated: true)
        } catch {
            showAlert(message: "Error al guardar el producto.")
        }
    }
    
    private func setDefaultImageSymbol(for category: String, product: Product) {
        switch category {
        case "Laptops": product.imageSymbol = "laptopcomputer"
        case "Smartphones": product.imageSymbol = "iphone"
        case "Tablets": product.imageSymbol = "ipad"
        case "Monitores": product.imageSymbol = "display"
        case "Componentes": product.imageSymbol = "cpu"
        case "Accesorios": product.imageSymbol = "keyboard"
        default: product.imageSymbol = "shippingbox"
        }
    }
    
    private func getDocumentsDirectory() -> URL {
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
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
        previewStockCapsule.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        let fields = [codeField, nameField, priceField, stockField, descField, newCategoryField]
        let placeholders = [
            "Código del Producto",
            "Nombre",
            "Precio",
            "Stock",
            "Descripción",
            "Nueva categoría"
        ]
        for (i, field) in fields.enumerated() {
            if let f = field {
                f.layer.borderColor = UIColor.premiumGlassBorder.cgColor
                f.textColor = UIColor.premiumTextPrimary
                f.attributedPlaceholder = NSAttributedString(
                    string: placeholders[i],
                    attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
                )
            }
        }
        
        if let dropdown = customDropdownView {
            dropdown.backgroundColor = UIColor.premiumSoft
            if let titleLbl = dropdown.subviews.first(where: { $0 is UILabel && ($0 as? UILabel)?.text == "Seleccionar Categoría" }) as? UILabel {
                titleLbl.textColor = UIColor.premiumTextPrimary
            }
            if let closeBtn = dropdown.subviews.first(where: { $0 is UIButton }) as? UIButton {
                closeBtn.tintColor = UIColor.premiumTextSecondary
            }
            if let searchBar = dropdown.subviews.first(where: { $0 is UITextField }) as? UITextField {
                searchBar.layer.borderColor = UIColor.premiumGlassBorder.cgColor
                searchBar.textColor = UIColor.premiumTextPrimary
                searchBar.backgroundColor = UIColor.premiumGlassBg
                searchBar.attributedPlaceholder = NSAttributedString(
                    string: "Buscar categoría...",
                    attributes: [NSAttributedString.Key.foregroundColor: UIColor.premiumTextSecondary]
                )
            }
            if let tableView = dropdown.subviews.first(where: { $0 is UITableView }) as? UITableView {
                tableView.separatorColor = UIColor.premiumGlassBorder
                tableView.reloadData()
            }
        }
        
        if let optionsDropdown = optionsDropdownView {
            optionsDropdown.backgroundColor = UIColor.premiumSoft
            for subview in optionsDropdown.subviews {
                if let lbl = subview as? UILabel {
                    if lbl.text == "Opciones de Imagen" {
                        lbl.textColor = UIColor.premiumTextPrimary
                    } else {
                        lbl.textColor = UIColor.premiumTextSecondary
                    }
                }
                if let btn = subview as? UIButton {
                    if btn.title(for: .normal) == "Mantener Original" {
                        btn.backgroundColor = UIColor.premiumGlassBg
                        btn.layer.borderColor = UIColor.premiumGlassBorder.cgColor
                        btn.setTitleColor(UIColor.premiumTextPrimary, for: .normal)
                        btn.tintColor = UIColor.premiumTextPrimary
                    } else if btn.title(for: .normal) == "Remover Fondo con IA" {
                        btn.setTitleColor(.white, for: .normal)
                        btn.tintColor = .white
                    } else {
                        btn.tintColor = UIColor.premiumTextSecondary
                    }
                }
            }
        }
        
        styleLabelsInView(view)
        updateCategoryButtonMenu(selectedCategory)
        updatePreviewCard()
    }
    
    // MARK: - Remoción de Fondo Inteligente (Vision API)
    
    private func showImageOptionsBottomSheet(for image: UIImage) {
        if optionsDropdownView != nil {
            dismissImageOptionsBottomSheet()
            return
        }
        
        let overlay = UIView(frame: view.bounds)
        overlay.backgroundColor = .clear
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissImageOptionsBottomSheet))
        overlay.addGestureRecognizer(tapGesture)
        view.addSubview(overlay)
        self.optionsDropdownOverlay = overlay
        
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
        self.optionsDropdownView = dropdown
        
        let titleLabel = UILabel()
        titleLabel.text = "Opciones de Imagen"
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 17, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        dropdown.addSubview(titleLabel)
        
        let subtitleLabel = UILabel()
        subtitleLabel.text = "Selecciona si deseas procesar la foto con nuestra IA para remover el fondo automáticamente o mantener el original."
        subtitleLabel.textColor = UIColor.premiumTextSecondary
        subtitleLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        dropdown.addSubview(subtitleLabel)
        
        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeButton.tintColor = UIColor.premiumTextSecondary
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(dismissImageOptionsBottomSheet), for: .touchUpInside)
        dropdown.addSubview(closeButton)
        
        // Botón 1: Remover Fondo con IA
        var removeBgConfig = UIButton.Configuration.filled()
        removeBgConfig.title = "Remover Fondo con IA"
        let sparklesConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        removeBgConfig.image = UIImage(systemName: "sparkles", withConfiguration: sparklesConfig)
        removeBgConfig.imagePadding = 10
        removeBgConfig.baseBackgroundColor = UIColor.premiumAccentCyan
        removeBgConfig.baseForegroundColor = .white
        removeBgConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            return outgoing
        }
        removeBgConfig.background.cornerRadius = 14
        
        let removeBgBtn = UIButton(configuration: removeBgConfig)
        removeBgBtn.translatesAutoresizingMaskIntoConstraints = false
        removeBgBtn.heightAnchor.constraint(equalToConstant: 48).isActive = true
        removeBgBtn.addTarget(self, action: #selector(handleRemoveBackgroundOption), for: .touchUpInside)
        dropdown.addSubview(removeBgBtn)
        
        // Botón 2: Mantener Original
        var keepOriginalConfig = UIButton.Configuration.plain()
        keepOriginalConfig.title = "Mantener Original"
        let photoConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        keepOriginalConfig.image = UIImage(systemName: "photo", withConfiguration: photoConfig)
        keepOriginalConfig.imagePadding = 10
        keepOriginalConfig.baseBackgroundColor = .clear
        keepOriginalConfig.baseForegroundColor = UIColor.premiumTextPrimary
        keepOriginalConfig.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 14, weight: .bold)
            return outgoing
        }
        keepOriginalConfig.background.backgroundColor = UIColor.premiumGlassBg
        keepOriginalConfig.background.cornerRadius = 14
        keepOriginalConfig.background.strokeColor = UIColor.premiumGlassBorder
        keepOriginalConfig.background.strokeWidth = 1
        
        let keepOriginalBtn = UIButton(configuration: keepOriginalConfig)
        keepOriginalBtn.translatesAutoresizingMaskIntoConstraints = false
        keepOriginalBtn.heightAnchor.constraint(equalToConstant: 48).isActive = true
        keepOriginalBtn.addTarget(self, action: #selector(handleKeepOriginalOption), for: .touchUpInside)
        dropdown.addSubview(keepOriginalBtn)
        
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
            
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 10),
            subtitleLabel.leadingAnchor.constraint(equalTo: dropdown.leadingAnchor, constant: 20),
            subtitleLabel.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor, constant: -20),
            
            removeBgBtn.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 18),
            removeBgBtn.leadingAnchor.constraint(equalTo: dropdown.leadingAnchor, constant: 20),
            removeBgBtn.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor, constant: -20),
            
            keepOriginalBtn.topAnchor.constraint(equalTo: removeBgBtn.bottomAnchor, constant: 12),
            keepOriginalBtn.leadingAnchor.constraint(equalTo: dropdown.leadingAnchor, constant: 20),
            keepOriginalBtn.trailingAnchor.constraint(equalTo: dropdown.trailingAnchor, constant: -20)
        ])
        
        view.layoutIfNeeded()
        
        dropdown.transform = CGAffineTransform(translationX: 0, y: view.frame.height)
        overlay.backgroundColor = .clear
        
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut, animations: {
            dropdown.transform = .identity
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        })
    }
    
    @objc private func dismissImageOptionsBottomSheet() {
        guard let dropdown = optionsDropdownView, let overlay = optionsDropdownOverlay else { return }
        UIView.animate(withDuration: 0.25, delay: 0, options: .curveEaseIn, animations: {
            dropdown.transform = CGAffineTransform(translationX: 0, y: self.view.frame.height)
            overlay.backgroundColor = .clear
        }) { _ in
            overlay.removeFromSuperview()
            dropdown.removeFromSuperview()
            self.optionsDropdownView = nil
            self.optionsDropdownOverlay = nil
        }
    }
    
    @objc private func handleKeepOriginalOption() {
        if let img = temporarilyPickedImage {
            selectedImage = img
            updatePreviewCard()
        }
        dismissImageOptionsBottomSheet()
    }
    
    @objc private func handleRemoveBackgroundOption() {
        guard let img = temporarilyPickedImage else {
            dismissImageOptionsBottomSheet()
            return
        }
        
        dismissImageOptionsBottomSheet()
        
        // Iniciar spinner de procesamiento en la vista
        imageProcessingSpinner.startAnimating()
        
        removerFondo(de: img) { [weak self] finalImage in
            guard let self = self else { return }
            self.imageProcessingSpinner.stopAnimating()
            
            if let cleanImg = finalImage {
                self.selectedImage = cleanImg
                self.pickedImageExtension = "png"
                self.updatePreviewCard()
                
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            } else {
                self.selectedImage = img
                self.updatePreviewCard()
                
                #if targetEnvironment(simulator)
                self.showAlert(message: "No se pudo procesar la imagen en el Simulador. Se mantuvo la original.")
                #else
                self.showAlert(message: "No se pudo detectar un objeto para remover el fondo. Se mantuvo la imagen original.")
                #endif
                
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.error)
            }
        }
    }
    
    private func cgImageOrientation(from imageOrientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch imageOrientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
    
    private func removerFondoChromaKey(de uiImage: UIImage) -> UIImage? {
        guard let cgImage = uiImage.cgImage else { return nil }
        
        let width = cgImage.width
        let height = cgImage.height
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        
        // 1. Renderizar la imagen original en un contexto sin canal alfa
        guard let contextWithoutAlpha = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        
        contextWithoutAlpha.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let rawImage = contextWithoutAlpha.makeImage() else { return nil }
        
        // 2. Aplicar la máscara de color para transparente (valores de 215 a 255 en RGB)
        let maskingComponents: [CGFloat] = [215, 255, 215, 255, 215, 255]
        guard let maskedImage = rawImage.copy(maskingColorComponents: maskingComponents) else {
            return nil
        }
        
        // 3. Pintar la imagen enmascarada en un contexto CON ALFA para HORNEAR la transparencia en los píxeles reales!
        guard let contextWithAlpha = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue // habilitamos canal alfa
        ) else { return nil }
        
        contextWithAlpha.draw(maskedImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        guard let finalCGImage = contextWithAlpha.makeImage() else { return nil }
        
        return UIImage(cgImage: finalCGImage, scale: uiImage.scale, orientation: uiImage.imageOrientation)
    }
    
    private func removerFondo(de uiImage: UIImage, completion: @escaping (UIImage?) -> Void) {
        #if targetEnvironment(simulator)
        // En el simulador, usamos remoción cromática de color blanco (Chroma Key) como fallback local
        DispatchQueue.global(qos: .userInitiated).async {
            let result = self.removerFondoChromaKey(de: uiImage)
            DispatchQueue.main.async {
                completion(result)
            }
        }
        #else
        guard let cgImage = uiImage.cgImage else {
            DispatchQueue.main.async { completion(nil) }
            return
        }
        
        let orientation = cgImageOrientation(from: uiImage.imageOrientation)
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
        let request = VNGenerateForegroundInstanceMaskRequest()
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try handler.perform([request])
                guard let result = request.results?.first else {
                    DispatchQueue.main.async { completion(nil) }
                    return
                }
                
                let maskedPixelBuffer = try result.generateMaskedImage(
                    ofInstances: result.allInstances,
                    from: handler,
                    croppedToInstancesExtent: false
                )
                
                let ciImage = CIImage(cvPixelBuffer: maskedPixelBuffer)
                let context = CIContext()
                if let outputCGImage = context.createCGImage(ciImage, from: ciImage.extent) {
                    let finalImage = UIImage(cgImage: outputCGImage)
                    DispatchQueue.main.async {
                        completion(finalImage)
                    }
                } else {
                    DispatchQueue.main.async { completion(nil) }
                }
            } catch {
                print("Error al remover el fondo: \(error)")
                DispatchQueue.main.async { completion(nil) }
            }
        }
        #endif
    }
}

// MARK: - UIImagePickerControllerDelegate & UINavigationControllerDelegate
extension FormularioProductoViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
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
            self.temporarilyPickedImage = img
            self.pickedImageExtension = pickedExt
            self.showImageOptionsBottomSheet(for: img)
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate for Category Popover
extension FormularioProductoViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredCategories.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "CategoryItemCell", for: indexPath)
        let cat = filteredCategories[indexPath.row]
        cell.textLabel?.text = cat
        cell.textLabel?.textColor = UIColor.premiumTextPrimary
        cell.textLabel?.font = UIFont.systemFont(ofSize: 14)
        cell.backgroundColor = .clear
        
        let selectedBg = UIView()
        selectedBg.backgroundColor = UIColor.premiumGlassBorder
        cell.selectedBackgroundView = selectedBg
        
        if cat == selectedCategory {
            cell.accessoryType = .checkmark
            cell.tintColor = UIColor.premiumAccentCyan
        } else {
            cell.accessoryType = .none
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let cat = filteredCategories[indexPath.row]
        updateCategoryButtonMenu(cat)
        updatePreviewCard()
        dismissCategoryDropdown()
    }
}
