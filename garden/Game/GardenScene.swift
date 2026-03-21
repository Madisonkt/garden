//
//  GardenScene.swift
//  garden
//
//  Starter SpriteKit scene for cozy couples garden
//

import SpriteKit
import WidgetKit

final class GardenScene: SKScene {

    enum TutorialPhase {
        case reveal
        case planting
        case growth
        case harvest
    }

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
    var onTutorialPlantPlaced: (() -> Void)?
    var onTutorialPlantReady: (() -> Void)?
    var onTutorialHarvested: (() -> Void)?
    var onHarvestedItem: ((String, Int) -> Void)?
    /// Callback when tapping a still-growing plant (passes plantTypeId, plantedAt).
    var onPlantTapped: ((String, Date) -> Void)?

    private var baseTiles: [BaseTile] = []
    private var characterIndex: Int = 0
    private var partnerIndex: Int = 0
    private var hasMovedToView = false

    // MARK: - Onboarding Mode

    private let tutorialPlotIndex = 6 * GardenGrid.width + 7
    private var isOnboardingMode = false
    private var tutorialPhase: TutorialPhase = .reveal
    private var tutorialPlantReadyNotified = false
    private var growthAcceleration: Double = 1.0

    // MARK: - Character Animation

    private var playerAnimator: CharacterAnimator?
    private var partnerAnimator: CharacterAnimator?
    /// True while the character is walking to a tile (blocks new actions).
    private var isMoving = false

    // MARK: - Chickens

    private var chickens: [ChickenAnimator] = []



    // MARK: - Planting & Inventory

    /// The seed type currently selected by the player (set from SwiftUI).
    private var selectedSeedId: String = PlantDef.tomato.rawValue

    /// Active plants keyed by tile index (new rendering engine).
    private var plants: [Int: Plant] = [:]
    private var inventory: [String: Int] = [:]

    private var lastUpdateTime: TimeInterval = 0
    private var hasInitializedScene = false

    // MARK: - Gifts (MVP)

    private var giftsByIndex: [Int: GiftInstance] = [:]
    private var giftNodesByIndex: [Int: SKSpriteNode] = [:]

    /// Default spawn location (row 2, col 7).
    private let defaultGiftIndex = 2 * GardenGrid.width + 8

    // MARK: - Camera / Zoom

    private let cameraNode = SKCameraNode()
    private var cameraScale: CGFloat = 1.0
    private let minCameraScale: CGFloat = 0.5   // 2× zoom in
    private let maxCameraScale: CGFloat = 1.5   // zoom out to 1.5×
    private var pinchStartScale: CGFloat = 1.0

    // MARK: - Node Layers

    private let tileLayer      = SKNode()

    private let plantLayer     = SKNode()
    private let characterLayer = SKNode()
    private let giftLayer      = SKNode()

    // MARK: - Scene Lifecycle

    override func didMove(to view: SKView) {
        hasMovedToView = true
        // Deep forest green background – Cats & Soup style forest clearing
        backgroundColor = UIColor(red: 30/255, green: 65/255, blue: 14/255, alpha: 1)
        view.shouldCullNonVisibleNodes = true

        guard !hasInitializedScene else {
            if !isOnboardingMode {
                refreshGiftVisuals()
            }
            return
        }

        if tileLayer.parent !== self {
            tileLayer.removeFromParent()
            addChild(tileLayer)
        }
        if plantLayer.parent !== self {
            plantLayer.removeFromParent()
            addChild(plantLayer)
        }
        if characterLayer.parent !== self {
            characterLayer.removeFromParent()
            addChild(characterLayer)
        }
        if giftLayer.parent !== self {
            giftLayer.removeFromParent()
            addChild(giftLayer)
        }

        hasInitializedScene = true

        // Camera
        if cameraNode.parent == nil {
            addChild(cameraNode)
        }
        camera = cameraNode
        cameraNode.position = CGPoint(x: frame.midX, y: frame.midY)
        cameraNode.setScale(cameraScale)

        // Gestures
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        view.addGestureRecognizer(pinch)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.minimumNumberOfTouches = 1
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.require(toFail: pan)
        view.addGestureRecognizer(tap)

        loadStarterLayout()
        buildGarden()
        if !isOnboardingMode {
            buildChickens()
            restorePlantsFromState()
            spawnTestGift()
            refreshGiftVisuals()
        }

        pushWidgetSnapshot()   // initial snapshot
    }

    func configureOnboarding(for step: AppStore.OnboardingStep) {
        isOnboardingMode = true
        selectedSeedId = PlantDef.tulip.rawValue

        switch step {
        case .firstPlotReveal:
            tutorialPhase = .reveal
            growthAcceleration = 1.0
            tutorialPlantReadyNotified = false
        case .guidedPlanting:
            tutorialPhase = .planting
            growthAcceleration = 1.0
            tutorialPlantReadyNotified = false
        case .acceleratedGrowth:
            tutorialPhase = .growth
            growthAcceleration = 12.0
            tutorialPlantReadyNotified = false
        case .harvestTutorial:
            tutorialPhase = .harvest
            growthAcceleration = 12.0
        default:
            growthAcceleration = 1.0
            tutorialPlantReadyNotified = false
        }

        guard hasMovedToView else { return }

        if baseTiles.isEmpty || baseTiles[tutorialPlotIndex] != .soil {
            loadStarterLayout()
            buildGarden()
            refreshGiftVisuals()
        }

    }

    override func willMove(from view: SKView) {
        super.willMove(from: view)
        hasInitializedScene = false
    }

    // MARK: - Pinch to Zoom

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .began:
            pinchStartScale = cameraScale
        case .changed:
            // Pinch out (scale > 1) → zoom in → smaller camera scale
            let newScale = (pinchStartScale / gesture.scale)
                .clamped(to: minCameraScale...maxCameraScale)
            cameraScale = newScale
            cameraNode.setScale(cameraScale)
            clampCameraPosition()
        default:
            break
        }
    }

    // MARK: - Pan to Scroll

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let view = self.view else { return }

        let translation = gesture.translation(in: view)
        // Convert screen-space drag to scene-space (invert Y, scale by camera zoom)
        cameraNode.position.x -= translation.x * cameraScale
        cameraNode.position.y += translation.y * cameraScale
        gesture.setTranslation(.zero, in: view)

        clampCameraPosition()
    }

    /// Keep the camera within the tile map bounds (with a small margin).
    private func clampCameraPosition() {
        let margin: CGFloat = tileSize * 2
        let mapWidth  = CGFloat(gridWidth)  * tileSize
        let mapHeight = CGFloat(gridHeight) * tileSize
        let mapMinX = frame.midX - mapWidth  / 2 - margin
        let mapMaxX = frame.midX + mapWidth  / 2 + margin
        let mapMinY = frame.midY - mapHeight / 2 - margin
        let mapMaxY = frame.midY + mapHeight / 2 + margin

        cameraNode.position.x = cameraNode.position.x.clamped(to: mapMinX...mapMaxX)
        cameraNode.position.y = cameraNode.position.y.clamped(to: mapMinY...mapMaxY)
    }

    // MARK: - Tap (replaces touchesEnded)

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended, let view = self.view else { return }

        let viewPoint = gesture.location(in: view)
        let location = convertPoint(fromView: viewPoint)
        let nodesHere = nodes(at: location)

        if !isOnboardingMode {
            for node in nodesHere {
                if let name = node.name, name.starts(with: "gift_"),
                   let index = Int(name.replacingOccurrences(of: "gift_", with: "")) {
                    handleGiftClaim(at: index)
                    return
                }
            }
        }

        for node in nodesHere {
            if let name = node.name, name.starts(with: "plant_"),
               let index = Int(name.replacingOccurrences(of: "plant_", with: "")) {
                handlePlantTap(index: index)
                return
            }
        }

        for node in nodesHere {
            if let name = node.name, name.starts(with: "tile_"),
               let index = Int(name.replacingOccurrences(of: "tile_", with: "")) {
                handleTileTap(index: index)
                return
            }
        }
    }

    // MARK: - Frame Update (Plant Growth)

    override func update(_ currentTime: TimeInterval) {
        super.update(currentTime)

        // Calculate delta time (guard against first-frame spike)
        let dt: TimeInterval
        if lastUpdateTime == 0 {
            dt = 0
        } else {
            dt = min(currentTime - lastUpdateTime, 0.5) * growthAcceleration
        }
        lastUpdateTime = currentTime

        // Tick every plant
        for (_, plant) in plants {
            plant.update(deltaTime: dt)
        }

        // Onboarding: check if tutorial plant is mature
        if isOnboardingMode,
           tutorialPhase == .growth,
           let plant = plants[tutorialPlotIndex],
           plant.isFullyGrown,
           !tutorialPlantReadyNotified {
            tutorialPlantReadyNotified = true
            onTutorialPlantReady?()
        }
    }

    // MARK: - Plant Restoration

    /// Restore Plant objects from the persisted GardenState on scene load.
    private func restorePlantsFromState() {
        let state = store.state
        for (index, instance) in state.plantsByIndex {
            guard let def = PlantDef.find(instance.plantTypeId) else { continue }
            let pos = positionFor(xy: index)
            let plant = Plant(type: def, tileIndex: index, position: pos, plantedAt: instance.plantedAt)
            plants[index] = plant
            plantLayer.addChild(plant.sprite)
        }
    }

    /// Place a new Plant into the scene and persistence layer.
    private func addPlant(_ def: PlantDef, at index: Int) {
        let pos = positionFor(xy: index)
        let plant = Plant(type: def, tileIndex: index, position: pos)
        plants[index] = plant
        plantLayer.addChild(plant.sprite)
    }

    /// Remove a plant from the scene.
    private func removePlant(at index: Int) {
        plants[index]?.sprite.removeFromParent()
        plants[index] = nil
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
        if isOnboardingMode {
            baseTiles = Self.onboardingLayout()
            characterIndex = idx(x: 6, y: 6)
            partnerIndex = idx(x: 8, y: 6)
            plants.values.forEach { $0.sprite.removeFromParent() }
            plants.removeAll()
            giftsByIndex = [:]
            inventory = [:]
            giftNodesByIndex.values.forEach { $0.removeFromParent() }
            giftNodesByIndex.removeAll()
            return
        }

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

    private static func onboardingLayout() -> [BaseTile] {
        var tiles = Array(repeating: BaseTile.water, count: GardenGrid.count)

        for row in 2...7 {
            for col in 4...10 {
                tiles[row * GardenGrid.width + col] = .grass
            }
        }

        tiles[6 * GardenGrid.width + 7] = .soil
        return tiles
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
                let col = x, row = y

                // Forest background – dark green base tile with subtle colour variation
                let forestBaseColors: [UIColor] = [
                    UIColor(red: 28/255, green: 62/255, blue: 12/255, alpha: 1),
                    UIColor(red: 32/255, green: 70/255, blue: 15/255, alpha: 1),
                    UIColor(red: 25/255, green: 57/255, blue: 11/255, alpha: 1),
                    UIColor(red: 30/255, green: 67/255, blue: 13/255, alpha: 1),
                ]
                let bgColorIdx = (col * 3 + row * 7) % forestBaseColors.count
                let bgTile = SKSpriteNode(color: forestBaseColors[bgColorIdx],
                                         size: CGSize(width: tileSize, height: tileSize))
                bgTile.position = pos
                bgTile.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                bgTile.zPosition = 0
                bgTile.name = "tile_\(index)"
                tileLayer.addChild(bgTile)

                // Tree canopy overlay – dense forest feel (≈70 % coverage)
                let treeHash = (col * 17 + row * 11 + (col + row) * 3) % 10
                if treeHash < 7 {
                    let treeTex = SKTexture(imageNamed: "tile_bush_0")
                    treeTex.filteringMode = .nearest
                    let treeSprite = SKSpriteNode(texture: treeTex)

                    let sizeMults: [CGFloat] = [0.90, 1.00, 0.85, 0.95, 1.05]
                    let sizeMult = sizeMults[treeHash % sizeMults.count]
                    treeSprite.size = CGSize(width: tileSize * sizeMult, height: tileSize * sizeMult)

                    let treeTints: [UIColor] = [
                        UIColor(red: 38/255, green: 88/255, blue: 18/255, alpha: 1),
                        UIColor(red: 45/255, green: 100/255, blue: 22/255, alpha: 1),
                        UIColor(red: 33/255, green: 78/255, blue: 15/255, alpha: 1),
                        UIColor(red: 42/255, green: 95/255, blue: 20/255, alpha: 1),
                    ]
                    treeSprite.color = treeTints[treeHash % treeTints.count]
                    treeSprite.colorBlendFactor = 0.55

                    treeSprite.position = pos
                    treeSprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                    treeSprite.zPosition = 0.2
                    tileLayer.addChild(treeSprite)
                }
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
                    let soilName = isOnboardingMode ? "soil_tile" : soilTextureName(at: index)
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
        characterLayer.removeAllChildren()

        // Player character — animated sprite sized to tile grid
        let (x1, y1) = xy(index: characterIndex)
        let pos1 = positionFor(x: x1, y: y1)
        let playerSprite = CharacterAnimator.makeSprite(at: pos1, variant: .player, name: "character")
        characterLayer.addChild(playerSprite)

        let animator = CharacterAnimator(sprite: playerSprite, variant: .player)
        animator.playIdle()
        playerAnimator = animator

        guard !isOnboardingMode else {
            partnerAnimator = nil
            return
        }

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

    // NOTE: Touch handling moved to UITapGestureRecognizer (handleTap) to
    // cleanly distinguish taps from pan/pinch gestures.

    private func handlePlantTap(index: Int) {
        if isOnboardingMode {
            guard index == tutorialPlotIndex,
                  tutorialPhase == .harvest
            else { return }
        }

        guard let plant = plants[index] else { return }

        if plant.isFullyGrown {
            handleHarvest(at: index)
        } else {
            onPlantTapped?(plant.type.rawValue, plant.plantedAt)
        }
    }

    private func handleTileTap(index: Int) {
        if isOnboardingMode {
            guard tutorialPhase == .planting, index == tutorialPlotIndex else { return }
        }

        let tile = baseTiles[index]

        switch tile {
        case .soil:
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
        if isOnboardingMode {
            selectedSeedId = PlantDef.tulip.rawValue
            return
        }
        selectedSeedId = id
    }

    // MARK: - Gameplay Hooks

    func handlePlant(at index: Int) {
        if isOnboardingMode {
            guard tutorialPhase == .planting, index == tutorialPlotIndex else { return }
        }

        guard baseTiles[index] == .soil else { return }

        // If already planted, do nothing
        guard plants[index] == nil else { return }

        // Resolve plant def from selected seed
        let def: PlantDef
        if isOnboardingMode {
            def = .tulip
        } else {
            def = PlantDef.find(selectedSeedId) ?? .tomato
        }

        addPlant(def, at: index)

        // Persist
        if let plant = plants[index] {
            store.plant(plant.toInstance(), at: index)
        }
        pushWidgetSnapshot()

        if isOnboardingMode {
            onTutorialPlantPlaced?()
        }

        print("🌱 Planted \(def.rawValue) at \(index)")
    }

    func handleHarvest(at index: Int) {
        if isOnboardingMode {
            guard tutorialPhase == .harvest, index == tutorialPlotIndex else { return }
        }

        guard let plant = plants[index] else { return }

        // Increment inventory (local + AppStore)
        let harvestId = plant.type.harvestItemId
        inventory[harvestId, default: 0] += 1
        appStore?.addItem(harvestId)
        onHarvestedItem?(harvestId, 1)

        // Remove plant
        removePlant(at: index)
        store.removePlant(at: index)

        if isOnboardingMode {
            onTutorialHarvested?()
        }

        pushWidgetSnapshot()
        print("✅ Harvested \(harvestId). Inventory now: \(inventory)")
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
        // Convert Plant objects to PlantInstance for the renderer
        var instancesByIndex: [Int: PlantInstance] = [:]
        for (index, plant) in plants {
            instancesByIndex[index] = plant.toInstance()
        }
        GardenRenderer.writeSnapshot(
            baseTiles: baseTiles,
            plantsByIndex: instancesByIndex,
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

// MARK: - Comparable Clamping

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
