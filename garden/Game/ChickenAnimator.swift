//
//  ChickenAnimator.swift
//  garden
//
//  Manages chicken sprite animation and random wandering AI.
//  Uses only two animation sets from the default chicken spritesheet:
//    • Heart: idle with a heart floating above (8 frames)
//    • Hop:   bouncing walk cycle (8 frames)
//

import SpriteKit

/// Manages a single animated chicken that wanders around the garden.
final class ChickenAnimator {

    // MARK: - Public

    let sprite: SKSpriteNode

    /// Current tile position (col, row).
    private(set) var tileCol: Int
    private(set) var tileRow: Int

    /// Whether the chicken is currently moving.
    private(set) var isMoving = false

    // MARK: - Textures

    private var heartTextures: [SKTexture] = []   // idle_down + idle_down_b
    private var hopTextures:   [SKTexture] = []   // walk_down + walk_down_b

    private static let animKey   = "chickenAnim"
    private static let wanderKey = "chickenWander"

    // MARK: - Callbacks

    /// Return true if the chicken can step onto (col, row).
    var canPass: ((_ col: Int, _ row: Int) -> Bool)?

    /// Convert (col, row) → scene position.
    var positionForTile: ((_ col: Int, _ row: Int) -> CGPoint)?

    // MARK: - Init

    /// Normalized rect for the bottom-right 16×16 quadrant of a 32×32 spritesheet.
    /// SpriteKit texture coords have (0,0) at bottom-left of the image.
    private static let subRect = CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5)

    init(col: Int, row: Int, zPosition: CGFloat = 2.5) {
        self.tileCol = col
        self.tileRow = row

        let sheet = SKTexture(imageNamed: "chicken_white_idle_down_0")
        sheet.filteringMode = .nearest
        let tex = SKTexture(rect: Self.subRect, in: sheet)
        tex.filteringMode = .nearest

        let node = SKSpriteNode(texture: tex)
        node.size = GardenGrid.spriteSize(pixelWidth: 16, pixelHeight: 16)
        node.zPosition = zPosition
        node.name = "chicken"
        self.sprite = node

        loadTextures()
    }

    // MARK: - Texture Loading

    private func loadTextures() {
        let p = "chicken_white"

        // Heart animation: 6 frames with consistent chicken positioning
        heartTextures = loadFrames(names: [
            "\(p)_idle_down_0", "\(p)_idle_down_1",
            "\(p)_idle_down_b_0", "\(p)_idle_down_b_1",
            "\(p)_idle_down_b_2", "\(p)_idle_down_b_3"
        ])

        // Hop animation: 6 frames with consistent chicken positioning
        hopTextures = loadFrames(names: [
            "\(p)_walk_down_0", "\(p)_walk_down_1",
            "\(p)_walk_down_2", "\(p)_walk_down_b_0",
            "\(p)_walk_down_b_1", "\(p)_walk_down_b_2"
        ])
    }

    private func loadFrames(names: [String]) -> [SKTexture] {
        names.map { name in
            let sheet = SKTexture(imageNamed: name)
            sheet.filteringMode = .nearest
            let t = SKTexture(rect: Self.subRect, in: sheet)
            t.filteringMode = .nearest
            return t
        }
    }

    // MARK: - Animation

    /// Play the heart / idle animation (looping).
    func playHeart() {
        guard !heartTextures.isEmpty else { return }
        sprite.removeAction(forKey: Self.animKey)
        let anim = SKAction.animate(with: heartTextures, timePerFrame: 0.15)
        sprite.run(.repeatForever(anim), withKey: Self.animKey)
    }

    /// Play the hop / jump animation (looping).
    func playHop() {
        guard !hopTextures.isEmpty else { return }
        sprite.removeAction(forKey: Self.animKey)
        let anim = SKAction.animate(with: hopTextures, timePerFrame: 0.1)
        sprite.run(.repeatForever(anim), withKey: Self.animKey)
    }

    // MARK: - Wandering AI

    /// Start the chicken's autonomous wandering behaviour.
    func startWandering() {
        scheduleNextAction()
    }

    /// Stop wandering.
    func stopWandering() {
        sprite.removeAction(forKey: Self.wanderKey)
    }

    private func scheduleNextAction() {
        // Random delay between 2 and 6 seconds
        let delay = Double.random(in: 2.0...6.0)
        let wait = SKAction.wait(forDuration: delay)
        let act = SKAction.run { [weak self] in
            self?.doRandomAction()
        }
        sprite.run(.sequence([wait, act]), withKey: Self.wanderKey)
    }

    private func doRandomAction() {
        let roll = Int.random(in: 0..<10)
        if roll < 4 {
            // 40% — show heart once, then resume idle
            playHeartOnce { [weak self] in
                self?.playHop()
                self?.scheduleNextAction()
            }
        } else {
            // 60% — hop to a random adjacent tile
            hopToRandomNeighbour { [weak self] in
                self?.playHeart()
                self?.scheduleNextAction()
            }
        }
    }

    /// Play the heart animation once through, then call completion.
    private func playHeartOnce(completion: @escaping () -> Void) {
        guard !heartTextures.isEmpty else { completion(); return }
        sprite.removeAction(forKey: Self.animKey)
        let anim = SKAction.animate(with: heartTextures, timePerFrame: 0.15)
        let done = SKAction.run { completion() }
        sprite.run(.sequence([anim, done]), withKey: Self.animKey)
    }

    private func hopToRandomNeighbour(completion: @escaping () -> Void) {
        guard let canPass = canPass, let posFor = positionForTile else {
            completion()
            return
        }

        let offsets: [(dx: Int, dy: Int)] = [
            (0, -1), (0, 1), (-1, 0), (1, 0)
        ]

        let valid = offsets.filter { canPass(tileCol + $0.dx, tileRow + $0.dy) }
        guard let pick = valid.randomElement() else {
            completion()
            return
        }

        let newCol = tileCol + pick.dx
        let newRow = tileRow + pick.dy
        let target = posFor(newCol, newRow)

        // Flip sprite horizontally when moving left
        if pick.dx < 0 {
            sprite.xScale = -abs(sprite.xScale)
        } else if pick.dx > 0 {
            sprite.xScale = abs(sprite.xScale)
        }

        isMoving = true
        playHop()

        let move = SKAction.move(to: target, duration: 0.4)
        move.timingMode = .easeInEaseOut

        sprite.run(move) { [weak self] in
            self?.tileCol = newCol
            self?.tileRow = newRow
            self?.isMoving = false
            completion()
        }
    }
}
