import SwiftUI
import UIKit
import MessageUI
import LinkPresentation
import UniformTypeIdentifiers

/// The tiles under the share card: the places it can go with one tap.
enum ShareTarget: String, CaseIterable, Identifiable {
    case messages, instagram, facebook, more

    var id: String { rawValue }

    /// Instagram and Facebook are names, so they are the same in every language.
    var title: String {
        switch self {
        case .messages: String(localized: "Messages")
        case .instagram: "Instagram"
        case .facebook: "Facebook"
        // Its own key: "More" is also the plus button, which some languages word differently.
        case .more: String(localized: "share.more", defaultValue: "More")
        }
    }
}

/// Opens Instagram or Facebook with the card ready in a new story.
///
/// Both apps only accept a story from an app they know. They recognize it by a free number from
/// Meta: `FacebookAppID` in CheetahSteps-Info.plist (see IPHONE_SETUP.md, section 8). One number
/// works for both, and it isn't a secret. The picture is handed over on the clipboard, the way
/// Meta's guides describe:
/// - developers.facebook.com/docs/instagram-platform/sharing-to-stories
/// - developers.facebook.com/documentation/sharing/sharing-to-stories/ios-developers
///
/// Meta's own code library isn't used on purpose: it would add tracking to the app.
@MainActor
enum StorySharing {
    enum Outcome { case opened, notInstalled, notSetUp }

    static let appID = (Bundle.main.object(forInfoDictionaryKey: "FacebookAppID") as? String ?? "")
        .trimmingCharacters(in: .whitespaces)

    static func share(_ picture: Data, to target: ShareTarget) async -> Outcome {
        guard !appID.isEmpty else { return .notSetUp }
        let link: String
        let items: [String: Any]
        switch target {
        case .instagram:
            link = "instagram-stories://share?source_application=\(appID)"
            items = ["com.instagram.sharedSticker.backgroundImage": picture]
        case .facebook:
            link = "facebook-stories://share"
            items = ["com.facebook.sharedSticker.backgroundImage": picture,
                     "com.facebook.sharedSticker.appID": appID]
        case .messages, .more:
            return .notSetUp
        }
        // Asking works because both links are listed under LSApplicationQueriesSchemes in the Info.plist.
        guard let url = URL(string: link), UIApplication.shared.canOpenURL(url) else { return .notInstalled }
        // The picture removes itself from the clipboard after five minutes.
        UIPasteboard.general.setItems([items], options: [.expirationDate: Date.now.addingTimeInterval(5 * 60)])
        return await UIApplication.shared.open(url) ? .opened : .notInstalled
    }
}

/// A new text message with the card attached.
struct MessageComposer: UIViewControllerRepresentable {
    var picture: Data
    var onFinish: () -> Void

    /// False on devices that can't send picture messages (and in the Simulator).
    static var isAvailable: Bool {
        MFMessageComposeViewController.canSendText() && MFMessageComposeViewController.canSendAttachments()
    }

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let composer = MFMessageComposeViewController()
        composer.messageComposeDelegate = context.coordinator
        composer.addAttachmentData(picture, typeIdentifier: UTType.png.identifier, filename: "cheetah-steps.png")
        return composer
    }

    func updateUIViewController(_ controller: MFMessageComposeViewController, context: Context) {}

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {
        let onFinish: () -> Void
        init(onFinish: @escaping () -> Void) { self.onFinish = onFinish }

        func messageComposeViewController(_ controller: MFMessageComposeViewController,
                                          didFinishWith result: MessageComposeResult) {
            onFinish()
        }
    }
}

/// Apple's own share list (AirDrop, WhatsApp, Mail, Save Image and so on) with the card in it.
struct CardShareSheet: UIViewControllerRepresentable {
    var picture: UIImage

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [CardShareItem(picture: picture)], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// The card, plus the small title and thumbnail at the top of Apple's share list.
private final class CardShareItem: NSObject, UIActivityItemSource {
    let picture: UIImage

    init(picture: UIImage) {
        self.picture = picture
    }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { picture }

    func activityViewController(_ controller: UIActivityViewController,
                                itemForActivityType activityType: UIActivity.ActivityType?) -> Any? { picture }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
        let about = LPLinkMetadata()
        about.title = String(localized: "My Cheetah Steps day")
        about.imageProvider = NSItemProvider(object: picture)
        return about
    }
}
