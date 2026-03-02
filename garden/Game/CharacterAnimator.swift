//
//  CharacterAnimator.swift
//  garden
//
//  Manages sprite animation states for player and partner characters.
//  Frames are 48×48 source pixels rendered at tileSize to fit the grid.
//

import SpriteKit

/// Possible facing directions.
enum CharDirection: String {
    case down, up, left, right
}

/// Possible animation actions.
enum CharAction: String {
    case idle, walk, plant, water
}

/// Manages character animation on an SKSpriteNode.
final class CharacterAnimator {

    // MARK: - Character Variant

    /// Defines which sprite set to use.
    enum Variant {
        /// Player character — uses "char_walk_*", "char_axe_*", "char_water_*" frames.
        case player
        /// Partner character — uses "char_v{n}_walk_*" frames (walk/idle only).
        case partner(Int)
    }

    // MARK: - Public State

    private(set) var direction: CharDirection = .down
    private(set) var action: CharAction = .idle

    /// The sprite node this animator drives.
    let sprite: SKSpriteNode

    /// The variant this animator was configured for.
    let variant: Variant

    // MARK: - Texture Cache

    /// Pre-loaded texture arrays keyed by "\(action)_\(direction)".
    private var textures: [String: [SKTexture]] = [:]

    /// Action key for the SKAction so we can stop/replace it.
    private static let animationKey = "charAnim"

    // MARK: - Init

    /// Create an animator that drives the given sprite node.
    init(sprite: SKSpriteNode, variant: Variant = .player) {
        self.sprite = sprite
        self.variant = variant
        loadTextures()
    }

    /// Create a fresh character sprite node sized to the tile grid.
    static func makeSprite(at position: CGPoint,
                           variant: Variant = .player,
                           zPosition: CGFloat = 3,
                           name: String = "character") -> SKSpriteNode {
        let firstName: String
        switch variant {
        case .player:         firstName = "char_walk_down_0"
        case .partner(let v): firstName = "char_v\(v)_walk_down_0"
        }
        let tex = SKTexture(imageNamed: firstName)
        tex.filteringMode = .nearest
        let node = SKSpriteNode(texture: tex)
        // Characters are 48×48 source on 16×16 tiles = 3× ratio
        let sz = GardenGrid.tileSize * 2.5
        node.size = CGSize(width: sz, height: sz)
        node.position = position
        node.zPosition = zPosition
        node.name = name
        return node
    }

    // MARK: - Texture Loading

    private func loadTextures() {
        switch variant {
        case .player:         loadPlayerTextures()
        case .partner(let v): loadPartnerTextures(variantIndex: v)
        }
    }

    private func loadPlayerTextures() {
        // Walk: 4 frames per direction
        for dir in ["down", "up", "left", "right"] {
            let key = "walk_\(dir)"
            textures[key] = (0..<4).map { frame in
                let t = SKTexture(imageNamed: "char_walk_\(dir)_\(frame)")
                t.filteringMode = .nearest
                return t
            }
        }

        // Idle: derived from walk
        buildIdleFromWalk()

        // Plant (hoe): 4 frames per direction (a0, a1, b0, b1)
        for dir in ["down", "up", "left", "right"] {
            let key = "plant_\(dir)"
            var frames: [SKTexture] = []
            for sub in ["a", "b"] {
                for f in 0..<2 {
                    let t = SKTexture(imageNamed: "char_axe_\(dir)_\(sub)_\(f)")
                    t.filteringMode = .nearest
                    frames.append(t)
                }
            }
            textures[key] = frames
        }

        // Water: 4 frames per direction (a0, a1, b0, b1)
        for dir in ["down", "up", "left", "right"] {
            let key = "water_\(dir)"
            var frames: [SKTexture] = []
            for sub in ["a", "b"] {
                for f in 0..<2 {
                    let t = SKTexture(imageNamed: "char_water_\(dir)_\(sub)_\(f)")
                    t.filteringMode = .nearest
                    frames.append(t)
                }
            }
            textures[key] = frames
        }
    }

    private func loadPartnerTextures(variantIndex v: Int) {
        // Walk: 4 frames per direction from premium spritesheet
        for dir in ["down", "up", "left", "right"] {
            let key = "walk_\(dir)"
            textures[key] = (0..<4).map { frame in
                let t = SKTexture(imageNamed: "char_v\(v)_walk_\(dir)_\(frame)")
                t.filteringMode = .nearest
                return t
            }
        }

        // Idle: derived from walk
        buildIdleFromWalk()
    }

    private func buildIdleFromWalk() {
        for dir in ["down", "up", "left", "right"] {
            let key = "idle_\(dir)"
            let walkKey = "walk_\(dir)"
            if let walk = textures[walkKey], walk.count >= 2 {
                textures[key] = [walk[0], walk[1]]
            }
        }
    }

    // MARK: - Animation Control

    /// Play idle animation facing the current direction.
    func playIdle() {
        action = .idle
        let key = "idle_\(direction.rawValue)"
        loop(key: key, timePerFrame: 0.5)
    }

    /// Play walk animation in the given direction.
    func playWalk(direction dir: CharDirection) {
        direction = dir
        action = .walk
        let key = "walk_\(dir.rawValue)"
        loop(key: key, timePerFrame: 0.15)
    }

    /// Play a one-shot plant (hoe) action, then return to idle.
    func playPlant(direction dir: CharDirection, completion: (() -> Void)? = nil) {
        direction = dir
        action = .plant
        let key = "plant_\(dir.rawValue)"
        playOnce(key: key, timePerFrame: 0.12, completion: completion)
    }

    /// Play a one-shot water action, then return to idle.
    func playWater(direction dir: CharDirection, completion: (() -> Void)? = nil) {
        direction = dir
        action = .water
        let key = "water_\(dir.rawValue)"
        playOnce(key: key, timePerFrame: 0.12, completion: completion)
    }

    /// Set direction without changing animation (useful for facing after walk).
    func face(_ dir: CharDirection) {
        direction = dir
        if action == .idle {
            playIdle()
        }
    }

    // MARK: - Private Helpers

    private func loop(key: String, timePerFrame: TimeInterval) {
        guard let frames = textures[key], !frames.isEmpty else { return }
        sprite.removeAction(forKey: Self.animationKey)
        let anim = SKAction.animate(with: frames, timePerFrame: timePerFrame)
        sprite.run(.repeatForever(anim), withKey: Self.animationKey)
    }

    private func playOnce(key: String, timePerFrame: TimeInterval, completion: (() -> Void)?) {
        guard let frames = textures[key], !frames.isEmpty else {
            completion?()
            return
        }
        sprite.removeAction(forKey: Self.animationKey)
        let anim = SKAction.animate(with: frames, timePerFrame: timePerFrame)
        let done = SKAction.run { [weak self] in
            self?.action = .idle
            self?.playIdle()
            completion?()
        }
        sprite.run(.sequence([anim, done]), withKey: Self.animationKey)
    }

    /// Determine direction from source position toward target position.
    static func direction(from src: CGPoint, to dst: CGPoint) -> CharDirection {
        let dx = dst.x - src.x
        let dy = dst.y - src.y
        if abs(dx) > abs(dy) {
            return dx > 0 ? .right : .left
        } else {
            return dy > 0 ? .up : .down
        }
    }
}
