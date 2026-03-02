//
//  GardenStore.swift
//  garden
//
//  Created by Madison Tomihiro on 3/1/26.
//

import Foundation
import Combine

/// Observable data store that owns the canonical `GardenState`.
///
/// - Publishes changes so SwiftUI redraws automatically.
/// - Persists to a local JSON file in the app's documents directory.
/// - Use `GardenStore.shared` when you need a singleton (e.g. from SpriteKit).
final class GardenStore: ObservableObject {

    // MARK: - Singleton

    static let shared = GardenStore()

    // MARK: - Published State

    @Published private(set) var state: GardenState

    // MARK: - Init

    init() {
        // Attempt to load saved state; fall back to a fresh garden.
        self.state = Self.loadFromDisk() ?? GardenState()
    }

    // MARK: - Persistence

    /// The URL where garden state JSON is saved.
    private static var fileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("garden_state.json")
    }

    /// Save current state to disk as JSON.
    func save() {
        state.updatedAt = .now
        do {
            let data = try JSONEncoder().encode(state)
            try data.write(to: Self.fileURL, options: .atomic)
        } catch {
            print("[GardenStore] save failed: \(error)")
        }
    }

    /// Load state from disk, returning nil if no file exists or decoding fails.
    private static func loadFromDisk() -> GardenState? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode(GardenState.self, from: data)
        } catch {
            print("[GardenStore] load failed: \(error)")
            return nil
        }
    }

    // MARK: - Mutations

    /// Place a plant on the grid. Overwrites any existing plant at that index.
    func plant(_ plant: PlantInstance, at index: Int) {
        guard index >= 0, index < GardenGrid.count else { return }
        state.plantsByIndex[index] = plant
        save()
    }

    /// Remove the plant at a grid index (harvest / clear).
    func removePlant(at index: Int) {
        state.plantsByIndex.removeValue(forKey: index)
        save()
    }

    /// Place a gift on the grid.
    func placeGift(_ gift: GiftInstance, at index: Int) {
        guard index >= 0, index < GardenGrid.count else { return }
        state.giftsByIndex[index] = gift
        save()
    }

    /// Mark a gift as claimed and persist.
    func claimGift(at index: Int) {
        state.giftsByIndex[index]?.claimedAt = .now
        save()
    }

    /// Move the character sprite to a new tile index.
    func moveCharacter(to index: Int) {
        guard index >= 0, index < GardenGrid.count else { return }
        state.characterIndex = index
        // Don't save on every frame move — caller can batch saves.
    }

    /// Replace the entire state (e.g. after a sync).
    func replaceState(_ newState: GardenState) {
        state = newState
        save()
    }
}
