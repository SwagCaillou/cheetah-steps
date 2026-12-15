import SwiftUI
import UIKit
import CloudKit
import StoreKit

/// App Store links, sharing, and invite codes.
///
/// How a friend invite works (it unlocks the Jungle):
/// 1. You share your invite link. It opens a small Pip web page (invite-page/index.html, hosted free
///    on GitHub Pages) that knows your code, like PIP-4K7Q.
/// 2. Your friend taps "Get Cheetah Steps": the page copies the code and opens the App Store.
/// 3. After installing, the welcome screen shows "Invited by a friend?" with a Paste button.
///    One tap and the code is in (or they can type it in Settings › Enter invite code).
/// 4. Their app saves a tiny note "someone joined with PIP-4K7Q" in Apple's free iCloud storage
///    for Cheetah Steps (the public CloudKit database). No names or personal details are saved.
/// 5. Your app looks for that note when it opens, and unlocks the Jungle once it is there.
enum Invites {
    /// The app's number on the App Store: App Store Connect › your app › App Information › "Apple ID".
    /// Until it is filled in, links search the App Store for the app instead.
    static let appStoreID = "6845755715"
    static let containerID = "iCloud.com.shahpour.cheetahsteps"
    /// Where the invite web page lives (the public "pip-invite" GitHub repo, with Pages turned on).
    static let invitePage = "https://swagcaillou.github.io/pip-invite/"
    private static let recordType = "Invite"

    static var appLink: URL {
        if appStoreID.isEmpty { return URL(string: "https://apps.apple.com/search?term=Cheetah%20Steps")! }
        return URL(string: "https://apps.apple.com/app/id\(appStoreID)")!
    }

    /// Opens the App Store's "Write a Review" page (used by Settings › Rate on the App Store).
    static var reviewLink: URL? {
        appStoreID.isEmpty ? nil : URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")
    }

    // MARK: Your own code

    /// Your invite code, made once and kept. Letters and numbers that are easy to read (no 0/O, 1/I).
    static var myCode: String {
        let d = UserDefaults.standard
        if let code = d.string(forKey: Keys.inviteCode), !code.isEmpty { return code }
        let letters = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        let code = "PIP-" + String((0..<4).map { _ in letters.randomElement()! })
        d.set(code, forKey: Keys.inviteCode)
        return code
    }

    /// Your personal invite link: the web page with your code on the end.
    static var inviteLink: URL {
        URL(string: invitePage + "?c=" + myCode) ?? appLink
    }

    static var shareMessage: String {
        String(localized: "Come walk with me and Pip the cheetah in Cheetah Steps! Here's my invite:")
    }

    /// Finds an invite code (PIP- and 4 letters or numbers) inside pasted text.
    static func code(in text: String) -> String? {
        guard let range = text.uppercased().range(of: "PIP-[A-Z0-9]{4}", options: .regularExpression) else { return nil }
        return String(text.uppercased()[range])
    }

    /// Cleans up what someone typed: capitals, no spaces, and the "PIP-" part added if left out.
    static func normalized(_ typed: String) -> String {
        var code = typed.uppercased().filter { $0.isLetter || $0.isNumber }
        if code.hasPrefix("PIP") { code.removeFirst(3) }
        return "PIP-" + code
    }

    // MARK: iCloud

    /// iCloud only works in builds signed for the real app (TestFlight and the App Store).
    /// The Simulator builds used for previews have no iCloud, and touching it there would crash.
    static var cloudAvailable: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return !Demo.isOn
        #endif
    }

    private static var database: CKDatabase { CKContainer(identifier: containerID).publicCloudDatabase }

    private static func recordID(for code: String) -> CKRecord.ID {
        CKRecord.ID(recordName: "invite-" + code)
    }

    /// Has a friend joined with my code? Checked when the app opens.
    static func friendHasJoined() async -> Bool {
        guard cloudAvailable, UserDefaults.standard.string(forKey: Keys.inviteCode) != nil else { return false }
        do {
            _ = try await database.record(for: recordID(for: myCode))
            return true
        } catch {
            return false
        }
    }

    enum RedeemResult { case done, ownCode, alreadyUsed, noICloud, failed }

    /// Your friend's side: records that you joined with their code.
    static func redeem(_ typed: String) async -> RedeemResult {
        let code = normalized(typed)
        let d = UserDefaults.standard
        if code == d.string(forKey: Keys.inviteCode) { return .ownCode }
        if d.string(forKey: Keys.redeemedCode) != nil { return .alreadyUsed }
        guard cloudAvailable else { return .failed }
        // If this try fails (offline, no iCloud), the app quietly tries again on later opens.
        d.set(code, forKey: Keys.pendingInvite)
        do {
            let status = try await CKContainer(identifier: containerID).accountStatus()
            guard status == .available else { return .noICloud }
            let record = CKRecord(recordType: recordType, recordID: recordID(for: code))
            record["code"] = code
            _ = try await database.save(record)
        } catch let error as CKError where error.code == .serverRecordChanged {
            // Someone already joined with this code: that still counts.
        } catch {
            return .failed
        }
        d.set(code, forKey: Keys.redeemedCode)
        d.removeObject(forKey: Keys.pendingInvite)
        return .done
    }

    /// Tries again with a pasted code that couldn't be saved earlier.
    static func retryPending() async {
        guard let code = UserDefaults.standard.string(forKey: Keys.pendingInvite) else { return }
        _ = await redeem(code)
    }
}

/// Apple's share sheet (Messages, WhatsApp, Instagram, Copy and so on) with the invite message and link.
struct ShareAppSheet: UIViewControllerRepresentable {
    var onFinish: (Bool) -> Void = { _ in }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let sheet = UIActivityViewController(activityItems: [Invites.shareMessage, Invites.inviteLink],
                                             applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, completed, _, _ in onFinish(completed) }
        return sheet
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

extension View {
    /// Shows the share sheet with your invite.
    func shareAppSheet(isPresented: Binding<Bool>) -> some View {
        sheet(isPresented: isPresented) {
            ShareAppSheet { _ in isPresented.wrappedValue = false }
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
    }
}

/// Settings › Enter invite code: a friend types the code they were sent.
struct InviteCodeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var typed = ""
    @State private var working = false
    @State private var note: String?
    @State private var done = UserDefaults.standard.string(forKey: Keys.redeemedCode) != nil

    var body: some View {
        VStack(spacing: 16) {
            Image("PipFace")
                .resizable().scaledToFit()
                .frame(height: 90)
                .padding(.top, 26)
            Text(done ? String(localized: "Thanks for joining!") : String(localized: "Got an invite code?"))
                .font(.rounded(26, .black))
                .foregroundStyle(Theme.ink)
            Text(done ? String(localized: "Your friend's Jungle habitat is on its way.")
                      : String(localized: "Paste or type the code from your friend's invite. It unlocks the Jungle habitat for them."))
                .font(.rounded(15, .bold))
                .foregroundStyle(Theme.ink.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            if !done {
                PasteButton(payloadType: String.self) { strings in
                    if let found = strings.lazy.compactMap(Invites.code(in:)).first {
                        Task { @MainActor in typed = found }
                    }
                }
                .buttonBorderShape(.capsule)
                .tint(Theme.sprint)
                TextField(String("PIP-4K7Q"), text: $typed)
                    .font(.rounded(24, .black))
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.card))
                    .padding(.horizontal, 28)
            }
            if let note {
                Text(note)
                    .font(.rounded(14, .bold))
                    .foregroundStyle(Theme.sprint)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            Spacer()
            Button {
                if done { dismiss(); return }
                Task { await submit() }
            } label: {
                Text(done ? String(localized: "Done") : working ? String(localized: "Checking...") : String(localized: "Use code"))
            }
            .buttonStyle(PillButtonStyle(color: Theme.sprint))
            .disabled(working || (!done && typed.filter { $0.isLetter || $0.isNumber }.count < 4))
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }

    private func submit() async {
        working = true
        defer { working = false }
        switch await Invites.redeem(typed) {
        case .done:
            Haptics.success()
            withAnimation { done = true; note = nil }
        case .ownCode: note = String(localized: "That's your own code. Send it to a friend instead!")
        case .alreadyUsed: note = String(localized: "You've already used an invite code.")
        case .noICloud: note = String(localized: "Please sign in to iCloud in your iPhone's Settings, then try again.")
        case .failed: note = String(localized: "Couldn't check the code. Make sure you're online and try again.")
        }
    }
}

/// "Enjoying Cheetah Steps?" Our own friendly popup, shown once, 2 seconds after the Pond celebration.
/// "Rate" opens Apple's rating box. Nothing is given or taken away for rating (App Store rule 3.2.2).
struct RatingPromptView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        VStack(spacing: 12) {
            Image("PipFace")
                .resizable().scaledToFit()
                .frame(height: 100)
                .stickerOutline(.white, width: 3)
                .padding(.top, 28)
            Text("Enjoying Cheetah Steps?")
                .font(.rounded(26, .black))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Text("Hi! Cheetah Steps is made by one indie developer. If Pip is helping you move more, a quick rating on the App Store helps other people find the app and keeps new friends, habitats and features coming.")
                .font(.rounded(15, .bold))
                .foregroundStyle(Theme.ink.opacity(0.62))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 22)
            HStack(spacing: 8) {
                ForEach(0..<5, id: \.self) { _ in
                    Image(systemName: "star.fill")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(Theme.gold)
                        .shadow(color: Theme.goldDeep, radius: 0, y: 2)
                }
            }
            .padding(.vertical, 6)
            Spacer(minLength: 0)
            Button {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { requestReview() }
            } label: {
                Text("Rate Cheetah Steps")
            }
            .buttonStyle(PillButtonStyle(color: Theme.sprint))
            .padding(.horizontal, 24)
            Button { dismiss() } label: {
                Text("Maybe later")
                    .font(.rounded(16, .bold))
                    .foregroundStyle(Theme.ink.opacity(0.55))
                    .padding(8)
            }
            .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }
}

/// "Unlock the Jungle": explains the friend invite before the share sheet opens. Shown from the
/// locked Jungle card, and once on its own after a couple of goal days.
struct InviteJunglePromptView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showShare = false

    var body: some View {
        VStack(spacing: 12) {
            HabitatScene(habitat: .jungle, animated: true, focusY: 0.55)
                .frame(height: 170)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(alignment: .bottomTrailing) {
                    Image("PipFace")
                        .resizable().scaledToFit()
                        .frame(height: 64)
                        .stickerOutline(.white, width: 3)
                        .padding(12)
                }
                .padding(.horizontal, 24)
                .padding(.top, 28)
                .allowsHitTesting(false)
            Text("Unlock the Jungle")
                .font(.rounded(26, .black))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Text("Invite a friend to Cheetah Steps. When they join with your invite, the Jungle habitat is yours to keep, for free.")
                .font(.rounded(15, .bold))
                .foregroundStyle(Theme.ink.opacity(0.62))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 22)
            Spacer(minLength: 0)
            Button {
                Haptics.tap()
                showShare = true
            } label: {
                Label("Invite a friend", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(PillButtonStyle(color: Theme.sprint))
            .padding(.horizontal, 24)
            Button { dismiss() } label: {
                Text("Maybe later")
                    .font(.rounded(16, .bold))
                    .foregroundStyle(Theme.ink.opacity(0.55))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
            }
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .sheet(isPresented: $showShare) {
            ShareAppSheet { _ in
                showShare = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { dismiss() }
            }
            .presentationDetents([.medium, .large])
            .ignoresSafeArea()
        }
    }
}

extension View {
    /// The "Unlock the Jungle" invite popup.
    func inviteJunglePrompt(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil) -> some View {
        sheet(isPresented: isPresented, onDismiss: onDismiss) {
            InviteJunglePromptView()
                .presentationDetents([.height(540)])
                .presentationCornerRadius(34)
        }
    }
}

/// On the welcome screen: "Invited by a friend?" with Apple's Paste button. The invite web page copied
/// the code, so one tap brings it in. The Paste button never shows the "Allow Paste?" question.
struct InvitePasteBanner: View {
    // Only when something is copied (checking doesn't show any question) and no code was used yet.
    @State private var state: Status =
        UserDefaults.standard.string(forKey: Keys.redeemedCode) == nil && UIPasteboard.general.hasStrings ? .ask : .hidden

    enum Status { case ask, working, thanks, hidden }

    var body: some View {
        Group {
            switch state {
            case .ask, .working:
                HStack(spacing: 12) {
                    Image(systemName: "gift.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Theme.sprint)
                    Text("Invited by a friend?")
                        .font(.rounded(15, .heavy))
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 4)
                    if state == .working {
                        ProgressView()
                    } else {
                        PasteButton(payloadType: String.self) { strings in
                            guard let code = strings.lazy.compactMap(Invites.code(in:)).first else { return }
                            Task { @MainActor in await use(code) }
                        }
                        .buttonBorderShape(.capsule)
                        .labelStyle(.titleOnly)
                        .tint(Theme.sprint)
                    }
                }
            case .thanks:
                Label("Thanks! Your friend gets the Jungle habitat.", systemImage: "checkmark.seal.fill")
                    .font(.rounded(14, .heavy))
                    .foregroundStyle(Theme.ink)
            case .hidden:
                EmptyView()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, state == .hidden ? 0 : 10)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(state == .hidden ? .clear : Theme.card))
        .padding(.horizontal, 28)
    }

    @MainActor private func use(_ code: String) async {
        state = .working
        _ = await Invites.redeem(code)
        // Even if iCloud wasn't reachable, the code is kept and sent on a later open.
        Haptics.success()
        withAnimation { state = .thanks }
    }
}
