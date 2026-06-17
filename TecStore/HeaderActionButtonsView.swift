//
//  HeaderActionButtonsView.swift
//  TecStore
//
//  Created on 2026-06-15.
//

import UIKit

public final class HeaderActionButtonsView: UIView {
    
    // MARK: - Closures for Actions
    public var onEditTapped: (() -> Void)?
    public var onDeleteTapped: (() -> Void)?
    public var onRegisterTapped: (() -> Void)?
    
    // MARK: - UI Elements
    public let editButton = UIButton(type: .custom)
    public let deleteButton = UIButton(type: .custom)
    public let registerButton = UIButton(type: .custom)
    
    private let stackView = UIStackView()
    
    // MARK: - Initialization
    public init(showEdit: Bool, showDelete: Bool, showRegister: Bool, registerIconName: String, registerTintColor: UIColor = .black) {
        super.init(frame: .zero)
        setupView()
        setupStack()
        configureButtons(showEdit: showEdit, showDelete: showDelete, showRegister: showRegister, registerIconName: registerIconName, registerTintColor: registerTintColor)
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
        setupStack()
        configureButtons(showEdit: true, showDelete: true, showRegister: true, registerIconName: "plus")
    }
    
    // MARK: - Layout Setup
    private func setupView() {
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        layer.borderWidth = 0
        layer.borderColor = nil
        layer.cornerRadius = 0
    }
    
    private func setupStack() {
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 10
        stackView.alignment = .center
        stackView.distribution = .fill
        
        addSubview(stackView)
        
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }
    
    // MARK: - Configuration
    private func configureButtons(showEdit: Bool, showDelete: Bool, showRegister: Bool, registerIconName: String, registerTintColor: UIColor = .black) {
        let btnConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        
        // 1. Edit Button Setup
        if showEdit {
            editButton.translatesAutoresizingMaskIntoConstraints = false
            editButton.backgroundColor = UIColor.systemBlue
            editButton.layer.cornerRadius = 18
            editButton.tintColor = .white
            editButton.setImage(UIImage(systemName: "pencil", withConfiguration: btnConfig), for: .normal)
            editButton.addTarget(self, action: #selector(editTapped), for: .touchUpInside)
            
            // Shadows
            editButton.layer.shadowColor = UIColor.systemBlue.cgColor
            editButton.layer.shadowOffset = CGSize(width: 0, height: 2)
            editButton.layer.shadowRadius = 4
            editButton.layer.shadowOpacity = 0.4
            editButton.alpha = 0.8
            
            stackView.addArrangedSubview(editButton)
            
            NSLayoutConstraint.activate([
                editButton.widthAnchor.constraint(equalToConstant: 36),
                editButton.heightAnchor.constraint(equalToConstant: 36)
            ])
        }
        
        // 2. Delete Button Setup
        if showDelete {
            deleteButton.translatesAutoresizingMaskIntoConstraints = false
            deleteButton.backgroundColor = UIColor.premiumAccentRed
            deleteButton.layer.cornerRadius = 18
            deleteButton.tintColor = .white
            deleteButton.setImage(UIImage(systemName: "trash", withConfiguration: btnConfig), for: .normal)
            deleteButton.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)
            
            // Shadows
            deleteButton.layer.shadowColor = UIColor.premiumAccentRed.cgColor
            deleteButton.layer.shadowOffset = CGSize(width: 0, height: 2)
            deleteButton.layer.shadowRadius = 4
            deleteButton.layer.shadowOpacity = 0.4
            deleteButton.alpha = 0.8
            
            stackView.addArrangedSubview(deleteButton)
            
            NSLayoutConstraint.activate([
                deleteButton.widthAnchor.constraint(equalToConstant: 36),
                deleteButton.heightAnchor.constraint(equalToConstant: 36)
            ])
        }
        
        // 3. Register Button Setup
        if showRegister {
            registerButton.translatesAutoresizingMaskIntoConstraints = false
            registerButton.backgroundColor = UIColor.premiumAccentGreen
            registerButton.layer.cornerRadius = 18
            registerButton.tintColor = registerTintColor
            registerButton.setImage(UIImage(systemName: registerIconName, withConfiguration: btnConfig), for: .normal)
            registerButton.addTarget(self, action: #selector(registerTappedAction), for: .touchUpInside)
            
            // Shadows
            registerButton.layer.shadowColor = UIColor.premiumAccentGreen.cgColor
            registerButton.layer.shadowOffset = CGSize(width: 0, height: 2)
            registerButton.layer.shadowRadius = 4
            registerButton.layer.shadowOpacity = 0.4
            registerButton.alpha = 0.8
            
            stackView.addArrangedSubview(registerButton)
            
            NSLayoutConstraint.activate([
                registerButton.widthAnchor.constraint(equalToConstant: 36),
                registerButton.heightAnchor.constraint(equalToConstant: 36)
            ])
        }
    }
    
    // MARK: - Actions
    @objc private func editTapped() {
        onEditTapped?()
    }
    
    @objc private func deleteTapped() {
        onDeleteTapped?()
    }
    
    @objc private func registerTappedAction() {
        onRegisterTapped?()
    }
    
    // MARK: - State Management
    public func setEditModeActive(_ active: Bool) {
        UIView.animate(withDuration: 0.25) {
            if active {
                self.editButton.layer.borderWidth = 2
                self.editButton.layer.borderColor = UIColor.premiumAccentCyan.cgColor
                self.editButton.layer.shadowOpacity = 0.8
                self.editButton.layer.shadowRadius = 6
                self.editButton.alpha = 1.0
            } else {
                self.editButton.layer.borderWidth = 0
                self.editButton.layer.borderColor = nil
                self.editButton.layer.shadowOpacity = 0.4
                self.editButton.layer.shadowRadius = 4
                self.editButton.alpha = 0.8
            }
        }
    }
    
    public func setDeleteModeActive(_ active: Bool) {
        UIView.animate(withDuration: 0.25) {
            if active {
                self.deleteButton.layer.borderWidth = 2
                self.deleteButton.layer.borderColor = UIColor.white.cgColor
                self.deleteButton.layer.shadowOpacity = 0.8
                self.deleteButton.layer.shadowRadius = 6
                self.deleteButton.alpha = 1.0
            } else {
                self.deleteButton.layer.borderWidth = 0
                self.deleteButton.layer.borderColor = nil
                self.deleteButton.layer.shadowOpacity = 0.4
                self.deleteButton.layer.shadowRadius = 4
                self.deleteButton.alpha = 0.8
            }
        }
    }
}
