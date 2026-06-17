//
//  SceneDelegate.swift
//  TecStore
//
//  UIKit scene configuration. Loads the Main Storyboard programmatically.
//

import UIKit
import CoreData

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = (scene as? UIWindowScene) else { 
            return 
        }

        let window = UIWindow(windowScene: windowScene)
        
        // Cargar y aplicar el tema guardado en UserDefaults
        let savedTheme = UserDefaults.standard.string(forKey: "selectedTheme") ?? "Sistema"
        let style: UIUserInterfaceStyle
        switch savedTheme {
        case "Claro": style = .light
        case "Oscuro": style = .dark
        default: style = .unspecified
        }
        window.overrideUserInterfaceStyle = style
        
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
        let navController = UINavigationController(rootViewController: loginVC)
        
        // Configura el color de tinte global de la navegación usando el azul del tema (Theme.blue)
        navController.navigationBar.tintColor = UIColor(red: 0.02, green: 0.32, blue: 0.65, alpha: 1.0)
        
        window.rootViewController = navController
        self.window = window
        window.makeKeyAndVisible()
    }

    func sceneDidDisconnect(_ scene: UIScene) {}

    func sceneDidBecomeActive(_ scene: UIScene) {}

    func sceneWillResignActive(_ scene: UIScene) {}

    func sceneWillEnterForeground(_ scene: UIScene) {}

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Guarda los cambios de Core Data cuando la app pasa al segundo plano
        let context = PersistenceController.shared.container.viewContext
        if context.hasChanges {
            try? context.save()
        }
    }
}
