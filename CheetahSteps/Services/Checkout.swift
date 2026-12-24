import Foundation

/// Buying and restoring Premium, shared by the paywall and Pip's deal. It knows when Apple is busy and
/// holds the message to show when something didn't work.
@MainActor
@Observable
final class Checkout {
    struct Note: Identifiable {
        let id = UUID()
        let title: String
        let message: String
    }

    private(set) var busy = false
    var note: Note?

    /// Opens Apple's payment sheet. True once Premium is theirs.
    func buy(_ productID: String, in store: PremiumStore) async -> Bool {
        busy = true
        defer { busy = false }
        switch await store.buy(productID) {
        case .purchased:
            Haptics.success()
            return true
        case .cancelled:
            break
        case .pending:
            note = Note(title: String(localized: "Waiting for approval"),
                        message: String(localized: "Your purchase needs approval. Premium unlocks as soon as it's approved."))
        case .failed(let message):
            note = Note(title: String(localized: "Couldn't complete the purchase"), message: message)
        }
        return false
    }

    /// Looks for an earlier purchase. True if there was one.
    func restore(in store: PremiumStore) async -> Bool {
        busy = true
        defer { busy = false }
        if await store.restore() {
            Haptics.success()
            return true
        }
        note = Note(title: String(localized: "Nothing to restore"),
                    message: String(localized: "We couldn't find a Premium purchase for this Apple Account."))
        return false
    }
}
