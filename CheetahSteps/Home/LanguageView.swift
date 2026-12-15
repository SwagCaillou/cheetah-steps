import SwiftUI

/// The app's own language list (Settings › Language). Picking one saves it for this app only;
/// iPhone apps load their language when they start, so the app asks to be reopened.
struct LanguageView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var picked: String = AppLanguage.current
    @State private var askReopen = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Theme.card))
                }
                .buttonStyle(SquishStyle())
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            Text("Language")
                .font(.rounded(28, .heavy))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 14)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(AppLanguage.all) { lang in
                        Button {
                            Haptics.soft()
                            guard lang.code != picked else { return }
                            picked = lang.code
                            AppLanguage.set(lang.code)
                            askReopen = true
                        } label: {
                            HStack(spacing: 14) {
                                Text(lang.flag).font(.system(size: 26))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(verbatim: lang.nativeName)
                                        .font(.rounded(16, .heavy))
                                        .foregroundStyle(Theme.ink)
                                    if lang.code.isEmpty {
                                        Text("Follows your iPhone's language")
                                            .font(.rounded(12, .semibold))
                                            .foregroundStyle(Theme.ink.opacity(0.45))
                                    }
                                }
                                Spacer()
                                if lang.code == picked {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 22))
                                        .foregroundStyle(.white, Theme.sprint)
                                }
                            }
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(TapAreaStyle())
                        if lang.id != AppLanguage.all.last?.id {
                            Rectangle().fill(Theme.ink.opacity(0.06)).frame(height: 1).padding(.leading, 54)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.card))
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .alert("Reopen Cheetah Steps", isPresented: $askReopen) {
            Button("OK") {}
        } message: {
            Text("Close Cheetah Steps and open it again to see it in your new language.")
        }
    }
}

/// The languages Cheetah Steps is translated into.
struct AppLanguage: Identifiable {
    /// "" means "follow the iPhone".
    let code: String
    let nativeName: String
    let flag: String
    var id: String { code.isEmpty ? "system" : code }

    static let all: [AppLanguage] = [
        AppLanguage(code: "", nativeName: String(localized: "iPhone language"), flag: "📱"),
        AppLanguage(code: "en", nativeName: "English", flag: "🇺🇸"),
        AppLanguage(code: "es", nativeName: "Español", flag: "🇪🇸"),
        AppLanguage(code: "fr", nativeName: "Français", flag: "🇫🇷"),
        AppLanguage(code: "de", nativeName: "Deutsch", flag: "🇩🇪"),
        AppLanguage(code: "pt-BR", nativeName: "Português (Brasil)", flag: "🇧🇷"),
        AppLanguage(code: "ja", nativeName: "日本語", flag: "🇯🇵"),
        AppLanguage(code: "zh-Hans", nativeName: "简体中文", flag: "🇨🇳"),
    ]

    /// The choice saved in this app (not the iPhone's), or "" when following the iPhone.
    static var current: String {
        UserDefaults.standard.string(forKey: Keys.appLanguage) ?? ""
    }

    /// Name of the language the app is showing right now, for the Settings row.
    static var shownName: String {
        let code = current.isEmpty ? (Bundle.main.preferredLocalizations.first ?? "en") : current
        return all.first { $0.code == code }?.nativeName ?? "English"
    }

    /// Saves the choice. iOS reads "AppleLanguages" when the app starts.
    static func set(_ code: String) {
        let d = UserDefaults.standard
        if code.isEmpty {
            d.removeObject(forKey: "AppleLanguages")
            d.removeObject(forKey: Keys.appLanguage)
        } else {
            d.set([code], forKey: "AppleLanguages")
            d.set(code, forKey: Keys.appLanguage)
        }
    }
}
