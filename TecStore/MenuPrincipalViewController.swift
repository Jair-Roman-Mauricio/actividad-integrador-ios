//  PANTALLA UIKIT: MenuPrincipalViewController
//  Menú Principal / Dashboard en UIKit conectado al Storyboard.
//

import UIKit
import SwiftUI
import CoreData

class MenuPrincipalViewController: UIViewController {

    var userName: String = "Usuario"
    private let gradientLayer = CAGradientLayer()
    
    
    // Outlets de Storyboard
    @IBOutlet weak var welcomeLabel: UILabel!
    @IBOutlet weak var subWelcomeLabel: UILabel!
    @IBOutlet weak var headerImageView: UIImageView!
    @IBOutlet weak var logoutButton: UIButton!
    
    @IBOutlet weak var prodMetricValueLabel: UILabel!
    @IBOutlet weak var cliMetricValueLabel: UILabel!
    @IBOutlet weak var salesMetricValueLabel: UILabel!
    @IBOutlet weak var earningsMetricValueLabel: UILabel!
    
    @IBOutlet weak var productsButton: UIButton!
    @IBOutlet weak var customersButton: UIButton!
    @IBOutlet weak var salesButton: UIButton!
    @IBOutlet weak var searchButton: UIButton!
    @IBOutlet weak var mapButton: UIButton!
    @IBOutlet weak var reportsButton: UIButton!
    @IBOutlet weak var settingsButton: UIButton!
    @IBOutlet weak var aboutButton: UIButton!

    // Propiedades del Dashboard Premium Programático (igual al Mockup)
    private let scrollView = UIScrollView()
    private let contentView = UIView()
    
    private let menuButton = UIButton()
    private let profilePill = UIButton()
    private let profileAvatar = UIImageView()
    private let profileTitleLabel = UILabel()
    private let notificationButton = UIButton()
    private let notificationBadge = UIView()
    
    private let balanceContainer = UIView()
    private let balanceTitleLabel = UILabel()
    private let balanceValueLabel = UILabel()
    private let eyeButton = UIButton()
    
    private let modulesScrollView = UIScrollView()
    private let modulesStackView = UIStackView()
    private var prodCountLabel: UILabel?
    private var cliCountLabel: UILabel?
    private var salesCountLabel: UILabel?
    private var purchasesCountLabel: UILabel?
    
    private let quickActionsTitle = UILabel()
    private let quickActionsScroll = UIScrollView()
    private let recentSalesStack = UIStackView()
    

    
    private var isBalanceHidden = false
    private var menuButtonTopConstraint: NSLayoutConstraint?
    private var notificationButtonTopConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
        
        let safeAreaTop = view.safeAreaInsets.top
        let topPadding = max(safeAreaTop + 8, 20)
        menuButtonTopConstraint?.constant = topPadding
        notificationButtonTopConstraint?.constant = topPadding
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.isNavigationBarHidden = true
        loadMetrics()
        
        if let nav = navigationController {
            TabBarManager.shared.setupTabBar(in: nav)
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        if PurchaseFlowManager.shared.isCreatingProductForPurchase {
            self.performSegue(withIdentifier: "MenuToListaProductos", sender: nil)
        } else if PurchaseFlowManager.shared.shouldReopenPurchaseForm {
            self.performSegue(withIdentifier: "MenuToListaCompras", sender: nil)
        }
    }
    
    private func setupUI() {
        // 1. Ocultar los elementos heredados del Storyboard
        welcomeLabel.isHidden = true
        subWelcomeLabel.isHidden = true
        headerImageView.isHidden = true
        logoutButton.isHidden = true
        prodMetricValueLabel.isHidden = true
        cliMetricValueLabel.isHidden = true
        salesMetricValueLabel.isHidden = true
        earningsMetricValueLabel.isHidden = true
        
        productsButton.isHidden = true
        customersButton.isHidden = true
        salesButton.isHidden = true
        searchButton.isHidden = true
        mapButton.isHidden = true
        reportsButton.isHidden = true
        settingsButton.isHidden = true
        aboutButton.isHidden = true
        
        // 2. Fondo Degradado Premium
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0.0, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
        
        // 3. Setup ScrollView y ContentView
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])
        
        // 4. Setup Header (Profile, Grid, Notification)
        setupHeaderView()
        
        // 5. Setup Balance Card (Revenue)
        setupBalanceView()
        
        // 6. Setup Scrollable Module Cards
        setupModulesScrollView()
        
        // 8. Setup Ventas Recientes (Transactions)
        setupRecentSalesView()
        
        // 9. Setup Global Floating Tab Bar
        if let nav = navigationController {
            TabBarManager.shared.setupTabBar(in: nav)
        }
    }
    
    private func setupHeaderView() {
        // Menu Button (Grid) - Oculto para coincidir con el boceto
        menuButton.translatesAutoresizingMaskIntoConstraints = false
        menuButton.backgroundColor = UIColor.premiumGlassBg
        menuButton.layer.cornerRadius = 22
        menuButton.layer.borderWidth = 1
        menuButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        menuButton.tintColor = UIColor.premiumTextPrimary
        menuButton.setImage(UIImage(systemName: "square.grid.2x2.fill"), for: .normal)
        menuButton.addTarget(self, action: #selector(handleHeaderMenu), for: .touchUpInside)
        menuButton.isHidden = true
        contentView.addSubview(menuButton)
        
        // Profile Pill
        profilePill.translatesAutoresizingMaskIntoConstraints = false
        profilePill.backgroundColor = UIColor.premiumGlassBg
        profilePill.layer.cornerRadius = 18
        profilePill.layer.borderWidth = 1
        profilePill.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        profilePill.addTarget(self, action: #selector(handleProfileTap), for: .touchUpInside)
        contentView.addSubview(profilePill)
        
        // Profile Avatar inside pill
        profileAvatar.translatesAutoresizingMaskIntoConstraints = false
        profileAvatar.image = UIImage(systemName: "person.crop.circle.fill")
        profileAvatar.tintColor = UIColor.premiumAccentCyan
        profileAvatar.contentMode = .scaleAspectFit
        profileAvatar.clipsToBounds = true
        profileAvatar.layer.cornerRadius = 12
        profileAvatar.isUserInteractionEnabled = false
        profilePill.addSubview(profileAvatar)
        
        // Profile Label inside pill
        profileTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        profileTitleLabel.text = userName
        profileTitleLabel.textColor = UIColor.premiumTextPrimary
        profileTitleLabel.font = UIFont.systemFont(ofSize: 13, weight: .bold)
        profileTitleLabel.isUserInteractionEnabled = false
        profilePill.addSubview(profileTitleLabel)
        
        // Dot indicator inside pill
        let dotIndicator = UIView()
        dotIndicator.translatesAutoresizingMaskIntoConstraints = false
        dotIndicator.backgroundColor = UIColor.premiumAccentRed
        dotIndicator.layer.cornerRadius = 3
        dotIndicator.isUserInteractionEnabled = false
        profilePill.addSubview(dotIndicator)
        
        // Notification Button
        notificationButton.translatesAutoresizingMaskIntoConstraints = false
        notificationButton.backgroundColor = UIColor.premiumGlassBg
        notificationButton.layer.cornerRadius = 22
        notificationButton.layer.borderWidth = 1
        notificationButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        notificationButton.tintColor = UIColor.premiumTextPrimary
        notificationButton.setImage(UIImage(systemName: "bell.fill"), for: .normal)
        notificationButton.addTarget(self, action: #selector(handleNotificationTap), for: .touchUpInside)
        contentView.addSubview(notificationButton)
        
        // Red badge on notification button
        notificationBadge.translatesAutoresizingMaskIntoConstraints = false
        notificationBadge.backgroundColor = UIColor.premiumAccentRed
        notificationBadge.layer.cornerRadius = 4
        notificationButton.addSubview(notificationBadge)
        
        // Layout Constraints for Header
        let menuTop = menuButton.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 54)
        let notificationTop = notificationButton.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 54)
        
        self.menuButtonTopConstraint = menuTop
        self.notificationButtonTopConstraint = notificationTop
        
        NSLayoutConstraint.activate([
            menuButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            menuTop,
            menuButton.widthAnchor.constraint(equalToConstant: 44),
            menuButton.heightAnchor.constraint(equalToConstant: 44),
            
            profilePill.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            profilePill.centerYAnchor.constraint(equalTo: notificationButton.centerYAnchor),
            profilePill.heightAnchor.constraint(equalToConstant: 36),
            
            profileAvatar.leadingAnchor.constraint(equalTo: profilePill.leadingAnchor, constant: 6),
            profileAvatar.centerYAnchor.constraint(equalTo: profilePill.centerYAnchor),
            profileAvatar.widthAnchor.constraint(equalToConstant: 24),
            profileAvatar.heightAnchor.constraint(equalToConstant: 24),
            
            profileTitleLabel.leadingAnchor.constraint(equalTo: profileAvatar.trailingAnchor, constant: 8),
            profileTitleLabel.centerYAnchor.constraint(equalTo: profilePill.centerYAnchor),
            
            dotIndicator.leadingAnchor.constraint(equalTo: profileTitleLabel.trailingAnchor, constant: 8),
            dotIndicator.trailingAnchor.constraint(equalTo: profilePill.trailingAnchor, constant: -12),
            dotIndicator.centerYAnchor.constraint(equalTo: profilePill.centerYAnchor),
            dotIndicator.widthAnchor.constraint(equalToConstant: 6),
            dotIndicator.heightAnchor.constraint(equalToConstant: 6),
            
            notificationButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            notificationTop,
            notificationButton.widthAnchor.constraint(equalToConstant: 44),
            notificationButton.heightAnchor.constraint(equalToConstant: 44),
            
            notificationBadge.trailingAnchor.constraint(equalTo: notificationButton.trailingAnchor, constant: -12),
            notificationBadge.topAnchor.constraint(equalTo: notificationButton.topAnchor, constant: 12),
            notificationBadge.widthAnchor.constraint(equalToConstant: 8),
            notificationBadge.heightAnchor.constraint(equalToConstant: 8)
        ])
    }
    
    private func setupBalanceView() {
        balanceContainer.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(balanceContainer)
        
        balanceTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        balanceTitleLabel.text = "Ganancias del dia"
        balanceTitleLabel.textColor = UIColor.premiumTextSecondary
        balanceTitleLabel.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        balanceTitleLabel.textAlignment = .center
        balanceContainer.addSubview(balanceTitleLabel)
        
        balanceValueLabel.translatesAutoresizingMaskIntoConstraints = false
        balanceValueLabel.textColor = UIColor.premiumTextPrimary
        balanceValueLabel.font = UIFont.systemFont(ofSize: 36, weight: .bold)
        balanceValueLabel.textAlignment = .center
        balanceContainer.addSubview(balanceValueLabel)
        
        eyeButton.translatesAutoresizingMaskIntoConstraints = false
        eyeButton.tintColor = UIColor.premiumTextSecondary
        eyeButton.setImage(UIImage(systemName: "eye.fill"), for: .normal)
        eyeButton.addTarget(self, action: #selector(toggleBalance), for: .touchUpInside)
        balanceContainer.addSubview(eyeButton)
        
        NSLayoutConstraint.activate([
            balanceContainer.topAnchor.constraint(equalTo: notificationButton.bottomAnchor, constant: 28),
            balanceContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            balanceContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            balanceTitleLabel.topAnchor.constraint(equalTo: balanceContainer.topAnchor),
            balanceTitleLabel.centerXAnchor.constraint(equalTo: balanceContainer.centerXAnchor),
            
            balanceValueLabel.topAnchor.constraint(equalTo: balanceTitleLabel.bottomAnchor, constant: 8),
            balanceValueLabel.centerXAnchor.constraint(equalTo: balanceContainer.centerXAnchor, constant: -12),
            balanceValueLabel.bottomAnchor.constraint(equalTo: balanceContainer.bottomAnchor),
            
            eyeButton.leadingAnchor.constraint(equalTo: balanceValueLabel.trailingAnchor, constant: 8),
            eyeButton.centerYAnchor.constraint(equalTo: balanceValueLabel.centerYAnchor),
            eyeButton.widthAnchor.constraint(equalToConstant: 24),
            eyeButton.heightAnchor.constraint(equalToConstant: 24)
        ])
    }
    
    private func setupModulesScrollView() {
        modulesScrollView.translatesAutoresizingMaskIntoConstraints = false
        modulesScrollView.showsVerticalScrollIndicator = false
        modulesScrollView.alwaysBounceVertical = true
        contentView.addSubview(modulesScrollView)
        
        modulesStackView.translatesAutoresizingMaskIntoConstraints = false
        modulesStackView.axis = .vertical
        modulesStackView.spacing = 12
        modulesScrollView.addSubview(modulesStackView)
        
        NSLayoutConstraint.activate([
            modulesScrollView.topAnchor.constraint(equalTo: balanceContainer.bottomAnchor, constant: 24),
            modulesScrollView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            modulesScrollView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            modulesScrollView.heightAnchor.constraint(equalToConstant: 448), // Caben las 4 tarjetas
            
            modulesStackView.topAnchor.constraint(equalTo: modulesScrollView.topAnchor),
            modulesStackView.leadingAnchor.constraint(equalTo: modulesScrollView.leadingAnchor),
            modulesStackView.trailingAnchor.constraint(equalTo: modulesScrollView.trailingAnchor),
            modulesStackView.bottomAnchor.constraint(equalTo: modulesScrollView.bottomAnchor),
            modulesStackView.widthAnchor.constraint(equalTo: modulesScrollView.widthAnchor)
        ])
        
        // Crear las 4 tarjetas de módulos estilo banner (se removió Búsqueda Global y se añadió Compras)
        let prodCard = createModuleCard(
            backgroundImageName: "bg_products",
            title: "Gestión de Productos",
            subtitle: "0 artículos",
            selector: #selector(openProducts)
        )
        
        let cliCard = createModuleCard(
            backgroundImageName: "bg_customers",
            title: "Gestión de Clientes",
            subtitle: "0 registrados",
            selector: #selector(openCustomers)
        )
        
        let salesCard = createModuleCard(
            backgroundImageName: "bg_sales",
            title: "Gestión de Ventas",
            subtitle: "0 transacciones",
            selector: #selector(openSales)
        )
        
        let purchasesCard = createModuleCard(
            backgroundImageName: "bg_purchases",
            title: "Gestión de Compras",
            subtitle: "0 compras",
            selector: #selector(openPurchases)
        )
        
        modulesStackView.addArrangedSubview(prodCard)
        modulesStackView.addArrangedSubview(cliCard)
        modulesStackView.addArrangedSubview(salesCard)
        modulesStackView.addArrangedSubview(purchasesCard)
        
        // Guardar referencias a las etiquetas de conteo mediante búsqueda recursiva
        prodCountLabel = prodCard.findLabel(withSize: 13)
        cliCountLabel = cliCard.findLabel(withSize: 13)
        salesCountLabel = salesCard.findLabel(withSize: 13)
        purchasesCountLabel = purchasesCard.findLabel(withSize: 13)
    }
    
    private func createModuleCard(backgroundImageName: String, title: String, subtitle: String, selector: Selector) -> UIButton {
        let card = UIButton(type: .custom)
        card.translatesAutoresizingMaskIntoConstraints = false
        card.layer.cornerRadius = 20
        card.clipsToBounds = true
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        card.addTarget(self, action: selector, for: .touchUpInside)
        
        // Altura fija de cada tarjeta
        card.heightAnchor.constraint(equalToConstant: 100).isActive = true
        
        // Imagen de fondo
        let bgImageView = UIImageView()
        bgImageView.translatesAutoresizingMaskIntoConstraints = false
        bgImageView.image = UIImage(named: backgroundImageName)
        bgImageView.contentMode = .scaleAspectFill
        bgImageView.clipsToBounds = true
        bgImageView.isUserInteractionEnabled = false
        card.addSubview(bgImageView)
        
        // Capa oscura semi-transparente para asegurar legibilidad
        let overlayView = UIView()
        overlayView.translatesAutoresizingMaskIntoConstraints = false
        overlayView.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        overlayView.isUserInteractionEnabled = false
        card.addSubview(overlayView)
        
        // Text Stack (Título y Subtítulo)
        let textStack = UIStackView()
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.axis = .vertical
        textStack.spacing = 4
        textStack.alignment = .leading
        textStack.isUserInteractionEnabled = false
        card.addSubview(textStack)
        
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = title
        titleLabel.textColor = .white
        titleLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        titleLabel.isUserInteractionEnabled = false
        textStack.addArrangedSubview(titleLabel)
        
        let subtitleLabel = UILabel()
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.text = subtitle
        subtitleLabel.textColor = UIColor.white.withAlphaComponent(0.75)
        subtitleLabel.font = UIFont.systemFont(ofSize: 13, weight: .medium)
        subtitleLabel.isUserInteractionEnabled = false
        textStack.addArrangedSubview(subtitleLabel)
        
        // Chevron en el extremo derecho
        let chevronView = UIImageView()
        chevronView.translatesAutoresizingMaskIntoConstraints = false
        chevronView.image = UIImage(systemName: "chevron.right")
        chevronView.tintColor = UIColor.white.withAlphaComponent(0.8)
        chevronView.contentMode = .scaleAspectFit
        chevronView.isUserInteractionEnabled = false
        card.addSubview(chevronView)
        
        NSLayoutConstraint.activate([
            bgImageView.topAnchor.constraint(equalTo: card.topAnchor),
            bgImageView.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            bgImageView.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            bgImageView.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            
            overlayView.topAnchor.constraint(equalTo: card.topAnchor),
            overlayView.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            overlayView.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            overlayView.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            
            textStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            textStack.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            textStack.trailingAnchor.constraint(equalTo: chevronView.leadingAnchor, constant: -20),
            
            chevronView.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            chevronView.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            chevronView.widthAnchor.constraint(equalToConstant: 12),
            chevronView.heightAnchor.constraint(equalToConstant: 20)
        ])
        
        return card
    }
    
    private func setupQuickActionsView() {
        quickActionsTitle.translatesAutoresizingMaskIntoConstraints = false
        quickActionsTitle.text = "Accesos Rápidos"
        quickActionsTitle.textColor = UIColor.premiumTextPrimary
        quickActionsTitle.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        contentView.addSubview(quickActionsTitle)
        
        quickActionsScroll.translatesAutoresizingMaskIntoConstraints = false
        quickActionsScroll.showsHorizontalScrollIndicator = false
        contentView.addSubview(quickActionsScroll)
        
        let quickActionsStack = UIStackView()
        quickActionsStack.translatesAutoresizingMaskIntoConstraints = false
        quickActionsStack.axis = .horizontal
        quickActionsStack.spacing = 20
        quickActionsScroll.addSubview(quickActionsStack)
        
        NSLayoutConstraint.activate([
            quickActionsTitle.topAnchor.constraint(equalTo: modulesScrollView.bottomAnchor, constant: 32),
            quickActionsTitle.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            
            quickActionsScroll.topAnchor.constraint(equalTo: quickActionsTitle.bottomAnchor, constant: 16),
            quickActionsScroll.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            quickActionsScroll.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            quickActionsScroll.heightAnchor.constraint(equalToConstant: 90),
            
            quickActionsStack.leadingAnchor.constraint(equalTo: quickActionsScroll.leadingAnchor, constant: 24),
            quickActionsStack.trailingAnchor.constraint(equalTo: quickActionsScroll.trailingAnchor, constant: -24),
            quickActionsStack.topAnchor.constraint(equalTo: quickActionsScroll.topAnchor),
            quickActionsStack.bottomAnchor.constraint(equalTo: quickActionsScroll.bottomAnchor),
            quickActionsStack.heightAnchor.constraint(equalTo: quickActionsScroll.heightAnchor)
        ])
        
        // Crear botones de acciones rápidas (círculos)
        let act1 = createQuickActionButton(iconName: "plus.circle.fill", title: "Nuevo Prod", color: UIColor.premiumAccentRed, selector: #selector(handleAddProduct))
        let act2 = createQuickActionButton(iconName: "person.badge.plus", title: "Nuevo Cli", color: UIColor.premiumAccentCyan, selector: #selector(handleAddCustomer))
        let act3 = createQuickActionButton(iconName: "cart.badge.plus", title: "Nueva Venta", color: UIColor.premiumAccentOrange, selector: #selector(handleAddSale))
        let act4 = createQuickActionButton(iconName: "map.fill", title: "Ver Mapa", color: UIColor.premiumAccentGreen, selector: #selector(openMap))
        let act5 = createQuickActionButton(iconName: "chart.bar.fill", title: "Reportes", color: .systemPink, selector: #selector(openReports))
        
        quickActionsStack.addArrangedSubview(act1)
        quickActionsStack.addArrangedSubview(act2)
        quickActionsStack.addArrangedSubview(act3)
        quickActionsStack.addArrangedSubview(act4)
        quickActionsStack.addArrangedSubview(act5)
    }
    
    private func createQuickActionButton(iconName: String, title: String, color: UIColor, selector: Selector) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        
        let button = UIButton(type: .custom)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor.premiumGlassBg
        button.layer.cornerRadius = 25
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        button.tintColor = color
        button.setImage(UIImage(systemName: iconName), for: .normal)
        button.addTarget(self, action: selector, for: .touchUpInside)
        container.addSubview(button)
        
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = title
        label.textColor = UIColor.premiumTextSecondary
        label.font = UIFont.systemFont(ofSize: 11, weight: .medium)
        label.textAlignment = .center
        container.addSubview(label)
        
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: 70),
            
            button.topAnchor.constraint(equalTo: container.topAnchor),
            button.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            button.widthAnchor.constraint(equalToConstant: 50),
            button.heightAnchor.constraint(equalToConstant: 50),
            
            label.topAnchor.constraint(equalTo: button.bottomAnchor, constant: 6),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        
        return container
    }
    
    private func setupRecentSalesView() {
        let recentTitle = UILabel()
        recentTitle.translatesAutoresizingMaskIntoConstraints = false
        recentTitle.text = "Ventas Recientes"
        recentTitle.textColor = UIColor.premiumTextPrimary
        recentTitle.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        contentView.addSubview(recentTitle)
        
        let filterBtn = UIButton(type: .system)
        filterBtn.translatesAutoresizingMaskIntoConstraints = false
        filterBtn.tintColor = UIColor.premiumTextSecondary
        filterBtn.setImage(UIImage(systemName: "line.3.horizontal.decrease.circle"), for: .normal)
        filterBtn.addTarget(self, action: #selector(openSales), for: .touchUpInside)
        contentView.addSubview(filterBtn)
        
        recentSalesStack.translatesAutoresizingMaskIntoConstraints = false
        recentSalesStack.axis = .vertical
        recentSalesStack.spacing = 10
        contentView.addSubview(recentSalesStack)
        
        NSLayoutConstraint.activate([
            recentTitle.topAnchor.constraint(equalTo: modulesScrollView.bottomAnchor, constant: 32),
            recentTitle.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            
            filterBtn.centerYAnchor.constraint(equalTo: recentTitle.centerYAnchor),
            filterBtn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            filterBtn.widthAnchor.constraint(equalToConstant: 24),
            filterBtn.heightAnchor.constraint(equalToConstant: 24),
            
            recentSalesStack.topAnchor.constraint(equalTo: recentTitle.bottomAnchor, constant: 16),
            recentSalesStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            recentSalesStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            recentSalesStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20)
        ])
    }
    

    @objc private func handleProfileTap() {
        let bottomSheet = ProfileBottomSheetViewController()
        bottomSheet.userName = userName
        bottomSheet.onAboutTap = { [weak self] in
            self?.openAbout()
        }
        bottomSheet.onLogoutTap = { [weak self] in
            self?.handleLogout()
        }
        
        if let sheet = bottomSheet.sheetPresentationController {
            sheet.detents = [.medium()]
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = 24
        }
        
        present(bottomSheet, animated: true)
    }
    
    @objc private func handleHeaderMenu() {
        handleProfileTap()
    }
    
    @objc private func handleNotificationTap() {
        // Mark notifications as viewed
        UserDefaults.standard.set(Date(), forKey: "lastViewedNotificationsDate")
        notificationBadge.isHidden = true
        
        let context = PersistenceController.shared.container.viewContext
        let notificationsView = NotificationListView()
            .environment(\.managedObjectContext, context)
            
        let hostingController = UIHostingController(rootView: notificationsView)
        
        if let sheet = hostingController.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
            sheet.preferredCornerRadius = 24
        }
        
        present(hostingController, animated: true)
    }
    
    @objc private func toggleBalance() {
        isBalanceHidden.toggle()
        updateBalanceDisplay()
    }
    
    private func updateBalanceDisplay() {
        if isBalanceHidden {
            balanceValueLabel.text = "••••••"
            eyeButton.setImage(UIImage(systemName: "eye.slash.fill"), for: .normal)
        } else {
            let context = PersistenceController.shared.container.viewContext
            let saleReq = NSFetchRequest<Sale>(entityName: "Sale")
            let sales = (try? context.fetch(saleReq)) ?? []
            
            let calendar = Calendar.current
            let todaySales = sales.filter { sale in
                if let date = sale.fechaVenta {
                     return calendar.isDateInToday(date)
                }
                return false
            }
            let todayProfit = todaySales.map { calculateProfit(for: $0, in: context) }.reduce(0.0, +)
            balanceValueLabel.text = currency(todayProfit)
            eyeButton.setImage(UIImage(systemName: "eye.fill"), for: .normal)
        }
    }
    
    private func calculateProfit(for sale: Sale, in context: NSManagedObjectContext) -> Double {
        let productName = sale.productName ?? ""
        let req = NSFetchRequest<Compra>(entityName: "Compra")
        req.predicate = NSPredicate(format: "producto == %@", productName)
        
        let purchases = (try? context.fetch(req)) ?? []
        let unitCost: Double
        
        if !purchases.isEmpty {
            // Promedio ponderado (Weighted Average Cost)
            let totalQty = purchases.reduce(0) { $0 + Int($1.cantidad) }
            let totalCost = purchases.reduce(0.0) { $0 + ($1.precioUnitario * Double($1.cantidad)) }
            if totalQty > 0 {
                unitCost = totalCost / Double(totalQty)
            } else {
                let sorted = purchases.sorted { ($0.fechaCompra ?? Date.distantPast) > ($1.fechaCompra ?? Date.distantPast) }
                unitCost = sorted.first?.precioUnitario ?? (sale.precio * 0.70)
            }
        } else {
            // Margen estimado del 30% (costo es 70% del precio de venta unitario)
            unitCost = sale.precio * 0.70
        }
        
        let netRevenue = sale.subtotal
        let cogs = unitCost * Double(sale.quantity)
        return netRevenue - cogs
    }
    
    private func updateRecentSalesList() {
        recentSalesStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        let sales = fetchRecentSales()
        
        if sales.isEmpty {
            let placeholderLabel = UILabel()
            placeholderLabel.text = "No hay ventas registradas."
            placeholderLabel.textColor = UIColor.white.withAlphaComponent(0.4)
            placeholderLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
            placeholderLabel.textAlignment = .center
            recentSalesStack.addArrangedSubview(placeholderLabel)
            placeholderLabel.heightAnchor.constraint(equalToConstant: 64).isActive = true
        } else {
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            formatter.timeStyle = .none
            
            for sale in sales {
                let row = createTransactionRow(
                    sale: sale,
                    title: sale.productName ?? "Producto",
                    subtitle: "\(sale.customerName ?? "Cliente") • \(formatter.string(from: sale.fechaVenta ?? Date()))",
                    amount: "+\(currency(sale.total))",
                    iconName: "cart.fill"
                )
                recentSalesStack.addArrangedSubview(row)
            }
        }
    }
    
    private func fetchRecentSales() -> [Sale] {
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Sale>(entityName: "Sale")
        request.sortDescriptors = [NSSortDescriptor(key: "fechaVenta", ascending: false)]
        request.fetchLimit = 5
        return (try? context.fetch(request)) ?? []
    }
    
    private func createTransactionRow(sale: Sale, title: String, subtitle: String, amount: String, iconName: String) -> SaleButton {
        let row = SaleButton(type: .custom)
        row.sale = sale
        row.backgroundColor = UIColor.premiumGlassBg
        row.layer.cornerRadius = 14
        row.layer.borderWidth = 1
        row.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        row.translatesAutoresizingMaskIntoConstraints = false
        row.heightAnchor.constraint(equalToConstant: 64).isActive = true
        
        row.addTarget(self, action: #selector(handleRecentSaleTap(_:)), for: .touchUpInside)
        
        let iconCircle = UIView()
        iconCircle.translatesAutoresizingMaskIntoConstraints = false
        iconCircle.backgroundColor = UIColor.premiumSoft
        iconCircle.layer.cornerRadius = 20
        iconCircle.isUserInteractionEnabled = false
        row.addSubview(iconCircle)
        
        let iconView = UIImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.image = UIImage(systemName: iconName)
        iconView.tintColor = UIColor.premiumAccentPurple
        iconView.contentMode = .scaleAspectFit
        iconCircle.addSubview(iconView)
        
        let textStack = UIStackView()
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.axis = .vertical
        textStack.spacing = 4
        textStack.isUserInteractionEnabled = false
        row.addSubview(textStack)
        
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        textStack.addArrangedSubview(titleLabel)
        
        let subtitleLabel = UILabel()
        subtitleLabel.text = subtitle
        subtitleLabel.textColor = UIColor.premiumTextSecondary
        subtitleLabel.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        textStack.addArrangedSubview(subtitleLabel)
        
        let amountLabel = UILabel()
        amountLabel.translatesAutoresizingMaskIntoConstraints = false
        amountLabel.text = amount
        amountLabel.textColor = UIColor.premiumTextPrimary
        amountLabel.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        amountLabel.textAlignment = .right
        amountLabel.isUserInteractionEnabled = false
        row.addSubview(amountLabel)
        
        NSLayoutConstraint.activate([
            iconCircle.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 12),
            iconCircle.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            iconCircle.widthAnchor.constraint(equalToConstant: 40),
            iconCircle.heightAnchor.constraint(equalToConstant: 40),
            
            iconView.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18),
            
            textStack.leadingAnchor.constraint(equalTo: iconCircle.trailingAnchor, constant: 12),
            textStack.trailingAnchor.constraint(equalTo: amountLabel.leadingAnchor, constant: -12),
            textStack.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            
            amountLabel.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -16),
            amountLabel.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            amountLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80)
        ])
        
        return row
    }
    
    @objc private func handleRecentSaleTap(_ sender: SaleButton) {
        guard let sale = sender.sale else { return }
        let detailVC = DetalleVentaViewController()
        detailVC.sale = sale
        self.navigationController?.pushViewController(detailVC, animated: true)
    }
    
    @objc private func handleAddProduct() {
        self.performSegue(withIdentifier: "MenuToFormularioProducto", sender: nil)
    }
    
    @objc private func handleAddCustomer() {
        self.performSegue(withIdentifier: "MenuToFormularioCliente", sender: nil)
    }
    
    @objc private func handleAddSale() {
        self.performSegue(withIdentifier: "MenuToRegistroVenta", sender: nil)
    }

    private func loadMetrics() {
        if let profileTitleLabel = profileTitleLabel as UILabel? {
            profileTitleLabel.text = userName
        }
        
        let context = PersistenceController.shared.container.viewContext
        
        // Count products
        let prodReq = NSFetchRequest<Product>(entityName: "Product")
        let prodCount = (try? context.count(for: prodReq)) ?? 0
        prodCountLabel?.text = "\(prodCount) artículos"
        
        // Count customers
        let cliReq = NSFetchRequest<Customer>(entityName: "Customer")
        let cliCount = (try? context.count(for: cliReq)) ?? 0
        cliCountLabel?.text = "\(cliCount) registrados"
        
        // Count sales
        let saleReq = NSFetchRequest<Sale>(entityName: "Sale")
        let salesCount = (try? context.count(for: saleReq)) ?? 0
        salesCountLabel?.text = "\(salesCount) transacciones"
        
        // Count purchases
        let purchaseReq = NSFetchRequest<Compra>(entityName: "Compra")
        let purchaseCount = (try? context.count(for: purchaseReq)) ?? 0
        purchasesCountLabel?.text = "\(purchaseCount) compras"
        
        updateBalanceDisplay()
        updateRecentSalesList()
        
        // Check if there are unseen notifications
        let notifyStock = UserDefaults.standard.object(forKey: "notifyStock") as? Bool ?? true
        let notifySales = UserDefaults.standard.object(forKey: "notifySales") as? Bool ?? true
        let notifyPurchases = UserDefaults.standard.object(forKey: "notifyPurchases") as? Bool ?? true
        
        var dates = [Date]()
        
        if notifyStock {
            let prodReq = NSFetchRequest<Product>(entityName: "Product")
            prodReq.predicate = NSPredicate(format: "stock <= 5")
            if let lowStockProducts = try? context.fetch(prodReq) {
                for prod in lowStockProducts {
                    dates.append(prod.createdAt ?? Date.distantPast)
                }
            }
        }
        
        if notifySales {
            let saleReq = NSFetchRequest<Sale>(entityName: "Sale")
            saleReq.fetchLimit = 5
            saleReq.sortDescriptors = [NSSortDescriptor(keyPath: \Sale.date, ascending: false)]
            if let recentSales = try? context.fetch(saleReq) {
                for sale in recentSales {
                    dates.append(sale.date ?? Date.distantPast)
                }
            }
        }
        
        if notifyPurchases {
            let purchaseReq = NSFetchRequest<Compra>(entityName: "Compra")
            purchaseReq.fetchLimit = 5
            purchaseReq.sortDescriptors = [NSSortDescriptor(keyPath: \Compra.fechaCompra, ascending: false)]
            if let recentPurchases = try? context.fetch(purchaseReq) {
                for purchase in recentPurchases {
                    dates.append(purchase.fechaCompra ?? Date.distantPast)
                }
            }
        }
        
        let lastViewed = UserDefaults.standard.object(forKey: "lastViewedNotificationsDate") as? Date ?? Date.distantPast
        let latestDate = dates.max() ?? Date.distantPast
        
        notificationBadge.isHidden = (latestDate <= lastViewed || dates.isEmpty)
    }
    
    @objc private func handleLogout() {
        let alert = UIAlertController(title: "Cerrar sesión", message: "¿Estás seguro de que deseas salir?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Cerrar sesión", style: .destructive) { [weak self] _ in
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            if let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController") as? LoginViewController {
                self?.navigationController?.setViewControllers([loginVC], animated: true)
            }
        })
        present(alert, animated: true)
    }
    
    @objc private func openProducts() {
        self.performSegue(withIdentifier: "MenuToListaProductos", sender: nil)
    }
    
    @objc private func openCustomers() {
        self.performSegue(withIdentifier: "MenuToListaClientes", sender: nil)
    }
    
    @objc private func openSales() {
        self.performSegue(withIdentifier: "MenuToListaVentas", sender: nil)
    }
    
    @objc private func openPurchases() {
        self.performSegue(withIdentifier: "MenuToListaCompras", sender: nil)
    }
    
    @objc private func openSearch() {
        self.performSegue(withIdentifier: "MenuToBusquedas", sender: nil)
    }
    
    @objc private func openMap() {
        self.performSegue(withIdentifier: "MenuToMapa", sender: nil)
    }
    
    @objc private func openReports() {
        self.performSegue(withIdentifier: "MenuToReportes", sender: nil)
    }
    
    @objc private func openSettings() {
        self.performSegue(withIdentifier: "MenuToConfiguracion", sender: nil)
    }
    
    @objc private func openAbout() {
        self.performSegue(withIdentifier: "MenuToAcercaDe", sender: nil)
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            updateGradientColors()
            updateLayerBorders()
        }
    }
    
    private func updateGradientColors() {
        gradientLayer.colors = [
            UIColor.premiumDynamicStart.cgColor,
            UIColor.premiumDynamicEnd.cgColor
        ]
    }
    
    private func updateLayerBorders() {
        let borderColor = UIColor.premiumGlassBorder.cgColor
        menuButton.layer.borderColor = borderColor
        profilePill.layer.borderColor = borderColor
        notificationButton.layer.borderColor = borderColor
        
        for view in recentSalesStack.arrangedSubviews {
            view.layer.borderColor = borderColor
        }
    }
}

class SaleButton: UIButton {
    var sale: Sale?
}

extension UIView {
    func findLabel(withSize size: CGFloat) -> UILabel? {
        if let label = self as? UILabel, label.font.pointSize == size {
            return label
        }
        for subview in subviews {
            if let found = subview.findLabel(withSize: size) {
                return found
            }
        }
        return nil
    }
}

// MARK: - Profile Bottom Sheet VC
class ProfileBottomSheetViewController: UIViewController {
    var userName: String = ""
    var onAboutTap: (() -> Void)?
    var onLogoutTap: (() -> Void)?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    private func setupUI() {
        view.backgroundColor = UIColor.premiumSoft
        
        // Main Container Stack View
        let mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.alignment = .center
        mainStack.spacing = 16
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mainStack)
        
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            mainStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            mainStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])
        
        let titleLabel = UILabel()
        titleLabel.text = "Mi Perfil"
        titleLabel.textColor = UIColor.premiumTextPrimary
        titleLabel.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        mainStack.addArrangedSubview(titleLabel)
        
        let avatar = UIImageView()
        avatar.image = UIImage(systemName: "person.crop.circle.fill")
        avatar.tintColor = UIColor.premiumAccentCyan
        avatar.contentMode = .scaleAspectFit
        avatar.translatesAutoresizingMaskIntoConstraints = false
        avatar.widthAnchor.constraint(equalToConstant: 72).isActive = true
        avatar.heightAnchor.constraint(equalToConstant: 72).isActive = true
        mainStack.addArrangedSubview(avatar)
        
        let infoStack = UIStackView()
        infoStack.axis = .vertical
        infoStack.alignment = .center
        infoStack.spacing = 4
        
        let nameLabel = UILabel()
        nameLabel.text = userName
        nameLabel.textColor = UIColor.premiumTextPrimary
        nameLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        infoStack.addArrangedSubview(nameLabel)
        
        let roleLabel = UILabel()
        roleLabel.text = "Sesión Activa"
        roleLabel.textColor = UIColor.premiumTextSecondary
        roleLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        infoStack.addArrangedSubview(roleLabel)
        
        mainStack.addArrangedSubview(infoStack)
        
        // Spacer between info and buttons
        let spacer = UIView()
        spacer.translatesAutoresizingMaskIntoConstraints = false
        spacer.heightAnchor.constraint(equalToConstant: 12).isActive = true
        mainStack.addArrangedSubview(spacer)
        
        // Buttons Stack
        let buttonsStack = UIStackView()
        buttonsStack.axis = .vertical
        buttonsStack.spacing = 12
        buttonsStack.distribution = .fillEqually
        buttonsStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(buttonsStack)
        
        NSLayoutConstraint.activate([
            buttonsStack.topAnchor.constraint(equalTo: mainStack.bottomAnchor, constant: 16),
            buttonsStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            buttonsStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            buttonsStack.heightAnchor.constraint(equalToConstant: 110)
        ])
        
        // About Button
        let aboutButton = UIButton(type: .custom)
        aboutButton.backgroundColor = UIColor.premiumGlassBg
        aboutButton.layer.cornerRadius = 14
        aboutButton.layer.borderWidth = 1
        aboutButton.layer.borderColor = UIColor.premiumGlassBorder.cgColor
        
        let aboutTitle = UILabel()
        aboutTitle.text = "Acerca de TecStore"
        aboutTitle.textColor = UIColor.premiumTextPrimary
        aboutTitle.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        aboutTitle.translatesAutoresizingMaskIntoConstraints = false
        aboutButton.addSubview(aboutTitle)
        
        let aboutIcon = UIImageView(image: UIImage(systemName: "info.circle.fill"))
        aboutIcon.tintColor = UIColor.premiumAccentCyan
        aboutIcon.contentMode = .scaleAspectFit
        aboutIcon.translatesAutoresizingMaskIntoConstraints = false
        aboutButton.addSubview(aboutIcon)
        
        let aboutChevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        aboutChevron.tintColor = UIColor.premiumTextSecondary
        aboutChevron.contentMode = .scaleAspectFit
        aboutChevron.translatesAutoresizingMaskIntoConstraints = false
        aboutButton.addSubview(aboutChevron)
        
        NSLayoutConstraint.activate([
            aboutIcon.leadingAnchor.constraint(equalTo: aboutButton.leadingAnchor, constant: 16),
            aboutIcon.centerYAnchor.constraint(equalTo: aboutButton.centerYAnchor),
            aboutIcon.widthAnchor.constraint(equalToConstant: 20),
            aboutIcon.heightAnchor.constraint(equalToConstant: 20),
            
            aboutTitle.leadingAnchor.constraint(equalTo: aboutIcon.trailingAnchor, constant: 12),
            aboutTitle.centerYAnchor.constraint(equalTo: aboutButton.centerYAnchor),
            
            aboutChevron.trailingAnchor.constraint(equalTo: aboutButton.trailingAnchor, constant: -16),
            aboutChevron.centerYAnchor.constraint(equalTo: aboutButton.centerYAnchor),
            aboutChevron.widthAnchor.constraint(equalToConstant: 10),
            aboutChevron.heightAnchor.constraint(equalToConstant: 16)
        ])
        
        aboutButton.addTarget(self, action: #selector(handleAboutTap), for: .touchUpInside)
        buttonsStack.addArrangedSubview(aboutButton)
        
        // Logout Button
        let logoutButton = UIButton(type: .custom)
        logoutButton.backgroundColor = UIColor.premiumAccentRed.withAlphaComponent(0.15)
        logoutButton.layer.cornerRadius = 14
        logoutButton.layer.borderWidth = 1
        logoutButton.layer.borderColor = UIColor.premiumAccentRed.withAlphaComponent(0.3).cgColor
        
        let logoutTitle = UILabel()
        logoutTitle.text = "Cerrar sesión"
        logoutTitle.textColor = UIColor.premiumAccentRed
        logoutTitle.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        logoutTitle.translatesAutoresizingMaskIntoConstraints = false
        logoutButton.addSubview(logoutTitle)
        
        let logoutIcon = UIImageView(image: UIImage(systemName: "rectangle.portrait.and.arrow.forward"))
        logoutIcon.tintColor = UIColor.premiumAccentRed
        logoutIcon.contentMode = .scaleAspectFit
        logoutIcon.translatesAutoresizingMaskIntoConstraints = false
        logoutButton.addSubview(logoutIcon)
        
        NSLayoutConstraint.activate([
            logoutIcon.leadingAnchor.constraint(equalTo: logoutButton.leadingAnchor, constant: 16),
            logoutIcon.centerYAnchor.constraint(equalTo: logoutButton.centerYAnchor),
            logoutIcon.widthAnchor.constraint(equalToConstant: 20),
            logoutIcon.heightAnchor.constraint(equalToConstant: 20),
            
            logoutTitle.leadingAnchor.constraint(equalTo: logoutIcon.trailingAnchor, constant: 12),
            logoutTitle.centerYAnchor.constraint(equalTo: logoutButton.centerYAnchor),
        ])
        
        logoutButton.addTarget(self, action: #selector(handleLogoutTap), for: .touchUpInside)
        buttonsStack.addArrangedSubview(logoutButton)
    }
    
    @objc private func handleAboutTap() {
        dismiss(animated: true) { [weak self] in
            self?.onAboutTap?()
        }
    }
    
    @objc private func handleLogoutTap() {
        dismiss(animated: true) { [weak self] in
            self?.onLogoutTap?()
        }
    }
}

