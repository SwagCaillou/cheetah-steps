import SwiftUI
import UIKit

/// Sharing the app with friends. Sharing it once unlocks the Snowy Mountain habitat.
enum AppShare {
    /// The app's number on the App Store: App Store Connect › your app › App Information › "Apple ID".
    /// Until it is filled in, the shared link searches the App Store for the app instead.
    static let appStoreID = ""

    static var link: URL {
        if appStoreID.isEmpty {
            return URL(string: "https://apps.apple.com/search?term=Cheetah%20Steps")!
        }
        return URL(string: "https://apps.apple.com/app/id\(appStoreID)")!
    }

    static var message: String {
        String(localized: "Come walk with me and Pip the cheetah in Cheetah Steps!")
    }
}

/// Apple's share sheet (Messages, WhatsApp, Instagram, Copy and so on) with the app's link.
/// Finishing a share, not just opening the sheet, counts as sharing.
struct ShareAppSheet: UIViewControllerRepresentable {
    var onFinish: (Bool) -> Void = { _ in }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let sheet = UIActivityViewController(activityItems: [AppShare.message, AppShare.link],
                                             applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, completed, _, _ in
            if completed { UserDefaults.standard.set(true, forKey: Keys.sharedApp) }
            onFinish(completed)
        }
        return sheet
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

extension View {
    /// Shows the share sheet for the app's link.
    func shareAppSheet(isPresented: Binding<Bool>) -> some View {
        sheet(isPresented: isPresented) {
            ShareAppSheet { _ in isPresented.wrappedValue = false }
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
    }
}
