//  PANTALLA UIKIT: LoginViewController
//  Pantalla de Login en UIKit conectada al Storyboard.
//

import UIKit
import CoreData

class LoginViewController: UIViewController {

    @IBOutlet weak var logoImageView: UIImageView!
    @IBOutlet weak var appTitleLabel: UILabel!
    @IBOutlet weak var appSubtitleLabel: UILabel!
    
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var loginButton: UIButton!
    @IBOutlet weak var registerButton: UIButton!

    private let bgImageView = UIImageView()
    private let textStack = UIStackView()
    
    enum ViewState {
        case landing
        case loginForm
    }
    
    private var currentState: ViewState = .landing
    private var landingConstraints = [NSLayoutConstraint]()
    private var loginFormConstraints = [NSLayoutConstraint]()

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        setupUI()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        bgImageView.frame = view.bounds
        view.sendSubviewToBack(bgImageView)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        transition(to: .landing, animated: false)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
    }
    
    private func setupUI() {
        title = "Ingreso"
        navigationController?.isNavigationBarHidden = true
        
        // 1. Imagen de Fondo Premium (reemplaza el degradado original)
        bgImageView.image = UIImage(named: "login_bg")
        bgImageView.contentMode = .scaleAspectFill
        bgImageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.insertSubview(bgImageView, at: 0)
        
        bgImageView.alpha = 1.0
        
        // Ocultar logo cpu.fill del mockup
        logoImageView.isHidden = true
        
        // 2. Configurar Autolayout por Código para evitar que el texto se salga de la pantalla
        appTitleLabel.clearConstraints()
        appSubtitleLabel.clearConstraints()
        loginButton.clearConstraints()
        registerButton.clearConstraints()
        emailTextField.clearConstraints()
        passwordTextField.clearConstraints()
        
        appTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        appSubtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        appTitleLabel.setContentHuggingPriority(.required, for: .vertical)
        appTitleLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        appSubtitleLabel.setContentHuggingPriority(.required, for: .vertical)
        appSubtitleLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        loginButton.translatesAutoresizingMaskIntoConstraints = false
        registerButton.translatesAutoresizingMaskIntoConstraints = false
        emailTextField.translatesAutoresizingMaskIntoConstraints = false
        passwordTextField.translatesAutoresizingMaskIntoConstraints = false
        
        let formStack = UIStackView()
        formStack.translatesAutoresizingMaskIntoConstraints = false
        formStack.axis = .vertical
        formStack.spacing = 14
        formStack.alignment = .fill
        formStack.distribution = .fill
        view.addSubview(formStack)
        
        formStack.addArrangedSubview(emailTextField)
        formStack.addArrangedSubview(passwordTextField)
        
        // Configurar stack view para los textos del landing / login
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.axis = .vertical
        textStack.spacing = 14
        textStack.alignment = .fill
        textStack.distribution = .fill
        view.addSubview(textStack)
        
        textStack.addArrangedSubview(appTitleLabel)
        textStack.addArrangedSubview(appSubtitleLabel)
        
        NSLayoutConstraint.activate([
            // 1. registerButton (abajo del todo, arriba del safe area bottom)
            registerButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -32),
            registerButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            registerButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            registerButton.heightAnchor.constraint(equalToConstant: 54),
            
            // 2. loginButton (arriba de registerButton)
            loginButton.bottomAnchor.constraint(equalTo: registerButton.topAnchor, constant: -14),
            loginButton.leadingAnchor.constraint(equalTo: registerButton.leadingAnchor),
            loginButton.trailingAnchor.constraint(equalTo: registerButton.trailingAnchor),
            loginButton.heightAnchor.constraint(equalToConstant: 54),
            
            // 3. formStack (arriba de loginButton)
            formStack.bottomAnchor.constraint(equalTo: loginButton.topAnchor, constant: -32),
            formStack.leadingAnchor.constraint(equalTo: registerButton.leadingAnchor),
            formStack.trailingAnchor.constraint(equalTo: registerButton.trailingAnchor),
            
            // Height constraints on fields
            emailTextField.heightAnchor.constraint(equalToConstant: 48),
            passwordTextField.heightAnchor.constraint(equalToConstant: 48),
            
            // textStack horizontal constraints
            textStack.leadingAnchor.constraint(equalTo: registerButton.leadingAnchor),
            textStack.trailingAnchor.constraint(equalTo: registerButton.trailingAnchor)
        ])
        
        // Configurar restricciones dependientes del estado
        landingConstraints = [
            textStack.bottomAnchor.constraint(equalTo: loginButton.topAnchor, constant: -32)
        ]
        
        loginFormConstraints = [
            textStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24)
        ]
        
        // 3. Estilizar textos del landing para que luzcan como el mockup (relacionados al proyecto en español)
        appTitleLabel.textColor = .white
        appTitleLabel.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        appTitleLabel.textAlignment = .center
        appTitleLabel.numberOfLines = 0
        appTitleLabel.text = "TecStore Manager.\nGestión inteligente de tecnología."
        
        appSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.6)
        appSubtitleLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
        appSubtitleLabel.textAlignment = .center
        appSubtitleLabel.numberOfLines = 0
        appSubtitleLabel.text = "Simplifica inventarios, haz seguimiento a clientes, registra ventas en tiempo real y analiza métricas clave."
        
        styleTextField(emailTextField, placeholder: "Correo (Usuario)", iconName: "envelope")
        emailTextField.keyboardType = .emailAddress
        emailTextField.textContentType = .username
        emailTextField.autocapitalizationType = .none
        
        styleTextField(passwordTextField, placeholder: "Contraseña", iconName: "lock")
        passwordTextField.isSecureTextEntry = true
        passwordTextField.textContentType = .password
        passwordTextField.autocapitalizationType = .none
        
        // Inhabilitar UIButtonConfiguration de iOS 15+ para poder cambiar colores de fondo programáticamente
        loginButton.configuration = nil
        registerButton.configuration = nil
        
        // Estilizar botones primarios y secundarios como cápsulas del mockup
        loginButton.layer.cornerRadius = 27 // mitad de 54
        loginButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        loginButton.addTarget(self, action: #selector(handlePrimaryButton), for: .touchUpInside)
        
        registerButton.layer.cornerRadius = 27
        registerButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
        registerButton.addTarget(self, action: #selector(handleSecondaryButton), for: .touchUpInside)
        
        // Inicializar estado de transición inmediatamente en setupUI para evitar traslapes visuales
        transition(to: .landing, animated: false)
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
        
        // Añadir ícono izquierdo y padding
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 44, height: 48))
        let iconImageView = UIImageView(frame: CGRect(x: 14, y: 14, width: 20, height: 20))
        iconImageView.image = UIImage(systemName: iconName)
        iconImageView.tintColor = UIColor.white.withAlphaComponent(0.6)
        iconImageView.contentMode = .scaleAspectFit
        paddingView.addSubview(iconImageView)
        
        textField.leftView = paddingView
        textField.leftViewMode = .always
    }
    
    @objc private func handlePrimaryButton() {
        if currentState == .landing {
            transition(to: .loginForm, animated: true)
        } else {
            performLogin()
        }
    }
    
    @objc private func handleSecondaryButton() {
        if currentState == .landing {
            handleGoToRegister()
        } else {
            transition(to: .landing, animated: true)
        }
    }
    
    private func transition(to state: ViewState, animated: Bool) {
        currentState = state
        
        let animations: () -> Void = {
            if state == .landing {
                // Deactivate login constraints and activate landing constraints
                NSLayoutConstraint.deactivate(self.loginFormConstraints)
                NSLayoutConstraint.activate(self.landingConstraints)
                
                // Estado Landing (igual al Mockup)
                self.emailTextField.alpha = 0
                self.passwordTextField.alpha = 0
                self.emailTextField.isHidden = true
                self.passwordTextField.isHidden = true
                self.emailTextField.isUserInteractionEnabled = false
                self.passwordTextField.isUserInteractionEnabled = false
                
                self.appTitleLabel.alpha = 1
                self.appSubtitleLabel.alpha = 1
                self.appTitleLabel.isHidden = false
                self.appSubtitleLabel.isHidden = false
                self.appTitleLabel.text = "TecStore Manager.\nGestión inteligente de tecnología."
                self.appTitleLabel.textColor = .white
                self.appTitleLabel.font = UIFont.systemFont(ofSize: 28, weight: .bold)
                
                self.appSubtitleLabel.text = "Simplifica inventarios, haz seguimiento a clientes, registra ventas en tiempo real y analiza métricas clave."
                self.appSubtitleLabel.textColor = UIColor.white.withAlphaComponent(0.6)
                self.appSubtitleLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
                
                self.loginButton.setTitle("Iniciar sesión", for: .normal)
                self.registerButton.setTitle("Crear cuenta", for: .normal)
                
                // Botón blanco premium en modo oscuro, oscuro premium en modo claro
                let isDark = self.traitCollection.userInterfaceStyle == .dark
                self.loginButton.backgroundColor = isDark ? .white : UIColor(red: 0.10, green: 0.05, blue: 0.14, alpha: 1.0)
                self.loginButton.setTitleColor(isDark ? .black : .white, for: .normal)
                self.loginButton.layer.shadowColor = UIColor.black.cgColor
                self.loginButton.layer.shadowOpacity = 0.1
                self.loginButton.layer.shadowRadius = 8
                self.loginButton.layer.shadowOffset = CGSize(width: 0, height: 4)
                
                // Botón oscuro/bordeado premium
                self.registerButton.backgroundColor = UIColor.white.withAlphaComponent(0.06)
                self.registerButton.layer.borderWidth = 1
                self.registerButton.layer.borderColor = UIColor.white.withAlphaComponent(0.25).cgColor
                self.registerButton.setTitleColor(.white, for: .normal)
                
            } else {
                // Deactivate landing constraints and activate login constraints
                NSLayoutConstraint.deactivate(self.landingConstraints)
                NSLayoutConstraint.activate(self.loginFormConstraints)
                
                // Estado Formulario de Ingreso
                self.emailTextField.alpha = 1
                self.passwordTextField.alpha = 1
                self.emailTextField.isHidden = false
                self.passwordTextField.isHidden = false
                self.emailTextField.isUserInteractionEnabled = true
                self.passwordTextField.isUserInteractionEnabled = true
                
                // Mostrar título "Inicia Sesión" y ocultar subtítulo
                self.appTitleLabel.alpha = 1
                self.appSubtitleLabel.alpha = 0
                self.appTitleLabel.isHidden = false
                self.appSubtitleLabel.isHidden = true
                self.appTitleLabel.text = "Inicia Sesión"
                self.appTitleLabel.textColor = .white
                self.appTitleLabel.font = UIFont.systemFont(ofSize: 34, weight: .bold)
                
                self.loginButton.setTitle("Ingresar", for: .normal)
                self.registerButton.setTitle("Volver", for: .normal)
                
                // Botón Ingresar (Acento Coral)
                self.loginButton.backgroundColor = UIColor.premiumAccentRed
                self.loginButton.setTitleColor(.white, for: .normal)
                self.loginButton.layer.shadowColor = UIColor.premiumAccentRed.cgColor
                self.loginButton.layer.shadowOpacity = 0.3
                self.loginButton.layer.shadowRadius = 10
                self.loginButton.layer.shadowOffset = CGSize(width: 0, height: 4)
                
                // Botón Volver (Con el mismo bordeado de Crear cuenta)
                self.registerButton.backgroundColor = UIColor.white.withAlphaComponent(0.06)
                self.registerButton.layer.borderWidth = 1
                self.registerButton.layer.borderColor = UIColor.white.withAlphaComponent(0.25).cgColor
                self.registerButton.setTitleColor(.white, for: .normal)
            }
            self.view.layoutIfNeeded()
        }
        
        if animated {
            UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: .curveEaseInOut, animations: animations, completion: nil)
        } else {
            animations()
        }
    }
    
    private func performLogin() {
        let email = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let password = passwordTextField.text ?? ""
        
        // Validaciones obligatorias
        guard !email.isEmpty, !password.isEmpty else {
            showErrorAlert(message: "Usuario y contraseña son obligatorios.")
            return
        }
        
        guard isValidEmail(email) else {
            showErrorAlert(message: "Ingresa un correo válido.")
            return
        }
        
        // Consulta Core Data
        let context = PersistenceController.shared.container.viewContext
        let request = NSFetchRequest<Usuario>(entityName: "Usuario")
        request.predicate = NSPredicate(format: "nombreUsuario == %@", email)
        
        do {
            let users = try context.fetch(request)
            if let user = users.first(where: { $0.password == password }) {
                let userName = user.nombreCompleto ?? user.nombreUsuario ?? "Usuario"
                SessionManager.shared.currentUsername = user.nombreUsuario ?? "Usuario"
                AuditLogger.shared.log(action: "Inicio de Sesión", details: "El usuario inició sesión con éxito", username: user.nombreUsuario, context: context)
                self.performSegue(withIdentifier: "LoginToMenu", sender: userName)
            } else {
                showErrorAlert(message: "Credenciales incorrectas o usuario inactivo.")
            }
        } catch {
            showErrorAlert(message: "Error de base de datos al autenticar.")
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "LoginToMenu",
           let menuVC = segue.destination as? MenuPrincipalViewController,
           let userName = sender as? String {
            menuVC.userName = userName
            menuVC.navigationItem.hidesBackButton = true
        }
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
    
    private func handleGoToRegister() {
        self.performSegue(withIdentifier: "LoginToRegistroUsuario", sender: nil)
    }
    
    private func showErrorAlert(message: String) {
        let alert = UIAlertController(title: "Validación", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Entendido", style: .default))
        present(alert, animated: true)
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            bgImageView.alpha = 1.0
            
            emailTextField.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
            passwordTextField.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
            
            // Re-aplicar estilo del estado actual para re-evaluar colores dinámicos de botones
            transition(to: currentState, animated: false)
        }
    }
}

extension UIView {
    func clearConstraints() {
        var list = [NSLayoutConstraint]()
        if let superview = self.superview {
            for constraint in superview.constraints {
                if constraint.firstItem === self || constraint.secondItem === self {
                    list.append(constraint)
                }
            }
            NSLayoutConstraint.deactivate(list)
            superview.removeConstraints(list)
        }
        let selfConstraints = self.constraints
        NSLayoutConstraint.deactivate(selfConstraints)
        self.removeConstraints(selfConstraints)
    }
}
