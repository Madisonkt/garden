//
//  AppStore.swift
//  garden
//
//  App-level routing and session state.
//

import Foundation
import Combine

/// Controls top-level navigation and holds lightweight session data.
/// Key fields are persisted to UserDefaults so the player resumes where they left off.
final class AppStore: ObservableObject {

    // MARK: - Persistence Keys

    private enum Keys {
        static let hasCompletedOnboarding = "app_hasCompletedOnboarding"
        static let gardenName = "app_gardenName"
        static let inviteCode = "app_inviteCode"
        static let partnerCode = "app_partnerCode"
        static let inventory = "app_inventory"
    }

    // MARK: - Onboarding

    enum OnboardingStep: Int, CaseIterable, Equatable {
        case welcome
        case nameGarden
        case firstPlotReveal
        case guidedPlanting
        case acceleratedGrowth
        case harvestTutorial
        case bouquetGoal
        case partnerInvite
        case transitionHome

        var progressIndex: Int { rawValue + 1 }
        var totalCount: Int { Self.allCases.count }
    }

    // MARK: - Route

    enum Route: Equatable {
        case onboarding
        case createGarden
        case joinGarden
        case pairing
        case main
    }

    @Published var route: Route = .onboarding
    @Published var onboardingStep: OnboardingStep = .welcome
    @Published var hasCompletedOnboarding: Bool = false {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding) }
    }

    // MARK: - Garden Metadata

    @Published var gardenName: String = "" {
        didSet { UserDefaults.standard.set(gardenName, forKey: Keys.gardenName) }
    }
    @Published var inviteCode: String = "" {
        didSet { UserDefaults.standard.set(inviteCode, forKey: Keys.inviteCode) }
    }
    @Published var partnerCode: String = "" {
        didSet { UserDefaults.standard.set(partnerCode, forKey: Keys.partnerCode) }
    }

    // MARK: - Seed Selection

    /// Currently selected seed type id passed into GardenScene.
    @Published var selectedSeedId: String = PlantDef.tomato.rawValue

    // MARK: - Inventory

    /// Harvested items and crafted goods keyed by item id.
    @Published var inventory: [String: Int] = [
        "tomato_seed": 5,
        "corn_seed": 3,
        "tulip_seed": 2
    ] {
        didSet { saveInventory() }
    }

    // MARK: - Gifts

    /// Gifts received from partner (unclaimed first, then claimed).
    @Published var giftsInbox: [GiftInstance] = []

    /// Gifts the player has sent.
    @Published var sentGifts: [GiftInstance] = []

    // MARK: - Init

    init() {
        let defaults = UserDefaults.standard

        let completed = defaults.bool(forKey: Keys.hasCompletedOnboarding)
        self.hasCompletedOnboarding = completed

        if let name = defaults.string(forKey: Keys.gardenName) {
            self.gardenName = name
        }
        if let code = defaults.string(forKey: Keys.inviteCode) {
            self.inviteCode = code
        }
        if let partner = defaults.string(forKey: Keys.partnerCode) {
            self.partnerCode = partner
        }
        if let savedInventory = defaults.dictionary(forKey: Keys.inventory) as? [String: Int] {
            self.inventory = savedInventory
        }

        // Skip straight to the game if onboarding was already completed
        if completed {
            self.route = .main
        }
    }

    // MARK: - Inventory Helpers

    /// Number of harvested tulips the player currently holds.
    var tulipCount: Int { inventory["tulip", default: 0] }

    /// Whether the player can afford a bouquet (costs 3 tulips).
    var canSendBouquet: Bool { tulipCount >= GiftCatalog.bouquetCostTulips }

    /// Add harvested items to inventory.
    func addItem(_ itemId: String, count: Int = 1) {
        inventory[itemId, default: 0] += count
    }

    /// Remove items from inventory. Returns false if insufficient.
    @discardableResult
    func removeItem(_ itemId: String, count: Int = 1) -> Bool {
        let current = inventory[itemId, default: 0]
        guard current >= count else { return false }
        inventory[itemId] = current - count
        if inventory[itemId] == 0 { inventory[itemId] = nil }
        return true
    }

    // MARK: - Gift Actions

    /// Craft and send a bouquet to the partner. Returns the gift or nil if cannot afford.
    func sendBouquet(message: String?, wrappingStyle: String?) -> GiftInstance? {
        guard removeItem("tulip", count: GiftCatalog.bouquetCostTulips) else { return nil }

        let gift = GiftInstance(
            giftId: UUID().uuidString,
            fromUserId: "me",
            type: "bouquet",
            message: message,
            wrappingStyle: wrappingStyle,
            createdAt: .now,
            claimedAt: nil,
            tileIndex: nil
        )

        sentGifts.append(gift)
        return gift
    }

    /// Receive a gift into the inbox (called when partner sends one, or for local testing).
    func receiveGift(_ gift: GiftInstance) {
        giftsInbox.insert(gift, at: 0) // newest first
    }

    /// Mark an inbox gift as claimed.
    func claimGift(giftId: String) {
        if let idx = giftsInbox.firstIndex(where: { $0.giftId == giftId }) {
            giftsInbox[idx].claimedAt = .now
        }
    }

    // MARK: - Helpers

    /// Generate a short random invite code (local mock).
    func generateInviteCode() {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        inviteCode = String((0..<6).map { _ in chars.randomElement()! })
    }

    /// Whether the user has "paired" (partner code entered).
    var isPaired: Bool {
        !partnerCode.isEmpty
    }

    func advanceOnboarding() {
        guard let next = OnboardingStep(rawValue: onboardingStep.rawValue + 1) else { return }
        onboardingStep = next
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        route = .main
    }

    // MARK: - Persistence Helpers

    private func saveInventory() {
        UserDefaults.standard.set(inventory, forKey: Keys.inventory)
    }
}
