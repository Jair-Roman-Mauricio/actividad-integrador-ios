//  PANTALLA UIKIT: RegistroUsuarioViewController
//  Pantalla de Registro de Usuario en UIKit conectada al Storyboard.
//

import UIKit
import CoreData

class RegistroUsuarioViewController: UIViewController {

    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var nameTextField: UITextField!
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    
    @IBOutlet weak var registerButton: UIButton!
    @IBOutlet weak var loginButton: UIButton!
    
    private let bgImageView = UIImageView()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        setupUI()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        bgImageView.frame = view.bounds
    }
    
    private func setupUI() {
        title = "Registro"
        navigationController?.isNavigationBarHidden = true
        
        // 1. Imagen de Fondo Premium (mismo que login)
        bgImageView.image = UIImage(named: "login_bg")
        bgImageView.contentMode = .scaleAspectFill
        bgImageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(bgImageView, at: 0)
        
        // Ajustar visibilidad inicial de la imagen
        bgImageView.alpha = 1.0
        
        // 2. Limpiar restricciones automáticas del Storyboard
        titleLabel.clearConstraints()
        nameTextField.clearConstraints()
        emailTextField.clearConstraints()
        passwordTextField.clearConstraints()
        registerButton.clearConstraints()
        loginButton.clearConstraints()
        
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        nameTextField.translatesAutoresizingMaskIntoConstraints = false
        emailTextField.translatesAutoresizingMaskIntoConstraints = false
        passwordTextField.translatesAutoresizingMaskIntoConstraints = false
        registerButton.translatesAutoresizingMaskIntoConstraints = false
        loginButton.translatesAutoresizingMaskIntoConstraints = false
        
        // 3. Configurar restricciones de Auto Layout por Código (perfectamente responsivo y balanceado)
        NSLayoutConstraint.activate([
            // loginButton ("Volver al Login") abajo
            loginButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -32),
            loginButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            loginButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            loginButton.heightAnchor.constraint(equalToConstant: 54),
            
            // registerButton ("Registrar e ingresar") arriba de loginButton
            registerButton.bottomAnchor.constraint(equalTo: loginButton.topAnchor, constant: -14),
            registerButton.leadingAnchor.constraint(equalTo: loginButton.leadingAnchor),
            registerButton.trailingAnchor.constraint(equalTo: loginButton.trailingAnchor),
            registerButton.heightAnchor.constraint(equalToConstant: 54),
            
            // passwordTextField arriba de registerButton
            passwordTextField.bottomAnchor.constraint(equalTo: registerButton.topAnchor, constant: -32),
            passwordTextField.leadingAnchor.constraint(equalTo: loginButton.leadingAnchor),
            passwordTextField.trailingAnchor.constraint(equalTo: loginButton.trailingAnchor),
            passwordTextField.heightAnchor.constraint(equalToConstant: 48),
            
            // emailTextField arriba de passwordTextField
            emailTextField.bottomAnchor.constraint(equalTo: passwordTextField.topAnchor, constant: -14),
            emailTextField.leadingAnchor.constraint(equalTo: loginButton.leadingAnchor),
            emailTextField.trailingAnchor.constraint(equalTo: loginButton.trailingAnchor),
            emailTextField.heightAnchor.constraint(equalToConstant: 48),
            
            // nameTextField arriba de emailTextField
            nameTextField.bottomAnchor.constraint(equalTo: emailTextField.topAnchor, constant: -14),
            nameTextField.leadingAnchor.constraint(equalTo: loginButton.leadingAnchor),
            nameTextField.trailingAnchor.constraint(equalTo: loginButton.trailingAnchor),
            nameTextField.heightAnchor.constraint(equalToConstant: 48),
            
            // titleLabel en la parte superior, arriba de los artículos electrónicos
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24)
        ])
        
        // 4. Estilizar Título de Cabecera
        titleLabel.textColor = .white
        titleLabel.font = UIFont.systemFont(ofSize: 34, weight: .bold)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.text = "Registrarse"
        
        // 5. Estilizar Campos de Entrada con Glassmorphism y Logos SVG
        styleTextField(nameTextField, placeholder: "Nombre Completo", iconName: "person")
        nameTextField.textContentType = .name
        nameTextField.autocapitalizationType = .words
        
        styleTextField(emailTextField, placeholder: "Correo Electrónico", iconName: "envelope")
        emailTextField.keyboardType = .emailAddress
        emailTextField.textContentType = .emailAddress
        emailTextField.autocapitalizationType = .none
        
        styleTextField(passwordTextField, placeholder: "Contraseña", iconName: "lock")
        passwordTextField.isSecureTextEntry = true
        passwordTextField.textContentType = .newPassword
        passwordTextField.autocapitalizationType = .none
        
        // 6. Deshabilitar UIButtonConfiguration para aplicar colores y sombras personalizadas
        registerButton.configuration = nil
        loginButton.configuration = nil
        
        // Botón Registrar (Estilo Coral con Brillo de Sombra)
        registerButton.layer.cornerRadius = 27 // Capsule
        registerButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        registerButton.backgroundColor = UIColor.premiumAccentRed
        registerButton.setTitleColor(.white, for: .normal)
        registerButton.setTitle("Registrar e ingresar", for: .normal)
        registerButton.layer.shadowColor = UIColor.premiumAccentRed.cgColor
        registerButton.layer.shadowOpacity = 0.3
        registerButton.layer.shadowRadius = 10
        registerButton.layer.shadowOffset = CGSize(width: 0, height: 4)
        registerButton.addTarget(self, action: #selector(handleRegister), for: .touchUpInside)
        
        // Botón Volver al Login (Glassmorphism Bordeado)
        loginButton.layer.cornerRadius = 27 // Capsule
        loginButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        loginButton.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        loginButton.layer.borderWidth = 1
        loginButton.layer.borderColor = UIColor.white.withAlphaComponent(0.25).cgColor
        loginButton.setTitleColor(.white, for: .normal)
        loginButton.setTitle("Volver al Login", for: .normal)
        loginButton.addTarget(self, action: #selector(handleBackToLogin), for: .touchUpInside)
    }
    
    private func styleTextField(_ textField: UITextField, placeholder: String, iconName: String) {
        textField.placeholder = placeholder
        textField.borderStyle = .none
        textField.backgroundColor = UIColor.white.withAlphaComponent(0.06)
        textField.layer.cornerRadius = 14
        textField.layer.borderWidth = 1
        textField.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        textField.textColor = .white
        textField.autocapitalizationType = .none
        textField.disableAutocorrectAndAssistant()
        
        textField.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [NSAttributedString.Key.foregroundColor: UIColor.white.withAlphaComponent(0.4)]
        )
        
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 44, height: 48))
        let iconImageView = UIImageView(frame: CGRect(x: 14, y: 14, width: 20, height: 20))
        iconImageView.image = UIImage(systemName: iconName)
        iconImageView.tintColor = UIColor.white.withAlphaComponent(0.6)
        iconImageView.contentMode = .scaleAspectFit
        paddingView.addSubview(iconImageView)
        
        textField.leftView = paddingView
        textField.leftViewMode = .always
    }
    
    @objc private func handleRegister() {
        let name = nameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let email = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let password = passwordTextField.text ?? ""
        
        // Validaciones obligatorias
        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else {
            showErrorAlert(message: "Nombre, usuario y contraseña son obligatorios.")
            return
        }
        
        guard isValidEmail(email) else {
            showErrorAlert(message: "Ingresa un correo válido.")
            return
        }
        
        // Guardar
        let context = PersistenceController.shared.container.viewContext
        let user = Usuario(context: context)
        user.idUsuario = UUID()
        user.nombreUsuario = email
        user.password = password
        user.nombreCompleto = name
        user.estado = "Activo"
        
        do {
            try context.save()
            SessionManager.shared.currentUsername = email
            AuditLogger.shared.log(action: "Registro de Usuario", details: "Nuevo usuario registrado: \(name) (\(email))", username: email, context: context)
            
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            if let menuVC = storyboard.instantiateViewController(withIdentifier: "MenuPrincipalViewController") as? MenuPrincipalViewController {
                menuVC.userName = name
                navigationController?.setViewControllers([menuVC], animated: true)
            }
        } catch {
            showErrorAlert(message: "Error al guardar el usuario en la base de datos.")
        }
    }
    
    @objc private func handleBackToLogin() {
        navigationController?.popViewController(animated: true)
    }
    
    private func showErrorAlert(message: String) {
        let alert = UIAlertController(title: "Validación", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Entendido", style: .default))
        present(alert, animated: true)
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            bgImageView.alpha = 1.0
            
            nameTextField.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
            emailTextField.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
            passwordTextField.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
            
            loginButton.backgroundColor = UIColor.white.withAlphaComponent(0.06)
            loginButton.layer.borderColor = UIColor.white.withAlphaComponent(0.25).cgColor
            loginButton.setTitleColor(.white, for: .normal)
            
            registerButton.layer.shadowColor = UIColor.premiumAccentRed.cgColor
        }
    }
}
