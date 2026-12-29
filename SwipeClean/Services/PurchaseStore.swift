import Foundation
import RevenueCat

struct PaywallPackage: Identifiable, Equatable {
    var id: String
    var titleKey: String
    var periodKey: String
    var price: String
    var trialText: String?
    var isLifetime: Bool
}

@MainActor
final class PurchaseStore: ObservableObject {
    @Published private(set) var isPro = false
    @Published private(set) var packages: [PaywallPackage] = []
    @Published private(set) var isConfigured = false
    @Published var busy = false
    @Published var lastError: String?

    private var rcPackages: [String: Package] = [:]
    private var observeTask: Task<Void, Never>?

    func configureIfNeeded() {
        guard isConfigured == false else { return }
        guard AppConfig.hasUsableRevenueCatKey else {
            packages = Self.placeholderPackages()
            return
        }
        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: AppConfig.revenueCatAPIKey)
        isConfigured = true
        observeTask = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream {
                self?.apply(info)
            }
        }
        Task { await refresh() }
    }

    func refresh() async {
        guard isConfigured else {
            packages = Self.placeholderPackages()
            return
        }
        do {
            let info = try await Purchases.shared.customerInfo()
            apply(info)
            let offerings = try await Purchases.shared.offerings()
            let available = offerings.current?.availablePackages ?? []
            rcPackages = Dictionary(uniqueKeysWithValues: available.map { ($0.storeProduct.productIdentifier, $0) })
            packages = Self.mapPackages(available)
            if packages.isEmpty {
                packages = Self.placeholderPackages()
            }
        } catch {
            lastError = error.localizedDescription
            if packages.isEmpty { packages = Self.placeholderPackages() }
        }
    }

    func purchase(productID: String) async -> Bool {
        lastError = nil
        guard isConfigured, let package = rcPackages[productID] else {
            lastError = L10n.t("paywall.unavailable")
            return false
        }
        busy = true
        defer { busy = false }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if result.userCancelled { return false }
            apply(result.customerInfo)
            return isPro
        } catch {
            let nsError = error as NSError
            if nsError.code == ErrorCode.purchaseCancelledError.rawValue { return false }
            lastError = error.localizedDescription
            return false
        }
    }

    func restore() async {
        lastError = nil
        guard isConfigured else {
            lastError = L10n.t("paywall.unavailable")
            return
        }
        busy = true
        defer { busy = false }
        do {
            let info = try await Purchases.shared.restorePurchases()
            apply(info)
            if isPro == false {
                lastError = L10n.t("paywall.nothingToRestore")
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func apply(_ info: CustomerInfo) {
        isPro = info.entitlements[AppConfig.entitlementID]?.isActive == true
    }

    private static func mapPackages(_ packages: [Package]) -> [PaywallPackage] {
        let order = AppConfig.productIDs
        return packages
            .filter { order.contains($0.storeProduct.productIdentifier) }
            .sorted { lhs, rhs in
                (order.firstIndex(of: lhs.storeProduct.productIdentifier) ?? 99)
                    < (order.firstIndex(of: rhs.storeProduct.productIdentifier) ?? 99)
            }
            .map { package in
                let id = package.storeProduct.productIdentifier
                return PaywallPackage(
                    id: id,
                    titleKey: titleKey(for: id),
                    periodKey: periodKey(for: id),
                    price: package.storeProduct.localizedPriceString,
                    trialText: trialText(for: package.storeProduct),
                    isLifetime: id == AppConfig.lifetimeProductID
                )
            }
    }

    private static func titleKey(for id: String) -> String {
        switch id {
        case AppConfig.weeklyProductID: return "paywall.weekly"
        case AppConfig.yearlyProductID: return "paywall.yearly"
        default: return "paywall.lifetime"
        }
    }

    private static func periodKey(for id: String) -> String {
        switch id {
        case AppConfig.weeklyProductID: return "paywall.perWeek"
        case AppConfig.yearlyProductID: return "paywall.perYear"
        default: return "paywall.once"
        }
    }

    private static func trialText(for product: StoreProduct) -> String? {
        guard let intro = product.introductoryDiscount, intro.paymentMode == .freeTrial else { return nil }
        let period = intro.subscriptionPeriod
        let unit: String
        switch period.unit {
        case .day: unit = period.value == 1 ? "1 day" : "\(period.value) days"
        case .week: unit = period.value == 1 ? "1 week" : "\(period.value) weeks"
        case .month: unit = period.value == 1 ? "1 month" : "\(period.value) months"
        case .year: unit = period.value == 1 ? "1 year" : "\(period.value) years"
        @unknown default: unit = "\(period.value)"
        }
        let billed = product.localizedPriceString
        let suffix = product.productIdentifier == AppConfig.weeklyProductID ? L10n.t("paywall.perWeek") : L10n.t("paywall.perYear")
        return L10n.t("paywall.trialThen", unit, billed, suffix)
    }

    static func placeholderPackages() -> [PaywallPackage] {
        let unavailable = L10n.t("paywall.priceUnavailable")
        return [
            PaywallPackage(id: AppConfig.weeklyProductID, titleKey: "paywall.weekly", periodKey: "paywall.perWeek", price: unavailable, trialText: nil, isLifetime: false),
            PaywallPackage(id: AppConfig.yearlyProductID, titleKey: "paywall.yearly", periodKey: "paywall.perYear", price: unavailable, trialText: nil, isLifetime: false),
            PaywallPackage(id: AppConfig.lifetimeProductID, titleKey: "paywall.lifetime", periodKey: "paywall.once", price: unavailable, trialText: nil, isLifetime: true),
        ]
    }
}
