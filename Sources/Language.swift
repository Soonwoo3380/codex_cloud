import Foundation

enum Language {
    static var code: String {
        Bundle.main.preferredLocalizations.first == "ko" ? "ko" : "en"
    }

    static func text(_ key: String, _ values: CVarArg...) -> String {
        let format = Bundle.main.localizedString(forKey: key, value: nil, table: nil)
        return String(format: format, locale: Locale.current, arguments: values)
    }

    static func updated(_ date: Date) -> String {
        let style = Date.FormatStyle().hour().minute().second().locale(.autoupdatingCurrent)
        return text("updated", date.formatted(style))
    }
}
