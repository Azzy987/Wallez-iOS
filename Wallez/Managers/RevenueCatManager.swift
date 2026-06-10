import SwiftUI
import RevenueCat
import FirebaseAuth

// MARK: - RevenueCat Manager

@MainActor
class RevenueCatManager: NSObject, ObservableObject {
    static let shared = RevenueCatManager()

    // MARK: - Published State

    /// Whether the user has an active Wallez Pro entitlement
    @Published var isPro: Bool = false

    /// The currently active offering from RevenueCat (used to drive PaywallView)
    @Published var currentOffering: Offering? = nil

    /// Customer info snapshot — updated on every purchase/restore/launch
    @Published var customerInfo: CustomerInfo? = nil

    /// StoreKit products are also loaded directly so purchases still work if
    /// the RevenueCat offering has not propagated yet.
    @Published private(set) var productsByID: [String: StoreProduct] = [:]

    /// Introductory pricing must only be advertised to customers who are
    /// eligible for it in their App Store subscription group.
    @Published private(set) var introEligibilityByProductID: [String: IntroEligibilityStatus] = [:]

    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil

    // MARK: - Constants

    static let entitlementID = AppConfig.entitlementID
    static let apiKey = AppConfig.revenueCatAPIKey
    static let monthlyProductID = AppConfig.monthlyProductID
    static let yearlyProductID = AppConfig.yearlyProductID
    private static let premiumCacheKey = "is_premium_cached"
    private static let premiumRefreshCooldown: TimeInterval = 30

    // Session-level cooldown: track last full refresh time
    private var lastRefreshTime: Date = .distantPast

    // MARK: - Init

    override private init() {
        super.init()
        guard AppConfig.isRevenueCatEnabled else {
            isPro = false
            UserDefaults.standard.set(false, forKey: Self.premiumCacheKey)
            return
        }
        // Seed isPro from UserDefaults immediately — no Firestore call needed at startup
        isPro = UserDefaults.standard.bool(forKey: Self.premiumCacheKey)
        if Purchases.isConfigured {
            Purchases.shared.delegate = self
        }
    }

    func attachToConfiguredSDK() {
        guard AppConfig.isRevenueCatEnabled, Purchases.isConfigured else { return }
        Purchases.shared.delegate = self
    }

    // MARK: - Public API

    /// Login the current Firebase user to RevenueCat so purchases sync to their account.
    func loginWithFirebaseUID() async {
        guard AppConfig.isRevenueCatEnabled else { return }
        guard Purchases.isConfigured else { return }
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            let (info, _) = try await Purchases.shared.logIn(uid)
            applyCustomerInfo(info)
            print("RevenueCat: logged in as Firebase UID \(uid)")
        } catch {
            print("RevenueCat: login error: \(error.localizedDescription)")
        }
    }

    /// Log out from RevenueCat (call when user signs out of Firebase).
    func logout() async {
        guard AppConfig.isRevenueCatEnabled else { return }
        guard Purchases.isConfigured else { return }
        do {
            let info = try await Purchases.shared.logOut()
            applyCustomerInfo(info)
            print("RevenueCat: logged out (anonymous)")
        } catch {
            print("RevenueCat: logout error: \(error.localizedDescription)")
        }
    }

    /// Purchase a package. Returns true on success, false on user cancellation, throws on error.
    @discardableResult
    func purchase(package: Package) async throws -> Bool {
        guard AppConfig.isRevenueCatEnabled else { return false }
        guard Purchases.isConfigured else { return false }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            applyCustomerInfo(result.customerInfo)
            return !result.userCancelled
        } catch {
            if (error as NSError).domain == "SKErrorDomain",
               (error as NSError).code == 2 { // SKErrorPaymentCancelled
                return false
            }
            errorMessage = error.localizedDescription
            throw error
        }
    }

    /// Purchases one of Wallez's configured subscriptions. Packages from the
    /// current offering are preferred; direct StoreKit products are a safe
    /// fallback while dashboard offering changes propagate.
    @discardableResult
    func purchase(productID: String) async throws -> Bool {
        guard AppConfig.isRevenueCatEnabled, Purchases.isConfigured else { return false }
        isLoading = true
        defer { isLoading = false }

        do {
            let result: PurchaseResultData
            if let package = package(productID: productID) {
                result = try await Purchases.shared.purchase(package: package)
            } else {
                if productsByID[productID] == nil {
                    await fetchProducts()
                }
                guard let product = productsByID[productID] else {
                    throw NSError(
                        domain: "RevenueCatManager",
                        code: 404,
                        userInfo: [NSLocalizedDescriptionKey: "Subscription product \(productID) is unavailable."]
                    )
                }
                result = try await Purchases.shared.purchase(product: product)
            }
            applyCustomerInfo(result.customerInfo)
            return !result.userCancelled
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    /// Restore purchases from the App Store.
    func restorePurchases() async throws {
        guard AppConfig.isRevenueCatEnabled else { return }
        guard Purchases.isConfigured else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let info = try await Purchases.shared.restorePurchases()
            applyCustomerInfo(info)
            if !isPro {
                errorMessage = "No active purchases found."
            }
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }

    /// Refresh customer info + current offering from RevenueCat servers.
    func refreshAll() async {
        guard AppConfig.isRevenueCatEnabled else { return }
        guard Purchases.isConfigured else { return }
        lastRefreshTime = Date()
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.refreshCustomerInfo() }
            group.addTask { await self.fetchOffering() }
            group.addTask { await self.fetchProducts() }
            group.addTask { await self.fetchIntroEligibility() }
        }
    }

    /// Only refreshes if more than 30 seconds have elapsed since last refresh.
    /// Use this on screen appear instead of refreshAll() to avoid redundant network calls.
    func refreshIfNeeded() async {
        guard AppConfig.isRevenueCatEnabled else { return }
        let elapsed = Date().timeIntervalSince(lastRefreshTime)
        guard elapsed >= Self.premiumRefreshCooldown else { return }
        await refreshAll()
    }

    var monthlyPackage: Package? {
        package(productID: Self.monthlyProductID)
    }

    var yearlyPackage: Package? {
        package(productID: Self.yearlyProductID)
    }

    func product(productID: String) -> StoreProduct? {
        package(productID: productID)?.storeProduct ?? productsByID[productID]
    }

    func isEligibleForIntroOffer(productID: String) -> Bool {
        introEligibilityByProductID[productID]?.isEligible == true
    }

    func package(productID: String) -> Package? {
        guard let currentOffering else { return nil }
        if productID == Self.monthlyProductID, let monthly = currentOffering.monthly {
            return monthly
        }
        if productID == Self.yearlyProductID, let annual = currentOffering.annual {
            return annual
        }
        return currentOffering.availablePackages.first {
            $0.storeProduct.productIdentifier == productID
        }
    }

    // MARK: - Private Helpers

    private func refreshCustomerInfo() async {
        do {
            let info = try await Purchases.shared.customerInfo()
            applyCustomerInfo(info)
        } catch {
            print("RevenueCat: customerInfo error: \(error.localizedDescription)")
        }
    }

    private func fetchOffering() async {
        do {
            let offerings = try await Purchases.shared.offerings()
            // Prefer "current" offering, fall back to "default" by name, else first available
            currentOffering = offerings.current
                ?? offerings.all["default"]
                ?? offerings.all.values.first
            let pkgs = currentOffering?.availablePackages.map { $0.identifier } ?? []
            print("✅ RevenueCat: offering='\(currentOffering?.identifier ?? "nil")' packages=\(pkgs) allKeys=\(offerings.all.keys)")
            errorMessage = nil
            if currentOffering == nil {
                errorMessage = "No RevenueCat offerings returned."
                print("⚠️ RevenueCat: NO offerings at all. all=\(offerings.all.keys)")
            }
        } catch {
            errorMessage = error.localizedDescription
            print("❌ RevenueCat: offerings error: \(error.localizedDescription)")
        }
    }

    private func fetchProducts() async {
        let identifiers = [Self.monthlyProductID, Self.yearlyProductID]
        let products = await Purchases.shared.products(identifiers)
        productsByID = Dictionary(uniqueKeysWithValues: products.map { ($0.productIdentifier, $0) })
        let found = products.map(\.productIdentifier).sorted().joined(separator: ", ")
        print("✅ RevenueCat: StoreKit products=[\(found)]")
    }

    private func fetchIntroEligibility() async {
        let identifiers = [Self.monthlyProductID, Self.yearlyProductID]
        let eligibility = await Purchases.shared.checkTrialOrIntroDiscountEligibility(
            productIdentifiers: identifiers
        )
        introEligibilityByProductID = eligibility.mapValues(\.status)
    }

    /// Apply new customer info and sync premium status into UserManager + Firebase.
    private func applyCustomerInfo(_ info: CustomerInfo) {
        customerInfo = info
        let entitlement = info.entitlements[Self.entitlementID]
        let active = entitlement?.isActive == true
        isPro = active

        // Cache premium status to UserDefaults for instant read on next launch
        UserDefaults.standard.set(active, forKey: Self.premiumCacheKey)

        if active {
            let productID = entitlement?.productIdentifier ?? ""
            let premiumType: UserManager.PremiumType
            if productID == Self.yearlyProductID {
                premiumType = .yearly
            } else if productID == Self.monthlyProductID {
                premiumType = .monthly
            } else {
                premiumType = .subscription
            }
            UserManager.shared.updatePremiumStatus(
                type: premiumType,
                activeSince: entitlement?.latestPurchaseDate,
                expiryDate: entitlement?.expirationDate
            )
            Task {
                await FirebaseUserDataManager.shared.updatePremiumStatus(
                    premium: true,
                    premiumType: premiumType.rawValue,
                    premiumSince: entitlement?.latestPurchaseDate,
                    premiumExpiry: entitlement?.expirationDate
                )
            }
        } else {
            UserManager.shared.updatePremiumStatus(type: .none, activeSince: nil, expiryDate: nil)
            Task {
                await FirebaseUserDataManager.shared.updatePremiumStatus(
                    premium: false,
                    premiumType: nil,
                    premiumSince: nil,
                    premiumExpiry: nil
                )
            }
        }
    }
}

// MARK: - PurchasesDelegate

extension RevenueCatManager: PurchasesDelegate {
    nonisolated func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        Task { @MainActor in
            self.applyCustomerInfo(customerInfo)
        }
    }
}
