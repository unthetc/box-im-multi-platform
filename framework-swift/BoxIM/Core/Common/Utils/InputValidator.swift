import Foundation

enum InputValidator {
    private static var userNamePattern: String {
        "^[a-zA-Z0-9_]{\(InputConstraints.userNameMin),\(InputConstraints.userNameMax)}$"
    }

    static func trimmedLength(_ value: String) -> Int {
        value.trimmingCharacters(in: .whitespacesAndNewlines).count
    }

    static func clamp(_ value: String, maxLength: Int) -> String {
        String(value.prefix(maxLength))
    }

    static func isWithinTrimmedRange(
        _ value: String,
        minLength: Int,
        maxLength: Int
    ) -> Bool {
        let length = trimmedLength(value)
        return length >= minLength && length <= maxLength
    }

    static func isWithinTrimmedMax(_ value: String, maxLength: Int) -> Bool {
        trimmedLength(value) <= maxLength
    }

    static func isValidUserName(_ userName: String) -> Bool {
        let value = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.range(of: userNamePattern, options: .regularExpression) != nil
    }

    static func isValidPasswordLength(_ password: String) -> Bool {
        let n = password.count
        return n >= InputConstraints.passwordMin && n <= InputConstraints.passwordMax
    }
}
