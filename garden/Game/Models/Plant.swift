//
//  Plant.swift
//  garden
//
//  Plant instance with sprite and delta-time growth updates.
//

import SpriteKit

class Plant {
    let type: PlantDef
    let sprite: SKSpriteNode
    let plantedAt: Date
    let tileIndex: Int
    private let stages: [SKTexture]
    private(set) var currentStage: Int = 0
    private var growthTimer: TimeInterval = 0

    var isFullyGrown: Bool { currentStage >= stages.count - 1 }

    /// Create a brand-new plant (just planted).
    init(type: PlantDef, tileIndex: Int, position: CGPoint, tileSize: CGFloat = GardenGrid.tileSize) {
        self.type = type
        self.tileIndex = tileIndex
        self.plantedAt = Date()
        self.stages = type.stages
        self.sprite = SKSpriteNode(texture: stages.first)
        self.sprite.size = Self.spriteSize(for: type, tileSize: tileSize)
        // Anchor at bottom-center so tall plants grow upward from the tile
        self.sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        // Offset position so bottom aligns with tile bottom
        self.sprite.position = CGPoint(x: position.x, y: position.y - tileSize / 2)
        self.sprite.zPosition = 2
        self.sprite.name = "plant_\(tileIndex)"
    }

    /// Restore a plant from saved state (e.g. on scene load).
    init(type: PlantDef, tileIndex: Int, position: CGPoint, plantedAt: Date, tileSize: CGFloat = GardenGrid.tileSize) {
        self.type = type
        self.tileIndex = tileIndex
        self.plantedAt = plantedAt
        self.stages = type.stages
        self.sprite = SKSpriteNode(texture: stages.first)
        self.sprite.size = Self.spriteSize(for: type, tileSize: tileSize)
        self.sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        self.sprite.position = CGPoint(x: position.x, y: position.y - tileSize / 2)
        self.sprite.zPosition = 2
        self.sprite.name = "plant_\(tileIndex)"

        // Fast-forward to current stage based on elapsed time
        let elapsed = Date().timeIntervalSince(plantedAt)
        let stagesElapsed = Int(elapsed / type.growthInterval)
        currentStage = min(stagesElapsed, stages.count - 1)
        // Carry over partial progress toward next stage
        growthTimer = elapsed - (Double(currentStage) * type.growthInterval)
        sprite.texture = stages[currentStage]
    }

    private static func spriteSize(for type: PlantDef, tileSize: CGFloat) -> CGSize {
        CGSize(width: tileSize, height: tileSize * CGFloat(type.spriteHeight))
    }

    /// Call every frame with the scene's delta time.
    func update(deltaTime: TimeInterval) {
        guard !isFullyGrown else { return }
        growthTimer += deltaTime
        if growthTimer >= type.growthInterval {
            growthTimer -= type.growthInterval
            currentStage = min(currentStage + 1, stages.count - 1)
            sprite.texture = stages[currentStage]
        }
    }

    /// Current growth progress from 0.0 to 1.0.
    var growthProgress: Double {
        let elapsed = Date().timeIntervalSince(plantedAt)
        return min(elapsed / type.totalGrowTime, 1.0)
    }

    /// Convert to a PlantInstance for serialization.
    func toInstance() -> PlantInstance {
        PlantInstance(
            plantTypeId: type.rawValue,
            name: type.displayName,
            growthStage: currentStage,
            plantedAt: plantedAt
        )
    }
}
