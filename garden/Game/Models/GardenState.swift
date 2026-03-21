//
//  GardenState.swift
//  garden
//
//  Created by Madison Tomihiro on 3/1/26.
//

import Foundation

// MARK: - Grid Constants

/// Shared constants for the garden grid layout.
enum GardenGrid {
    static let width  = 14
    static let height = 10
    static let tileSize: CGFloat = 24
    /// Total number of cells in the grid.
    static var count: Int { width * height }

    /// Scale factor: points per source pixel (tileSize / 16px base tile).
    static let pointsPerPixel: CGFloat = tileSize / 16.0

    /// Compute the display size for a sprite given its source pixel dimensions.
    /// Use this for all new sprites to keep a consistent pixel-art scale.
    static func spriteSize(pixelWidth: CGFloat, pixelHeight: CGFloat) -> CGSize {
        CGSize(width: pixelWidth * pointsPerPixel,
               height: pixelHeight * pointsPerPixel)
    }
}

// MARK: - BaseTile

/// The terrain type for a single grid cell.
enum BaseTile: String, Codable, CaseIterable {
    case water
    case grass
    case soil
    case bush
    case flowerDecor
    case stone
    case well
    case edgeFoliage
}

// MARK: - PlantInstance

/// A plant placed on a specific tile.
struct PlantInstance: Codable, Identifiable {
    let id: UUID
    /// Key into PlantCatalog (e.g. "strawberry").
    var plantTypeId: String
    /// Display name (e.g. "Sunflower", "Rose").
    var name: String
    /// Growth stage: 0 = seed → higher = more grown.
    var growthStage: Int
    /// Timestamp when the plant was placed.
    var plantedAt: Date

    init(
        id: UUID = UUID(),
        plantTypeId: String,
        name: String,
        growthStage: Int = 0,
        plantedAt: Date = .now
    ) {
        self.id = id
        self.plantTypeId = plantTypeId
        self.name = name
        self.growthStage = growthStage
        self.plantedAt = plantedAt
    }
}

// MARK: - GiftInstance

/// A gift left on a tile by the other player.
struct GiftInstance: Codable, Equatable {
    /// Unique gift identifier (can differ from id for sync).
    var giftId: String
    /// Who sent this gift.
    var fromUserId: String
    /// Gift type key (e.g. "bouquet", "heart").
    var type: String
    /// Description shown when the gift is claimed.
    var message: String?
    /// Wrapping style colour key (e.g. "pink", "blue", "green").
    var wrappingStyle: String?
    /// Timestamp when the gift was placed.
    var createdAt: Date
    /// Timestamp when the recipient claimed it (nil = unclaimed).
    var claimedAt: Date?
    /// Grid index where the gift is placed (optional).
    var tileIndex: Int?

    init(
        giftId: String = UUID().uuidString,
        fromUserId: String = "",
        type: String = "generic",
        message: String? = nil,
        wrappingStyle: String? = nil,
        createdAt: Date = .now,
        claimedAt: Date? = nil,
        tileIndex: Int? = nil
    ) {
        self.giftId = giftId
        self.fromUserId = fromUserId
        self.type = type
        self.message = message
        self.wrappingStyle = wrappingStyle
        self.createdAt = createdAt
        self.claimedAt = claimedAt
        self.tileIndex = tileIndex
    }
}

// MARK: - GardenState

/// The complete, serialisable state of one couple's garden.
struct GardenState: Codable {
    /// Grid dimensions (default 10×6).
    var width: Int  = GardenGrid.width
    var height: Int = GardenGrid.height

    /// Flat array of base tiles (row-major, count = width * height).
    var baseTiles: [BaseTile]

    /// Plants keyed by their flat grid index.
    var plantsByIndex: [Int: PlantInstance]

    /// Gifts keyed by their flat grid index.
    var giftsByIndex: [Int: GiftInstance]

    /// Flat index of the character's current position (optional).
    var characterIndex: Int?

    /// Flat index of the partner's character position (optional).
    var partnerIndex: Int?

    /// Last time the state was persisted.
    var updatedAt: Date

    // MARK: Init

    /// Creates a fresh garden with the designed starter layout.
    init() {
        self.baseTiles = Self.starterLayout.flatMap { $0 }
        self.plantsByIndex  = [:]
        self.giftsByIndex   = [:]
        self.characterIndex = 2 + 4 * GardenGrid.width // (col 2, row 4) – grass, left of plot
        self.partnerIndex   = 1 + 4 * GardenGrid.width // (col 1, row 4) – grass, next to character
        self.updatedAt      = .now
    }

    // Shorthand aliases for readability.
    private typealias T = BaseTile

    /// The hand-designed 14×10 forest clearing garden layout (Cats & Soup style).
    /// A bright grass clearing with a large irregular soil plot, surrounded by dense forest.
    private static let starterLayout: [[BaseTile]] = [
        //  0       1       2       3       4       5       6       7       8       9       10      11      12      13
        [.water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water],  // row 0
        [.water, .water, .water, .grass, .grass, .bush,  .grass, .grass, .grass, .grass, .grass, .water, .water, .water],  // row 1
        [.water, .water, .grass, .flowerDecor, .grass, .soil, .soil, .soil, .soil, .soil, .soil, .grass, .water, .water],  // row 2
        [.water, .bush,  .grass, .grass, .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .grass, .water],  // row 3
        [.water, .grass, .grass, .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .grass, .water],  // row 4
        [.water, .grass, .grass, .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .grass, .grass, .water],  // row 5
        [.water, .grass, .grass, .bush,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .soil,  .grass, .water, .water],  // row 6
        [.water, .water, .grass, .grass, .flowerDecor, .soil, .soil, .soil, .soil, .grass, .grass, .water, .water, .water],  // row 7
        [.water, .water, .water, .grass, .grass, .stone, .grass, .well,  .grass, .grass, .water, .water, .water, .water],  // row 8
        [.water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water, .water],  // row 9
    ]

    // MARK: Helpers

    /// Convert (col, row) → flat index.
    func index(col: Int, row: Int) -> Int {
        row * width + col
    }

    /// Convert flat index → (col, row).
    func coords(for index: Int) -> (col: Int, row: Int) {
        (index % width, index / width)
    }
}
