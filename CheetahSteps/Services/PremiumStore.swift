import Foundation
import StoreKit

/// Premium purchases through Apple (StoreKit 2). No server: Apple keeps the receipts on the phone.
///
/// Three products, set up in App Store Connect:
/// - Lifetime: a one-time purchase (non-consumable).
/// - Lifetime deal: the same thing for less, only sold in the popup for free members (see SaleOffer).
///   Apple gives every product one price, so the lower price needs its own product.
/// - Monthly: an auto-renewing subscription with a free trial (introductory offer).
///
/// The answer ("is this person Premium?") is saved under `Keys.isPremium`, so every screen that
/// reads that key (tips, calendar, friends, habitats, the watch) updates on its own.
@MainActor
@Observable
final class PremiumStore {
    static let lifetimeID = "com.shahpour.cheetahsteps.lifetime"
    static let lifetimeDealID = "com.shahpour.cheetahsteps.lifetime.sale"
    static let monthlyID = "com.shahpour.cheetahsteps.monthly"
    static let allIDs = [lifetimeID, lifetimeDealID, monthlyID]

    /// Shown when Apple's prices haven't loaded yet (offline, or products not set up in App Store Connect).
    static let fallbackLifetimePrice = "$17.99"
    static let fallbackDealPrice = "$14.99"
    static let fallbackMonthlyPrice = "$1.99"
    /// The "was" price on the Lifetime card: 2 years of Monthly (24 x $1.99).
    static let fallbackLifetimeAnchor = "$47.76"

    enum Outcome: Equatable { case purchased, cancelled, pending, failed(String) }

    private(set) var products: [String: Product] = [:]
    /// True when Apple says the person owns Lifetime or has an active Monthly (trial included).
    private(set) var ownsPremium = false
    /// The free trial is only for people who never had one.
    private(set) var trialEligible = true
    private(set) var hasActiveSubscription = false

    private var updatesTask: Task<Void, Never>?
    private static let ownedCacheKey = "premiumOwnedCache"

    init() {
        // Start from the last answer Apple gave, so Premium members never see locks flash at launch.
        ownsPremium = UserDefaults.standard.bool(forKey: Self.ownedCacheKey)
        apply()
        guard !Demo.isOn else { return }
        updatesTask = Task { [weak self] in
            // Renewals, refunds, Ask to Buy approvals and purchases made on another device.
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
        Task { [weak self] in
            await self?.loadProducts()
            await self?.refresh()
        }
    }

    // MARK: Prices

    var lifetimePrice: String { products[Self.lifetimeID]?.displayPrice ?? Self.fallbackLifetimePrice }
    var monthlyPrice: String { products[Self.monthlyID]?.displayPrice ?? Self.fallbackMonthlyPrice }

    /// 24 months of Monthly in the local currency, for the struck-through "was" price.
    var lifetimeAnchor: String {
        guard let monthly = products[Self.monthlyID] else { return Self.fallbackLifetimeAnchor }
        return (monthly.price * 24).formatted(monthly.priceFormatStyle)
    }

    /// The deal's price, without cents when it's a round number ("$15", not "$15.00").
    var dealPrice: String {
        guard let deal = products[Self.lifetimeDealID] else { return Self.fallbackDealPrice }
        var wholePart = Decimal()
        var price = deal.price
        NSDecimalRound(&wholePart, &price, 0, .down)
        return wholePart == price
            ? price.formatted(deal.priceFormatStyle.precision(.fractionLength(0)))
            : deal.displayPrice
    }

    /// How much less the deal costs than 2 years of Monthly, the same comparison as on the paywall.
    /// Rounded down, so it never promises too much.
    var dealPercentOff: Int {
        guard let deal = products[Self.lifetimeDealID], let monthly = products[Self.monthlyID], monthly.price > 0 else {
            return 68   // $14.99 instead of 24 x $1.99
        }
        let share = NSDecimalNumber(decimal: deal.price / (monthly.price * 24)).doubleValue
        return max(0, Int((1 - share) * 100))
    }

    /// True once Apple has sent the deal, and it really is cheaper than the normal Lifetime price.
    /// Test builds may show the popup before the product exists in App Store Connect.
    var dealIsReady: Bool {
        guard let deal = products[Self.lifetimeDealID], let lifetime = products[Self.lifetimeID] else {
            return BuildFlags.testingTools
        }
        return deal.price < lifetime.price
    }

    /// "7 days", "3 days"... in the person's language, read from Apple so it matches App Store Connect.
    var trialLength: String {
        let f = DateComponentsFormatter()
        f.allowedUnits = trialDays % 30 == 0 && trialDays >= 30 ? [.month] : [.day]
        f.unitsStyle = .full
        let parts = trialDays % 30 == 0 && trialDays >= 30 ? DateComponents(month: trialDays / 30) : DateComponents(day: trialDays)
        return f.string(from: parts) ?? String(localized: "\(trialDays) days")
    }

    /// Trial length in days, for the "trial ends tomorrow" reminder.
    var trialDays: Int {
        guard let offer = products[Self.monthlyID]?.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return 7 }
        let p = offer.period
        switch p.unit {
        case .day: return p.value
        case .week: return p.value * 7
        case .month: return p.value * 30
        case .year: return p.value * 365
        @unknown default: return 7
        }
    }

    // MARK: Loading

    func loadProducts() async {
        guard let loaded = try? await Product.products(for: Self.allIDs) else { return }
        for product in loaded { products[product.id] = product }
        if let sub = products[Self.monthlyID]?.subscription {
            trialEligible = await sub.isEligibleForIntroOffer
        }
    }

    /// Asks Apple what the person owns right now.
    func refresh() async {
        var owns = false
        var subscribed = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result, t.revocationDate == nil, Self.allIDs.contains(t.productID) else { continue }
            owns = true
            if t.productID == Self.monthlyID { subscribed = true }
        }
        ownsPremium = owns
        hasActiveSubscription = subscribed
        UserDefaults.standard.set(owns, forKey: Self.ownedCacheKey)
        apply()
    }

    /// Saves the answer for the rest of the app. The beta-only test switch in Settings wins when set,
    /// but only in builds that have the testing switches (never in an App Store build).
    func apply() {
        let value: Bool
        let override = BuildFlags.testingTools || Demo.isOn
            ? UserDefaults.standard.string(forKey: Keys.premiumOverride) ?? "" : ""
        switch override {
        case "premium": value = true
        case "free": value = false
        default: value = ownsPremium
        }
        if UserDefaults.standard.object(forKey: Keys.isPremium) as? Bool != value {
            UserDefaults.standard.set(value, forKey: Keys.isPremium)
        }
    }

    // MARK: Buying

    func buy(_ productID: String) async -> Outcome {
        if products[productID] == nil { await loadProducts() }
        guard let product = products[productID] else {
            return .failed(String(localized: "Purchases aren't available right now. Please check your connection and try again."))
        }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    return .failed(String(localized: "Apple couldn't confirm this purchase. Please try again."))
                }
                await transaction.finish()
                await refresh()
                return .purchased
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .cancelled
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// "Restore purchases": syncs with Apple (may ask the person to sign in), then checks again.
    func restore() async -> Bool {
        try? await AppStore.sync()
        await refresh()
        return ownsPremium
    }
}
