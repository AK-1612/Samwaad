//
//  CreateAccountViewController.swift
//  ANSD_APP
//
//  Created by Dhiraj Bodake on 19/02/26.
//  Copyright © 2025 MIT-WPU Group 4. All rights reserved.
//

import UIKit
import FirebaseAuth

class CreateAccountViewController: UIViewController, UITextFieldDelegate {

    // MARK: - Outlets
    @IBOutlet weak var scrollView: UIScrollView!

    @IBOutlet weak var firstNameTextField: UITextField!
    @IBOutlet weak var lastNameTextField: UITextField!
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var confirmPasswordTextField: UITextField!

    @IBOutlet weak var continueButton: UIButton!

    /// Ordered list of text fields for Return-key navigation
    private var orderedTextFields: [UITextField] = []

    /// Track the currently active text field for keyboard scroll
    private weak var activeTextField: UITextField?

    // MARK: - Inline Validation Labels
    private let firstNameErrorLabel = CreateAccountViewController.makeErrorLabel()
    private let lastNameErrorLabel = CreateAccountViewController.makeErrorLabel()
    private let emailErrorLabel = CreateAccountViewController.makeErrorLabel()
    private let passwordRequirementsLabel = CreateAccountViewController.makeErrorLabel()
    private let confirmPasswordErrorLabel = CreateAccountViewController.makeErrorLabel()

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Sign Up"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.largeTitleDisplayMode = .always

        orderedTextFields = [
            firstNameTextField,
            lastNameTextField,
            emailTextField,
            passwordTextField,
            confirmPasswordTextField
        ]

        setupUI()
        setupErrorLabels()
        setupTextFieldDelegates()
        setupTextFieldObservers()
        setupKeyboardDismiss()
        registerKeyboardNotifications()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - UI Setup

    private func setupUI() {
        // Continue button styling
        continueButton.layer.cornerRadius = 28
        continueButton.clipsToBounds = true
        continueButton.setTitle("Sign Up", for: .normal)

        // Text field styling
        for field in orderedTextFields {
            field.layer.cornerRadius = 12
            field.backgroundColor = .systemGray6
            field.borderStyle = .none

            // Add horizontal padding
            let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 50))
            field.leftView = paddingView
            field.leftViewMode = .always
        }

        // Name fields
        firstNameTextField.autocapitalizationType = .words
        firstNameTextField.autocorrectionType = .no
        firstNameTextField.textContentType = .givenName

        lastNameTextField.autocapitalizationType = .words
        lastNameTextField.autocorrectionType = .no
        lastNameTextField.textContentType = .familyName

        // Email field
        emailTextField.keyboardType = .emailAddress
        emailTextField.autocapitalizationType = .none
        emailTextField.autocorrectionType = .no
        emailTextField.spellCheckingType = .no
        emailTextField.textContentType = .emailAddress

        // Mask password & confirm password with dots immediately and provide visibility toggles
        configurePasswordField(passwordTextField)
        configurePasswordField(confirmPasswordTextField)

        // Set return key types: Next for all except last field which gets Done
        for (index, field) in orderedTextFields.enumerated() {
            field.returnKeyType = (index < orderedTextFields.count - 1) ? .next : .done
        }
    }

    private func configurePasswordField(_ textField: UITextField) {
        textField.isSecureTextEntry = true
        textField.autocapitalizationType = .none
        textField.autocorrectionType = .no
        textField.spellCheckingType = .no
        textField.textContentType = .newPassword

        let toggleButton = UIButton(type: .system)
        toggleButton.setImage(UIImage(systemName: "eye.slash"), for: .normal)
        toggleButton.tintColor = .secondaryLabel
        toggleButton.frame = CGRect(x: 0, y: 0, width: 44, height: 50)
        toggleButton.accessibilityLabel = "Toggle password visibility"
        toggleButton.addAction(UIAction { [weak self, weak textField, weak toggleButton] _ in
            guard let self = self, let textField = textField, let toggleButton = toggleButton else { return }
            self.togglePasswordVisibility(for: textField, button: toggleButton)
        }, for: .touchUpInside)

        let container = UIView(frame: CGRect(x: 0, y: 0, width: 48, height: 50))
        container.addSubview(toggleButton)
        textField.rightView = container
        textField.rightViewMode = .always
    }

    private func togglePasswordVisibility(for textField: UITextField, button: UIButton) {
        let wasFirstResponder = textField.isFirstResponder
        let existingText = textField.text ?? ""
        textField.isSecureTextEntry.toggle()

        // Preserve text when re-enabling secure entry so UIKit does not clear the field on next keystroke
        if wasFirstResponder {
            textField.resignFirstResponder()
            textField.becomeFirstResponder()
        }
        if textField.isSecureTextEntry {
            textField.text = nil
            textField.text = existingText
        }

        let iconName = textField.isSecureTextEntry ? "eye.slash" : "eye"
        button.setImage(UIImage(systemName: iconName), for: .normal)
    }

    private static func makeErrorLabel() -> UILabel {
        let label = UILabel()
        label.font = .systemFont(ofSize: 12, weight: .regular)
        label.textColor = .systemRed
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }

    private func setupErrorLabels() {
        let pairs: [(UITextField, UILabel)] = [
            (firstNameTextField, firstNameErrorLabel),
            (lastNameTextField, lastNameErrorLabel),
            (emailTextField, emailErrorLabel),
            (passwordTextField, passwordRequirementsLabel),
            (confirmPasswordTextField, confirmPasswordErrorLabel)
        ]
        for (field, label) in pairs {
            if let stack = field.superview as? UIStackView {
                stack.addArrangedSubview(label)
            }
        }
    }

    private func setupTextFieldDelegates() {
        for field in orderedTextFields {
            field.delegate = self
        }
    }

    private func setupTextFieldObservers() {
        firstNameTextField.addTarget(self, action: #selector(firstNameDidChange), for: .editingChanged)
        lastNameTextField.addTarget(self, action: #selector(lastNameDidChange), for: .editingChanged)
        emailTextField.addTarget(self, action: #selector(emailDidChange), for: .editingChanged)
        passwordTextField.addTarget(self, action: #selector(passwordDidChange), for: .editingChanged)
        confirmPasswordTextField.addTarget(self, action: #selector(confirmPasswordDidChange), for: .editingChanged)
    }

    // MARK: - UITextFieldDelegate

    func textFieldDidBeginEditing(_ textField: UITextField) {
        activeTextField = textField
        if textField == passwordTextField {
            updatePasswordRequirementsUI(highlightMissing: false)
        }
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        activeTextField = nil

        switch textField {
        case firstNameTextField:
            let trimmed = (firstNameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                setError("Please enter your first name.", for: firstNameTextField, label: firstNameErrorLabel)
            }
        case lastNameTextField:
            let trimmed = (lastNameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                setError("Please enter your last name.", for: lastNameTextField, label: lastNameErrorLabel)
            }
        case emailTextField:
            validateEmailField(allowEmpty: false)
        case passwordTextField:
            updatePasswordRequirementsUI(highlightMissing: true)
            if !(confirmPasswordTextField.text ?? "").isEmpty {
                validateConfirmPasswordField()
            }
        case confirmPasswordTextField:
            if !(confirmPasswordTextField.text ?? "").isEmpty {
                validateConfirmPasswordField()
            }
        default:
            break
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        // Find the current field's index and move to the next one
        if let currentIndex = orderedTextFields.firstIndex(of: textField) {
            let nextIndex = currentIndex + 1
            if nextIndex < orderedTextFields.count {
                // Move focus to next field
                orderedTextFields[nextIndex].becomeFirstResponder()
            } else {
                // Last field — dismiss keyboard
                textField.resignFirstResponder()
            }
        }
        return true
    }

    // MARK: - Live Editing Validation

    @objc private func firstNameDidChange() {
        let trimmed = (firstNameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            setError(nil, for: firstNameTextField, label: firstNameErrorLabel)
        }
    }

    @objc private func lastNameDidChange() {
        let trimmed = (lastNameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            setError(nil, for: lastNameTextField, label: lastNameErrorLabel)
        }
    }

    @objc private func emailDidChange() {
        let email = (emailTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if email.isEmpty || isValidEmail(email) {
            setError(nil, for: emailTextField, label: emailErrorLabel)
        }
    }

    @objc private func passwordDidChange() {
        updatePasswordRequirementsUI(highlightMissing: false)
        if !(confirmPasswordTextField.text ?? "").isEmpty {
            validateConfirmPasswordField()
        }
    }

    @objc private func confirmPasswordDidChange() {
        let confirm = confirmPasswordTextField.text ?? ""
        if confirm.isEmpty || confirm == (passwordTextField.text ?? "") {
            setError(nil, for: confirmPasswordTextField, label: confirmPasswordErrorLabel)
        } else {
            validateConfirmPasswordField()
        }
    }

    // MARK: - Validation Helpers

    private func isValidEmail(_ email: String) -> Bool {
        guard !email.isEmpty, !email.contains(".."), !email.contains(where: \.isWhitespace) else {
            return false
        }
        let regex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: email)
    }

    private struct PasswordCheck {
        let hasMinLength: Bool
        let hasUppercase: Bool
        let hasLowercase: Bool
        let hasNumber: Bool
        let hasSpecialChar: Bool
        let hasNoWhitespace: Bool

        var isValid: Bool {
            hasMinLength && hasUppercase && hasLowercase && hasNumber && hasSpecialChar && hasNoWhitespace
        }

        var firstFailureMessage: String? {
            if !hasNoWhitespace {
                return "Password cannot contain spaces."
            }
            if !hasMinLength {
                return "Password must be at least 8 characters long."
            }
            if !hasUppercase {
                return "Password must include at least one uppercase letter (A–Z)."
            }
            if !hasLowercase {
                return "Password must include at least one lowercase letter (a–z)."
            }
            if !hasNumber {
                return "Password must include at least one number (0–9)."
            }
            if !hasSpecialChar {
                return "Password must include at least one special character (e.g. !@#$%)."
            }
            return nil
        }
    }

    private func evaluatePassword(_ password: String) -> PasswordCheck {
        PasswordCheck(
            hasMinLength: password.count >= 8,
            hasUppercase: password.range(of: "[A-Z]", options: .regularExpression) != nil,
            hasLowercase: password.range(of: "[a-z]", options: .regularExpression) != nil,
            hasNumber: password.range(of: "[0-9]", options: .regularExpression) != nil,
            hasSpecialChar: password.range(of: "[^A-Za-z0-9\\s]", options: .regularExpression) != nil,
            hasNoWhitespace: !password.contains(where: \.isWhitespace)
        )
    }

    @discardableResult
    private func validateEmailField(allowEmpty: Bool) -> Bool {
        let email = (emailTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if email.isEmpty {
            if allowEmpty {
                setError(nil, for: emailTextField, label: emailErrorLabel)
                return false
            }
            setError("Please enter your email address.", for: emailTextField, label: emailErrorLabel)
            return false
        }
        guard isValidEmail(email) else {
            setError("Please enter a valid email address (e.g. name@example.com).", for: emailTextField, label: emailErrorLabel)
            return false
        }
        setError(nil, for: emailTextField, label: emailErrorLabel)
        return true
    }

    @discardableResult
    private func updatePasswordRequirementsUI(highlightMissing: Bool) -> Bool {
        let password = passwordTextField.text ?? ""
        let check = evaluatePassword(password)

        let rules: [(Bool, String)] = [
            (check.hasMinLength, "At least 8 characters"),
            (check.hasUppercase, "1 uppercase letter (A–Z)"),
            (check.hasLowercase, "1 lowercase letter (a–z)"),
            (check.hasNumber, "1 number (0–9)"),
            (check.hasSpecialChar, "1 special character (!@#$...)")
        ]

        let attributed = NSMutableAttributedString()
        if !check.hasNoWhitespace {
            attributed.append(NSAttributedString(
                string: "✕ Password cannot contain spaces.\n",
                attributes: [.foregroundColor: UIColor.systemRed, .font: UIFont.systemFont(ofSize: 12, weight: .medium)]
            ))
        }

        for (index, rule) in rules.enumerated() {
            let symbol = rule.0 ? "✓" : "•"
            let color: UIColor = rule.0 ? .systemGreen : (highlightMissing ? .systemRed : .secondaryLabel)
            let suffix = index < rules.count - 1 ? "\n" : ""
            attributed.append(NSAttributedString(
                string: "\(symbol) \(rule.1)\(suffix)",
                attributes: [.foregroundColor: color, .font: UIFont.systemFont(ofSize: 12, weight: .regular)]
            ))
        }

        passwordRequirementsLabel.attributedText = attributed
        passwordRequirementsLabel.isHidden = false

        if highlightMissing && !check.isValid {
            passwordTextField.layer.borderWidth = 1
            passwordTextField.layer.borderColor = UIColor.systemRed.cgColor
        } else {
            passwordTextField.layer.borderWidth = 0
            passwordTextField.layer.borderColor = nil
        }

        return check.isValid
    }

    @discardableResult
    private func validateConfirmPasswordField() -> Bool {
        let password = passwordTextField.text ?? ""
        let confirm = confirmPasswordTextField.text ?? ""
        if confirm.isEmpty {
            setError("Please confirm your password.", for: confirmPasswordTextField, label: confirmPasswordErrorLabel)
            return false
        }
        guard password == confirm else {
            setError("Passwords do not match.", for: confirmPasswordTextField, label: confirmPasswordErrorLabel)
            return false
        }
        setError(nil, for: confirmPasswordTextField, label: confirmPasswordErrorLabel)
        return true
    }

    private func setError(_ message: String?, for field: UITextField, label: UILabel) {
        if let message = message, !message.isEmpty {
            label.text = message
            label.isHidden = false
            field.layer.borderWidth = 1
            field.layer.borderColor = UIColor.systemRed.cgColor
        } else {
            label.text = nil
            label.isHidden = true
            field.layer.borderWidth = 0
            field.layer.borderColor = nil
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Keyboard Avoidance

    private func registerKeyboardNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let keyboardFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let duration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double
        else { return }

        let keyboardHeight = keyboardFrame.height
        let contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardHeight + 20, right: 0)

        UIView.animate(withDuration: duration) {
            self.scrollView.contentInset = contentInset
            self.scrollView.scrollIndicatorInsets = contentInset
        }

        // Scroll the active text field into view
        if let activeField = activeTextField {
            let fieldFrame = activeField.convert(activeField.bounds, to: scrollView)
            let visibleRect = fieldFrame.insetBy(dx: 0, dy: -20)
            scrollView.scrollRectToVisible(visibleRect, animated: true)
        }
    }

    @objc private func keyboardWillHide(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let duration = userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double
        else { return }

        UIView.animate(withDuration: duration) {
            self.scrollView.contentInset = .zero
            self.scrollView.scrollIndicatorInsets = .zero
        }
    }

    // MARK: - Actions

    @IBAction func continueTapped(_ sender: UIButton) {
        // Dismiss keyboard first
        view.endEditing(true)

        let firstName = (firstNameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let lastName = (lastNameTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let email = (emailTextField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let password = passwordTextField.text ?? ""

        // Run all field validations so inline indicators update together
        let isFirstNameValid = !firstName.isEmpty
        setError(isFirstNameValid ? nil : "Please enter your first name.", for: firstNameTextField, label: firstNameErrorLabel)

        let isLastNameValid = !lastName.isEmpty
        setError(isLastNameValid ? nil : "Please enter your last name.", for: lastNameTextField, label: lastNameErrorLabel)

        let isEmailValid = validateEmailField(allowEmpty: false)
        let isPasswordValid = updatePasswordRequirementsUI(highlightMissing: true)
        let isConfirmValid = validateConfirmPasswordField()

        if !isFirstNameValid {
            showAlert(title: "Missing First Name", message: "Please enter your first name.")
            return
        }

        if !isLastNameValid {
            showAlert(title: "Missing Last Name", message: "Please enter your last name.")
            return
        }

        if !isEmailValid {
            showAlert(title: "Invalid Email", message: "Please enter a valid email address (e.g. name@example.com).")
            return
        }

        if !isPasswordValid {
            let message = evaluatePassword(password).firstFailureMessage
                ?? "Password must be at least 8 characters and include an uppercase letter, lowercase letter, number, and special character."
            showAlert(title: "Weak Password", message: message)
            return
        }

        if !isConfirmValid {
            showAlert(title: "Password Mismatch", message: "Passwords do not match.")
            return
        }

        let userDetails = [
            "firstName": firstName,
            "lastName": lastName,
            "email": email,
            "password": password
        ]

        // Register with Firebase Auth
        continueButton.isEnabled = false
        continueButton.configuration?.showsActivityIndicator = true
        FirebaseManager.shared.createAccount(details: userDetails) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.continueButton.isEnabled = true
                self.continueButton.configuration?.showsActivityIndicator = false

                switch result {
                case .success:
                    // Store user names locally for profile display
                    UserDefaults.standard.set(firstName, forKey: "user_first_name")
                    UserDefaults.standard.set(lastName, forKey: "user_last_name")
                    UserDefaults.standard.set(true, forKey: "is_brand_new_signup")
                    UserDefaults.standard.set(false, forKey: "home_tips_shown_v1")
                    self.performSegue(withIdentifier: "showCalibration", sender: self)

                case .failure(let error):
                    self.showAlert(title: "Registration Failed", message: error.localizedDescription)
                }
            }
        }
    }
}

// MARK: - Keyboard Handling
extension CreateAccountViewController {
    private func setupKeyboardDismiss() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false  // Allow buttons/fields to still receive taps
        view.addGestureRecognizer(tap)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
}
