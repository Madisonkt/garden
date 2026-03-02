//
//  GardenScene.swift
//  garden
//
//  Starter SpriteKit scene for cozy couples garden
//

import SpriteKit
import WidgetKit

final class GardenScene: SKScene {

    // MARK: - Grid Config

    private let gridWidth  = GardenGrid.width
    private let gridHeight = GardenGrid.height
    private let tileSize: CGFloat = GardenGrid.tileSize

    // MARK: - State

    /// Reference to the shared store so the scene can read garden state.
    var store: GardenStore = .shared

    /// Reference to the AppStore for inventory bridging.
    weak var appStore: AppStore?

    /// Callback fired when a gift is claimed (passes the gift instance for toast display).
    var onGiftClaimed: ((GiftInstance) -> Void)?

    private var baseTiles: [BaseTile] = []
    private var characterIndex: Int = 0
    private var partnerIndex: Int = 0

    // MARK: - Character Animation

    private var playerAnimator: CharacterAnimator?
    private var partnerAnimator: CharacterAnimator?
    /// True while the character is walking to a tile (blocks new actions).
    private var isMoving = false

    // MARK: - Chickens

    private var chickens: [ChickenAnimator] = []

    // MARK: - Tilling

    /// Set of tile indices that have been tilled (soil must be tilled before planting).
    private var tilledIndices: Set<Int> = []
    /// SKSpriteNode overlays for tilled dirt textures.
    private var tilledNodesByIndex: [Int: SKSpriteNode] = [:]

    // MARK: - Planting & Inventory (MVP)

    /// The seed type currently selected by the player (set from SwiftUI).
    private var selectedSeedId: String = PlantCatalog.strawberry.id

    private var plantsByIndex: [Int: PlantInstance] = [:]
    private var inventory: [String: Int] = [:]

    /// One SKSpriteNode per planted tile index.
    private var plantNodesByIndex: [Int: SKSpriteNode] = [:]

    private var growthTimer: Timer?

    // MARK: - Gifts (MVP)

    private var giftsByIndex: [Int: GiftInstance] = [:]
    private var giftNodesByIndex: [Int: SKSpriteNode] = [:]

    /// Default spawn location (row 2, col 7).
    private let defaultGiftIndex = 2 * GardenGrid.width + 8

    // MARK: - Node Layers

    private let tileLayer      = SKNode()
    private let tilledLayer    = SKNode()
    private let plantLayer     = SKNode()
    private let characterLayer = SKNode()
    private let giftLayer      = SKNode()

    // MARK: - Scene Lifecycle

    override func didMove(to view: SKView) {
        // Water color background to match the Sprout Lands water tiles
        backgroundColor = UIColor(red: 156/255, green: 213/255, blue: 194/255, alpha: 1)
        view.shouldCullNonVisibleNodes = true

        addChild(tileLayer)
        addChild(tilledLayer)
        addChild(plantLayer)
        addChild(characterLayer)
        addChild(giftLayer)

        loadStarterLayout()
        buildGarden()
        buildChickens()
        startGrowthTimer()

        spawnTestGift()        // for testing
        refreshGiftVisuals()
        refreshPlantVisuals()

        pushWidgetSnapshot()   // initial snapshot
    }

    override func willMove(from view: SKView) {
        super.willMove(from: view)
        growthTimer?.invalidate()
        growthTimer = nil
    }

    private func startGrowthTimer() {
        growthTimer?.invalidate()
        growthTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.refreshPlantVisuals()
        }
    }

    /// Updates every plant sprite to reflect its current growth stage.
    private func refreshPlantVisuals() {
        let now = Date()

        for (index, plant) in plantsByIndex {
            guard let type = PlantCatalog.type(for: plant.plantTypeId) else { continue }

            let stage = growthStageIndex(plantedAt: plant.plantedAt, now: now, type: type)
            let textureName = type.spriteNames[stage]

            if let node = plantNodesByIndex[index] {
                // Only swap texture if changed (cheap optimisation)
                if node.texture?.description.contains(textureName) != true {
                    let newTex = SKTexture(imageNamed: textureName)
                    newTex.filteringMode = .nearest
                    node.texture = newTex
                }
            } else {
                // Create node if missing
                createPlantNode(at: index, textureName: textureName)
            }
        }

        // Remove nodes for any plants that no longer exist
        let existing = Set(plantNodesByIndex.keys)
        let current  = Set(plantsByIndex.keys)
        for removedIndex in existing.subtracting(current) {
            plantNodesByIndex[removedIndex]?.removeFromParent()
            plantNodesByIndex[removedIndex] = nil
        }
    }

    private func createPlantNode(at index: Int, textureName: String) {
        let (x, y) = xy(index: index)

        let tex = SKTexture(imageNamed: textureName)
        tex.filteringMode = .nearest
        let node = SKSpriteNode(texture: tex)
        node.size = CGSize(width: tileSize, height: tileSize)
        node.position = positionFor(x: x, y: y)
        node.zPosition = 2
        node.name = "plant_\(index)"

        plantLayer.addChild(node)
        plantNodesByIndex[index] = node
    }

    // MARK: - Gift Rendering

    private func refreshGiftVisuals() {
        // Create/update nodes
        for (index, _) in giftsByIndex {
            if giftNodesByIndex[index] == nil {
                createGiftNode(at: index)
            }
        }

        // Remove nodes that no longer have gifts
        let existing = Set(giftNodesByIndex.keys)
        let current = Set(giftsByIndex.keys)

        for removed in existing.subtracting(current) {
            giftNodesByIndex[removed]?.removeFromParent()
            giftNodesByIndex[removed] = nil
        }
    }

    private func createGiftNode(at index: Int) {
        let (x, y) = xy(index: index)

        let giftTex = SKTexture(imageNamed: "gift_present_0")
        giftTex.filteringMode = .nearest
        let node = SKSpriteNode(texture: giftTex)
        node.size = CGSize(width: tileSize, height: tileSize)
        node.position = positionFor(x: x, y: y)
        node.zPosition = 4
        node.name = "gift_\(index)"

        giftLayer.addChild(node)
        giftNodesByIndex[index] = node

        // Subtle idle bounce (cozy polish)
        let up = SKAction.moveBy(x: 0, y: 2, duration: 0.9)
        let down = up.reversed()
        let seq = SKAction.sequence([up, down])
        node.run(.repeatForever(seq))
    }

    // MARK: - Starter Layout

    /// Loads the designed tile layout from the current garden state.
    private func loadStarterLayout() {
        let state = store.state
        baseTiles      = state.baseTiles
        characterIndex = state.characterIndex ?? idx(x: 6, y: 4)
        partnerIndex   = state.partnerIndex ?? idx(x: 9, y: 4)
    }

    // MARK: - Build Scene

    private func buildGarden() {
        buildBaseTiles()
        buildCharacter()
    }

    // MARK: - Grass Autotile

    private static let grassFillVariants = [
        "tile_grass_0", "tile_grass_1", "tile_grass_2",
        "tile_grass_3", "tile_grass_4", "tile_grass_5"
    ]

    /// Check whether a grid cell counts as "land" (not water / not out of bounds).
    private func isLand(col: Int, row: Int) -> Bool {
        guard col >= 0, col < gridWidth, row >= 0, row < gridHeight else { return false }
        return baseTiles[row * gridWidth + col] != .water
    }

    /// Pick the correct grass edge / fill texture for a land tile based on its water neighbours.
    private func grassTextureName(at index: Int) -> String {
        let (col, row) = xy(index: index)

        let t = isLand(col: col, row: row - 1)
        let r = isLand(col: col + 1, row: row)
        let b = isLand(col: col, row: row + 1)
        let l = isLand(col: col - 1, row: row)

        if t && r && b && l {
            return Self.grassFillVariants[index % Self.grassFillVariants.count]
        }

        if !t && !l { return "grass_edge_tl" }
        if !t && !r { return "grass_edge_tr" }
        if !b && !l { return "grass_edge_bl" }
        if !b && !r { return "grass_edge_br" }

        if !t { return "grass_edge_t" }
        if !r { return "grass_edge_r" }
        if !b { return "grass_edge_b" }
        if !l { return "grass_edge_l" }

        return "tile_grass_0"
    }

    // MARK: - Soil Autotile

    private static let soilFillVariants = [
        "tile_soil_0", "tile_soil_1", "tile_soil_2",
        "tile_soil_3", "tile_soil_4", "tile_soil_5"
    ]

    /// Check whether a grid cell is soil.
    private func isSoil(col: Int, row: Int) -> Bool {
        guard col >= 0, col < gridWidth, row >= 0, row < gridHeight else { return false }
        return baseTiles[row * gridWidth + col] == .soil
    }

    /// Pick the correct soil edge / fill texture based on neighbouring soil tiles.
    private func soilTextureName(at index: Int) -> String {
        let (col, row) = xy(index: index)

        let t = isSoil(col: col, row: row - 1)
        let r = isSoil(col: col + 1, row: row)
        let b = isSoil(col: col, row: row + 1)
        let l = isSoil(col: col - 1, row: row)

        if t && r && b && l {
            return Self.soilFillVariants[index % Self.soilFillVariants.count]
        }

        if !t && !l { return "soil_edge_tl" }
        if !t && !r { return "soil_edge_tr" }
        if !b && !l { return "soil_edge_bl" }
        if !b && !r { return "soil_edge_br" }

        if !t { return "soil_edge_t" }
        if !r { return "soil_edge_r" }
        if !b { return "soil_edge_b" }
        if !l { return "soil_edge_l" }

        return "tile_soil_0"
    }

    // MARK: - Build Tiles

    private func buildBaseTiles() {
        tileLayer.removeAllChildren()

        for index in 0..<baseTiles.count {
            let (x, y) = xy(index: index)
            let tileType = baseTiles[index]
            let pos = positionFor(x: x, y: y)

            if tileType == .water {
                // Water tile
                let tex = SKTexture(imageNamed: "tile_water_0")
                tex.filteringMode = .nearest
                let sprite = SKSpriteNode(texture: tex)
                sprite.size = CGSize(width: tileSize, height: tileSize)
                sprite.position = pos
                sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                sprite.zPosition = 0
                sprite.name = "tile_\(index)"
                tileLayer.addChild(sprite)
            } else {
                // Land tile: grass autotile base with proper edges
                let grassName = grassTextureName(at: index)
                let grassTex = SKTexture(imageNamed: grassName)
                grassTex.filteringMode = .nearest
                let grassSprite = SKSpriteNode(texture: grassTex)
                grassSprite.size = CGSize(width: tileSize, height: tileSize)
                grassSprite.position = pos
                grassSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                grassSprite.zPosition = 0
                grassSprite.name = "tile_\(index)"
                tileLayer.addChild(grassSprite)

                // Soil: autotiled overlay on top of grass
                if tileType == .soil {
                    let soilName = soilTextureName(at: index)
                    let soilTex = SKTexture(imageNamed: soilName)
                    soilTex.filteringMode = .nearest
                    let soilSprite = SKSpriteNode(texture: soilTex)
                    soilSprite.size = CGSize(width: tileSize, height: tileSize)
                    soilSprite.position = pos
                    soilSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    soilSprite.zPosition = 0.5
                    tileLayer.addChild(soilSprite)
                } else if tileType != .grass {
                    // Other content overlay (bush, flowers, etc.)
                    let contentTex = SKTexture(imageNamed: textureName(for: tileType))
                    contentTex.filteringMode = .nearest
                    let contentSprite = SKSpriteNode(texture: contentTex)
                    contentSprite.size = CGSize(width: tileSize, height: tileSize)
                    contentSprite.position = pos
                    contentSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    contentSprite.zPosition = 0.5
                    tileLayer.addChild(contentSprite)
                }
            }
        }
    }

    private func buildCharacter() {
        // Player character — animated sprite sized to tile grid
        let (x1, y1) = xy(index: characterIndex)
        let pos1 = positionFor(x: x1, y: y1)
        let playerSprite = CharacterAnimator.makeSprite(at: pos1, variant: .player, name: "character")
        characterLayer.addChild(playerSprite)

        let animator = CharacterAnimator(sprite: playerSprite, variant: .player)
        animator.playIdle()
        playerAnimator = animator

        // Partner character — animated with premium variant 1
        let (x2, y2) = xy(index: partnerIndex)
        let pos2 = positionFor(x: x2, y: y2)
        let partnerSprite = CharacterAnimator.makeSprite(at: pos2, variant: .partner(1), name: "partner")
        characterLayer.addChild(partnerSprite)

        let pAnimator = CharacterAnimator(sprite: partnerSprite, variant: .partner(1))
        pAnimator.playIdle()
        partnerAnimator = pAnimator
    }

    // MARK: - Chickens

    /// Place 3 chickens on grass tiles and start their wander AI.
    private func buildChickens() {
        let chickenSpots: [(Int, Int)] = [
            (10, 1),   // top-right grass area
            (3, 8),    // bottom-left near stone
            (1, 5),    // left side grass
        ]

        for (col, row) in chickenSpots {
            let chicken = ChickenAnimator(col: col, row: row)
            let pos = positionFor(x: col, y: row)
            chicken.sprite.position = pos
            characterLayer.addChild(chicken.sprite)

            // Wire up callbacks for passable-tile checks and position mapping
            chicken.canPass = { [weak self] c, r in
                guard let self = self else { return false }
                guard c >= 0, c < self.gridWidth, r >= 0, r < self.gridHeight else { return false }
                let tile = self.baseTiles[r * self.gridWidth + c]
                return tile == .grass || tile == .flowerDecor
            }
            chicken.positionForTile = { [weak self] c, r in
                self?.positionFor(x: c, y: r) ?? .zero
            }

            chicken.playHeart()
            chicken.startWandering()
            chickens.append(chicken)
        }
    }

    // MARK: - Character Movement

    /// Walk the player character to the given tile index, then invoke completion.
    private func walkCharacter(to targetIndex: Int, completion: (() -> Void)? = nil) {
        guard !isMoving, let animator = playerAnimator else {
            completion?()
            return
        }

        let start = positionFor(xy: characterIndex)
        let end = positionFor(xy: targetIndex)
        let dir = CharacterAnimator.direction(from: start, to: end)

        // Distance in tiles for timing
        let (sx, sy) = xy(index: characterIndex)
        let (ex, ey) = xy(index: targetIndex)
        let steps = max(abs(ex - sx), abs(ey - sy))
        guard steps > 0 else { completion?(); return }

        let duration = Double(steps) * 0.15

        isMoving = true
        animator.playWalk(direction: dir)

        let move = SKAction.move(to: end, duration: duration)
        move.timingMode = .easeInEaseOut

        animator.sprite.run(move) { [weak self] in
            self?.characterIndex = targetIndex
            self?.isMoving = false
            animator.playIdle()
            completion?()
        }
    }

    /// Convenience: get position from a tile index.
    private func positionFor(xy index: Int) -> CGPoint {
        let (x, y) = xy(index: index)
        return positionFor(x: x, y: y)
    }

    // MARK: - Touch Handling

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let nodesHere = nodes(at: location)

        // 1️⃣ Gift tap (highest priority)
        for node in nodesHere {
            if let name = node.name, name.starts(with: "gift_") {
                if let index = Int(name.replacingOccurrences(of: "gift_", with: "")) {
                    handleGiftClaim(at: index)
                    return
                }
            }
        }

        // 2️⃣ Plant tap
        for node in nodesHere {
            if let name = node.name, name.starts(with: "plant_") {
                if let index = Int(name.replacingOccurrences(of: "plant_", with: "")) {
                    handlePlantTap(index: index)
                    return
                }
            }
        }

        // 3️⃣ Tile tap
        for node in nodesHere {
            if let name = node.name,
               name.starts(with: "tile_"),
               let index = Int(name.replacingOccurrences(of: "tile_", with: "")) {
                handleTileTap(index: index)
                return
            }
        }
    }

    private func handlePlantTap(index: Int) {
        guard let plant = plantsByIndex[index],
              let type = PlantCatalog.type(for: plant.plantTypeId)
        else { return }

        let now = Date()
        if isMature(plantedAt: plant.plantedAt, now: now, type: type) {
            handleHarvest(at: index)
        } else {
            // Optional: show a tiny "still growing" feedback later
            print("⏳ Still growing at \(index)")
        }
    }

    private func handleTileTap(index: Int) {
        let tile = baseTiles[index]

        switch tile {
        case .soil:
            if tilledIndices.contains(index) {
                // Already tilled — walk + plant
                let adjacent = adjacentIndex(to: index, from: characterIndex)
                walkCharacter(to: adjacent) { [weak self] in
                    guard let self else { return }
                    let dir = CharacterAnimator.direction(
                        from: self.positionFor(xy: self.characterIndex),
                        to: self.positionFor(xy: index)
                    )
                    self.playerAnimator?.playPlant(direction: dir) {
                        self.handlePlant(at: index)
                    }
                }
            } else {
                // Not yet tilled — walk + hoe animation → till the soil
                let adjacent = adjacentIndex(to: index, from: characterIndex)
                walkCharacter(to: adjacent) { [weak self] in
                    guard let self else { return }
                    let dir = CharacterAnimator.direction(
                        from: self.positionFor(xy: self.characterIndex),
                        to: self.positionFor(xy: index)
                    )
                    self.playerAnimator?.playPlant(direction: dir) {
                        self.tillSoil(at: index)
                    }
                }
            }
        default:
            // Walk to tapped tile on grass/other passable tiles
            if isPassable(index) {
                walkCharacter(to: index)
            }
        }
    }

    /// Find the closest passable tile adjacent to target, starting from source.
    private func adjacentIndex(to target: Int, from source: Int) -> Int {
        let (tx, ty) = xy(index: target)
        let (sx, sy) = xy(index: source)

        // Prefer the side closest to source
        let candidates = [
            (tx, ty - 1), (tx, ty + 1), (tx - 1, ty), (tx + 1, ty)
        ]
        .filter { isPassable(idx(x: $0.0, y: $0.1)) }
        .sorted { a, b in
            let da = abs(a.0 - sx) + abs(a.1 - sy)
            let db = abs(b.0 - sx) + abs(b.1 - sy)
            return da < db
        }

        if let best = candidates.first {
            return idx(x: best.0, y: best.1)
        }
        return source // stay put if nothing found
    }

    /// Whether a tile index is valid and walkable.
    private func isPassable(_ index: Int) -> Bool {
        guard index >= 0, index < baseTiles.count else { return false }
        let tile = baseTiles[index]
        return tile == .grass || tile == .soil || tile == .flowerDecor || tile == .stone
    }

    // MARK: - Seed Selection (called from SwiftUI)

    /// Update the currently selected seed type.
    func setSelectedSeed(id: String) {
        selectedSeedId = id
    }

    // MARK: - Gameplay Hooks

    // MARK: - Tilling

    /// Mark a soil tile as tilled and show the tilled dirt overlay.
    private func tillSoil(at index: Int) {
        guard baseTiles[index] == .soil else { return }
        guard !tilledIndices.contains(index) else { return }

        tilledIndices.insert(index)
        refreshTilledVisuals()
        print("🪓 Tilled soil at \(index)")
    }

    // MARK: - Tilled Dirt Autotile

    private static let tilledFillVariants = [
        "tilled_fill_0", "tilled_fill_1", "tilled_fill_2",
        "tilled_fill_3", "tilled_fill_4", "tilled_fill_5"
    ]

    /// Whether a given cell is tilled.
    private func isTilled(col: Int, row: Int) -> Bool {
        guard col >= 0, col < gridWidth, row >= 0, row < gridHeight else { return false }
        return tilledIndices.contains(row * gridWidth + col)
    }

    /// Pick the correct tilled dirt texture based on the soil patch shape.
    /// Edges/corners appear where the soil borders non-soil tiles (grass, water, etc.),
    /// not based on neighbouring tilled status.
    private func tilledTextureName(at index: Int) -> String {
        let (col, row) = xy(index: index)

        // Check if neighbours are soil — edges go where soil meets non-soil
        let t = isSoil(col: col, row: row - 1)
        let r = isSoil(col: col + 1, row: row)
        let b = isSoil(col: col, row: row + 1)
        let l = isSoil(col: col - 1, row: row)

        if t && r && b && l {
            return Self.tilledFillVariants[index % Self.tilledFillVariants.count]
        }

        if !t && !l { return "tilled_edge_tl" }
        if !t && !r { return "tilled_edge_tr" }
        if !b && !l { return "tilled_edge_bl" }
        if !b && !r { return "tilled_edge_br" }

        if !t { return "tilled_edge_t" }
        if !r { return "tilled_edge_r" }
        if !b { return "tilled_edge_b" }
        if !l { return "tilled_edge_l" }

        return "tilled_fill_0"
    }

    /// Rebuild tilled dirt overlays for all tilled tiles (and their neighbours).
    private func refreshTilledVisuals() {
        // Remove all existing tilled overlays and rebuild
        for (_, node) in tilledNodesByIndex {
            node.removeFromParent()
        }
        tilledNodesByIndex.removeAll()

        for index in tilledIndices {
            let texName = tilledTextureName(at: index)
            let tex = SKTexture(imageNamed: texName)
            tex.filteringMode = .nearest

            let (x, y) = xy(index: index)
            let pos = positionFor(x: x, y: y)

            let node = SKSpriteNode(texture: tex)
            node.size = CGSize(width: tileSize, height: tileSize)
            node.position = pos
            node.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            node.zPosition = 0.75  // above soil (0.5), below plants (2)

            tilledLayer.addChild(node)
            tilledNodesByIndex[index] = node
        }
    }

    func handlePlant(at index: Int) {
        // Only plant on tilled soil
        guard baseTiles[index] == .soil, tilledIndices.contains(index) else { return }

        // If already planted, do nothing (tap plant node to harvest later)
        guard plantsByIndex[index] == nil else { return }

        // Plant whatever seed is currently selected
        let seedId = PlantCatalog.type(for: selectedSeedId) != nil ? selectedSeedId : PlantCatalog.strawberry.id
        let newPlant = PlantInstance(plantTypeId: seedId, name: seedId, plantedAt: Date())
        plantsByIndex[index] = newPlant

        // Create initial stage immediately
        refreshPlantVisuals()
        pushWidgetSnapshot()
        print("🌱 Planted strawberry at \(index)")
    }

    func handleHarvest(at index: Int) {
        guard let plant = plantsByIndex[index],
              let type = PlantCatalog.type(for: plant.plantTypeId)
        else { return }

        // Increment inventory (local + AppStore)
        inventory[type.harvestItemId, default: 0] += 1
        appStore?.addItem(type.harvestItemId)

        // Remove plant
        plantsByIndex[index] = nil
        refreshPlantVisuals()

        pushWidgetSnapshot()
        print("✅ Harvested \(type.harvestItemId). Inventory now: \(inventory)")
    }

    func handleGiftClaim(at index: Int) {
        guard let gift = giftsByIndex[index] else { return }

        // 🎁 reward — add bouquet to inventory
        let rewardId = GiftCatalog.bouquetRewardItemId
        inventory[rewardId, default: 0] += GiftCatalog.bouquetRewardCount
        appStore?.addItem(rewardId, count: GiftCatalog.bouquetRewardCount)

        // Mark claimed in AppStore
        appStore?.claimGift(giftId: gift.giftId)

        // 💫 sparkle pop animation
        if let node = giftNodesByIndex[index] {
            // Sparkle burst
            let sparkleCount = 6
            for i in 0..<sparkleCount {
                let spark = SKSpriteNode(color: .white, size: CGSize(width: 3, height: 3))
                spark.position = node.position
                spark.zPosition = 10
                giftLayer.addChild(spark)

                let angle = CGFloat(i) * (.pi * 2 / CGFloat(sparkleCount))
                let dist: CGFloat = 18
                let dx = cos(angle) * dist
                let dy = sin(angle) * dist

                let move = SKAction.moveBy(x: dx, y: dy, duration: 0.35)
                move.timingMode = .easeOut
                let fade = SKAction.fadeOut(withDuration: 0.35)
                let group = SKAction.group([move, fade])
                spark.run(.sequence([group, .removeFromParent()]))
            }

            // Pop the gift node
            let scaleUp = SKAction.scale(to: 1.4, duration: 0.1)
            let fade = SKAction.fadeOut(withDuration: 0.2)
            let group = SKAction.group([scaleUp, fade])
            let remove = SKAction.removeFromParent()
            node.run(.sequence([group, remove]))
        }

        // Remove from scene state
        giftsByIndex[index] = nil
        giftNodesByIndex[index] = nil

        // Notify SwiftUI for toast
        onGiftClaimed?(gift)

        pushWidgetSnapshot()
        print("💝 Gift claimed! Message: \(gift.message ?? "none")")
    }

    // MARK: - Widget Snapshot

    private func pushWidgetSnapshot() {
        GardenRenderer.writeSnapshot(
            baseTiles: baseTiles,
            plantsByIndex: plantsByIndex,
            giftsByIndex: giftsByIndex,
            characterIndex: characterIndex,
            partnerIndex: partnerIndex,
            hasGift: !giftsByIndex.isEmpty
        )
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Gift Spawning

    /// Spawn a gift on the garden grid. Used by the gifting flow.
    func spawnGift(_ gift: GiftInstance) {
        let index = gift.tileIndex ?? defaultGiftIndex
        var placed = gift
        placed.tileIndex = index

        giftsByIndex[index] = placed
        refreshGiftVisuals()
        pushWidgetSnapshot()
        print("🎁 Gift spawned at tile \(index)")
    }

    func spawnTestGift() {
        let gift = GiftInstance(
            giftId: UUID().uuidString,
            fromUserId: "partner",
            type: "bouquet",
            message: "for you \u{1F490}",
            wrappingStyle: "pink",
            createdAt: Date(),
            claimedAt: nil,
            tileIndex: defaultGiftIndex
        )

        spawnGift(gift)
        appStore?.receiveGift(gift)
        print("\u{1F381} Spawned test gift")
    }

    // MARK: - Helpers

    private func positionFor(x: Int, y: Int) -> CGPoint {
        let totalWidth  = CGFloat(gridWidth) * tileSize
        let totalHeight = CGFloat(gridHeight) * tileSize

        let originX = frame.midX - totalWidth / 2
        let originY = frame.midY + totalHeight / 2

        let px = originX + CGFloat(x) * tileSize + tileSize / 2
        let py = originY - CGFloat(y) * tileSize - tileSize / 2

        return CGPoint(x: px, y: py)
    }

    private func textureName(for tile: BaseTile) -> String {
        switch tile {
        case .water:       return "tile_water_0"
        case .grass:       return "tile_grass_0"
        case .soil:        return "tile_soil_0"
        case .bush:        return "tile_bush_0"
        case .flowerDecor: return "decor_flower_0"
        case .stone:       return "tile_stone_0"
        case .well:        return "tile_well_0"
        case .edgeFoliage: return "decor_edge_0"
        }
    }

    private func idx(x: Int, y: Int) -> Int {
        y * gridWidth + x
    }

    private func xy(index: Int) -> (x: Int, y: Int) {
        (index % gridWidth, index / gridWidth)
    }
}
