//
//  TabBarManager.swift
//  TecStore
//
//  Gestor global programático de la barra de acciones flotante (Tab Bar).
//

import UIKit

class TabBarManager: NSObject, UINavigationControllerDelegate {
    static let shared = TabBarManager()
    
    private var floatingTabBar: UIView?
    private var activeTabOverlay: UIView?
    private var activeTabOverlayCenterXConstraint: NSLayoutConstraint?
    private var tabsStack: UIStackView?
    
    private var isHidden = false
    private var isCreated = false
    
    weak var navigationController: UINavigationController? {
        didSet {
            navigationController?.delegate = self
        }
    }
    
    func setupTabBar(in nav: UINavigationController) {
        self.navigationController = nav
        if !isCreated {
            createTabBar(in: nav.view)
            isCreated = true
            isHidden = false
        }
        showTabBar(animated: false)
        updateTabSelection(for: nav.topViewController)
    }
    
    private func createTabBar(in containerView: UIView) {
        let bar = UIView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.backgroundColor = UIColor(white: 0.1, alpha: 0.9)
        bar.layer.cornerRadius = 32
        bar.layer.borderWidth = 1
        bar.layer.borderColor = UIColor.white.withAlphaComponent(0.08).cgColor
        
        // Sombra
        bar.layer.shadowColor = UIColor.black.cgColor
        bar.layer.shadowOffset = CGSize(width: 0, height: 8)
        bar.layer.shadowRadius = 12
        bar.layer.shadowOpacity = 0.4
        
        containerView.addSubview(bar)
        self.floatingTabBar = bar
        
        NSLayoutConstraint.activate([
            bar.bottomAnchor.constraint(equalTo: containerView.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            bar.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 24),
            bar.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -24),
            bar.heightAnchor.constraint(equalToConstant: 64)
        ])
        
        // Indicador de pestaña activa (Overlay)
        let overlay = UIView()
        overlay.translatesAutoresizingMaskIntoConstraints = false
        overlay.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        overlay.layer.cornerRadius = 24
        overlay.layer.borderWidth = 1
        overlay.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        bar.addSubview(overlay)
        self.activeTabOverlay = overlay
        
        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        bar.addSubview(stack)
        self.tabsStack = stack
        
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: bar.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -4)
        ])
        
        let homeTab = createTabItem(iconName: "house.fill", title: "Inicio", index: 0)
        let mapTab = createTabItem(iconName: "map.fill", title: "Mapa", index: 1)
        let reportsTab = createTabItem(iconName: "chart.bar.fill", title: "Reportes", index: 2)
        let settingsTab = createTabItem(iconName: "gearshape.fill", title: "Ajustes", index: 3)
        
        stack.addArrangedSubview(homeTab)
        stack.addArrangedSubview(mapTab)
        stack.addArrangedSubview(reportsTab)
        stack.addArrangedSubview(settingsTab)
        
        // Constraints de tamaño del overlay
        overlay.widthAnchor.constraint(equalTo: homeTab.widthAnchor, constant: -8).isActive = true
        overlay.heightAnchor.constraint(equalToConstant: 48).isActive = true
        overlay.centerYAnchor.constraint(equalTo: bar.centerYAnchor).isActive = true
        
        let xConstraint = overlay.centerXAnchor.constraint(equalTo: homeTab.centerXAnchor)
        xConstraint.isActive = true
        activeTabOverlayCenterXConstraint = xConstraint
    }
    
    private func createTabItem(iconName: String, title: String, index: Int) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        
        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 4
        stack.alignment = .center
        container.addSubview(stack)
        
        let iconView = UIImageView()
        iconView.image = UIImage(systemName: iconName)
        iconView.tintColor = .white
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.widthAnchor.constraint(equalToConstant: 20).isActive = true
        iconView.heightAnchor.constraint(equalToConstant: 20).isActive = true
        stack.addArrangedSubview(iconView)
        
        let label = UILabel()
        label.text = title
        label.textColor = .white
        label.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        label.textAlignment = .center
        stack.addArrangedSubview(label)
        
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        
        let button = UIButton(type: .custom)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.tag = index
        button.addTarget(self, action: #selector(handleTabSelect(_:)), for: .touchUpInside)
        container.addSubview(button)
        
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            button.topAnchor.constraint(equalTo: container.topAnchor),
            button.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        
        return container
    }
    
    @objc private func handleTabSelect(_ sender: UIButton) {
        let index = sender.tag
        selectTab(at: index)
    }
    
    private func selectTab(at index: Int) {
        guard let nav = navigationController else { return }
        
        // Buscar MenuPrincipalViewController en la pila actual
        guard let menuVCIndex = nav.viewControllers.firstIndex(where: { $0 is MenuPrincipalViewController }) else {
            return
        }
        
        let baseControllers = Array(nav.viewControllers[0...menuVCIndex])
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        switch index {
        case 0:
            if nav.topViewController is MenuPrincipalViewController { return }
            nav.popToViewController(baseControllers.last!, animated: true)
        case 1:
            if nav.topViewController is MapaViewController { return }
            let vc = storyboard.instantiateViewController(withIdentifier: "MapaViewController")
            nav.setViewControllers(baseControllers + [vc], animated: true)
        case 2:
            if nav.topViewController is ReportesViewController { return }
            let vc = storyboard.instantiateViewController(withIdentifier: "ReportesViewController")
            nav.setViewControllers(baseControllers + [vc], animated: true)
        case 3:
            if nav.topViewController is ConfiguracionViewController { return }
            let vc = storyboard.instantiateViewController(withIdentifier: "ConfiguracionViewController")
            nav.setViewControllers(baseControllers + [vc], animated: true)
        default:
            break
        }
    }
    
    func showTabBar(animated: Bool = true) {
        guard let bar = floatingTabBar, isHidden else { return }
        isHidden = false
        bar.superview?.bringSubviewToFront(bar)
        if animated {
            UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseOut, animations: {
                bar.transform = .identity
                bar.alpha = 1.0
            }, completion: nil)
        } else {
            bar.transform = .identity
            bar.alpha = 1.0
        }
    }
    
    func hideTabBar(animated: Bool = true) {
        guard let bar = floatingTabBar, !isHidden else { return }
        isHidden = true
        if animated {
            UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseIn, animations: {
                bar.transform = CGAffineTransform(translationX: 0, y: 120)
                bar.alpha = 0.0
            }, completion: nil)
        } else {
            bar.transform = CGAffineTransform(translationX: 0, y: 120)
            bar.alpha = 0.0
        }
    }
    
    private func updateTabSelection(for viewController: UIViewController?) {
        guard let vc = viewController, let stack = tabsStack else { return }
        let targetIndex: Int?
        if vc is MenuPrincipalViewController {
            targetIndex = 0
        } else if vc is MapaViewController {
            targetIndex = 1
        } else if vc is ReportesViewController {
            targetIndex = 2
        } else if vc is ConfiguracionViewController {
            targetIndex = 3
        } else {
            targetIndex = nil
        }
        
        guard let index = targetIndex, index < stack.arrangedSubviews.count else { return }
        let targetView = stack.arrangedSubviews[index]
        
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: .curveEaseInOut, animations: {
            self.activeTabOverlayCenterXConstraint?.isActive = false
            let newConstraint = self.activeTabOverlay?.centerXAnchor.constraint(equalTo: targetView.centerXAnchor)
            newConstraint?.isActive = true
            self.activeTabOverlayCenterXConstraint = newConstraint
            self.floatingTabBar?.layoutIfNeeded()
        }, completion: nil)
    }
    
    // MARK: - UINavigationControllerDelegate
    
    func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        let isAuthScreen = viewController is LoginViewController || viewController is RegistroUsuarioViewController
        
        if isAuthScreen {
            hideTabBar(animated: animated)
            viewController.additionalSafeAreaInsets.bottom = 0
        } else {
            showTabBar(animated: animated)
            viewController.additionalSafeAreaInsets.bottom = 80
            updateTabSelection(for: viewController)
        }
    }
}
