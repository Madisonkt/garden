---
name: spritekit-game-dev
description: Use this skill whenever building a 2D game or interactive experience with Apple's SpriteKit framework in Swift. Triggers include any mention of SpriteKit, SKScene, SKNode, SKSpriteNode, SKAction, game scenes, 2D game development for iOS/macOS/tvOS, physics-based games, sprite animations, texture atlases, particle effects, tile maps, or game controller input. Also use when the user asks to build a game using Swift for Apple platforms, mentions GameplayKit integration (entities, components, state machines, pathfinding), or needs help with collision detection, physics bodies, or the SpriteKit rendering loop. Use this skill even if the user just says "make a game" or "build a game" in the context of an iOS/macOS project. This skill covers project setup, architecture, all node types, physics, actions, animations, camera, particles, performance optimization, SwiftUI integration, and GameplayKit patterns.
---

# SpriteKit Game Development

A comprehensive guide for building 2D games with Apple's SpriteKit framework in Swift.

## Table of Contents

1. [Project Setup](#1-project-setup)
2. [Architecture & Scene Lifecycle](#2-architecture--scene-lifecycle)
3. [Node Hierarchy & Types](#3-node-hierarchy--types)
4. [Sprites & Textures](#4-sprites--textures)
5. [Actions & Animation](#5-actions--animation)
6. [Physics & Collision Detection](#6-physics--collision-detection)
7. [Camera](#7-camera)
8. [Particles](#8-particles)
9. [Touch/Input Handling](#9-touchinput-handling)
10. [GameplayKit Integration](#10-gameplaykit-integration)
11. [SwiftUI Integration](#11-swiftui-integration)
12. [Performance & Best Practices](#12-performance--best-practices)
13. [Common Patterns & Recipes](#13-common-patterns--recipes)
14. [Common Pitfalls](#14-common-pitfalls)

---

## 1. Project Setup

### Xcode Template (UIKit-based)
Use `File > New > Project > Game` template, select **SpriteKit** as Game Technology. This gives you:
- `GameViewController.swift` — hosts the `SKView`
- `GameScene.swift` — your main `SKScene` subclass
- `GameScene.sks` — visual scene editor file (optional, can delete if building programmatically)
- `Actions.sks` — action editor file (optional, can delete)

### Programmatic Setup (recommended for Claude Code)
Delete `.sks` files and build scenes in code. This is cleaner for version control and AI-assisted development.

```swift
// GameViewController.swift
import UIKit
import SpriteKit

class GameViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        guard let skView = view as? SKView else { return }

        let scene = GameScene(size: skView.bounds.size)
        scene.scaleMode = .aspectFill

        skView.presentScene(scene)
        skView.ignoresSiblingOrder = true // IMPORTANT for performance
        skView.showsFPS = true           // Debug only
        skView.showsNodeCount = true     // Debug only
        skView.showsPhysics = true       // Debug only — shows physics body outlines
    }

    override var prefersStatusBarHidden: Bool { true }
}
```

### Scale Modes
- `.aspectFill` — scales scene to fill view, may crop edges. **Best default for games.**
- `.aspectFit` — scales to fit, may letterbox.
- `.resizeFill` — stretches to fill (distorts).
- `.fill` — scene size matches view size exactly.

---

## 2. Architecture & Scene Lifecycle

### The Rendering Loop (per frame)

```
1. scene.update(_:)                    <- Your game logic here (delta time)
2. SKActions are evaluated
3. scene.didEvaluateActions()          <- Post-action logic
4. Physics simulation runs
5. scene.didSimulatePhysics()          <- Post-physics adjustments
6. Constraints are applied
7. scene.didApplyConstraints()         <- Post-constraint logic
8. scene.didFinishUpdate()             <- Final pre-render hook
9. Scene is rendered
```

### Scene Template

```swift
import SpriteKit

class GameScene: SKScene {

    var lastUpdateTime: TimeInterval = 0

    override func didMove(to view: SKView) {
        // Called when scene is presented — set up your scene here
        backgroundColor = .black
        physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)
        physicsWorld.contactDelegate = self
    }

    override func update(_ currentTime: TimeInterval) {
        // Called every frame — calculate delta time
        let deltaTime = lastUpdateTime == 0 ? 0 : currentTime - lastUpdateTime
        lastUpdateTime = currentTime

        // Update game entities here
    }

    override func willMove(from view: SKView) {
        // Cleanup when scene is removed
    }
}
```

### Scene Transitions

```swift
let newScene = MenuScene(size: size)
newScene.scaleMode = scaleMode
let transition = SKTransition.fade(withDuration: 0.5)
view?.presentScene(newScene, transition: transition)
```

Available transitions: `.crossFade`, `.fade`, `.flipHorizontal`, `.doorway`, `.push(with:duration:)`, `.reveal(with:duration:)`, `.moveIn(with:duration:)`, etc.

### Multi-Scene Architecture
Separate concerns into distinct scene classes:
- `MenuScene` — main menu
- `GameScene` — core gameplay
- `GameOverScene` — results/retry
- `LevelSelectScene` — level picker

---

## 3. Node Hierarchy & Types

### Coordinate System
- **Origin (0,0) is bottom-left** (unlike UIKit's top-left)
- Y increases upward
- Node positions are relative to their **parent node**

### Key Node Properties (all nodes inherit from SKNode)
```swift
node.position = CGPoint(x: 100, y: 200)  // Position relative to parent
node.zPosition = 1                         // Draw order (higher = on top)
node.zRotation = .pi / 4                   // Rotation in radians
node.xScale = 1.0                          // Horizontal scale
node.yScale = 1.0                          // Vertical scale
node.alpha = 1.0                           // Opacity 0-1
node.isHidden = false                      // Visibility
node.name = "player"                       // String identifier for lookup
node.isPaused = false                      // Pause actions/physics
```

### Node Types Reference

| Class | Purpose |
|-------|---------|
| `SKNode` | Invisible container, grouping, layers |
| `SKSpriteNode` | Image/color rectangle — **the workhorse** |
| `SKShapeNode` | Vector shapes (circles, rects, paths) |
| `SKLabelNode` | Text rendering |
| `SKEmitterNode` | Particle effects (fire, smoke, sparks) |
| `SKCameraNode` | Viewport control |
| `SKTileMapNode` | 2D tile grids |
| `SKVideoNode` | Video playback |
| `SKLightNode` | 2D lighting & shadows |
| `SKCropNode` | Masks child rendering |
| `SKEffectNode` | Core Image filters on children |
| `SK3DNode` | Embed SceneKit 3D content |
| `SKReferenceNode` | Load node from .sks file |
| `SKAudioNode` | Positional audio |
| `SKFieldNode` | Physics field effects (gravity, drag, etc.) |

### Node Tree Operations
```swift
parent.addChild(child)
parent.insertChild(child, at: 0)
child.removeFromParent()
parent.removeAllChildren()
parent.childNode(withName: "player")        // Direct child lookup
parent.enumerateChildNodes(withName: "enemy*") { node, stop in
    // Wildcards: * (any chars), ? (single char), // (recursive search)
}
parent["//enemy*"]  // Subscript syntax for search
```

### Layer Organization Pattern
```swift
// Use invisible SKNodes as layers
let backgroundLayer = SKNode()
backgroundLayer.zPosition = 0
addChild(backgroundLayer)

let gameLayer = SKNode()
gameLayer.zPosition = 10
addChild(gameLayer)

let hudLayer = SKNode()
hudLayer.zPosition = 100
addChild(hudLayer)
```

---

## 4. Sprites & Textures

### Creating Sprites
```swift
// From image in asset catalog
let sprite = SKSpriteNode(imageNamed: "hero")

// From texture
let texture = SKTexture(imageNamed: "hero")
let sprite = SKSpriteNode(texture: texture)

// Colored rectangle (placeholder / debug)
let box = SKSpriteNode(color: .red, size: CGSize(width: 50, height: 50))

// With explicit size
let sprite = SKSpriteNode(texture: texture, size: CGSize(width: 64, height: 64))
```

### Anchor Points
Default anchor is `(0.5, 0.5)` — center of the sprite.
```swift
sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)  // Center (default)
sprite.anchorPoint = CGPoint(x: 0, y: 0)        // Bottom-left
sprite.anchorPoint = CGPoint(x: 0.5, y: 0)      // Bottom-center
```

### Texture Atlases
**Always use texture atlases** for performance. They batch draw calls and reduce memory.

1. Create a folder named `YourAtlas.atlas` (or use Xcode's asset catalog Sprite Atlas)
2. Put related images inside
3. Add the folder to your Xcode project

```swift
let atlas = SKTextureAtlas(named: "PlayerAnimations")
let texture = atlas.textureNamed("run_01")

// Preload for smooth playback
atlas.preload {
    // Textures ready to use
}

// Preload multiple atlases
SKTextureAtlas.preloadTextureAtlases([atlas1, atlas2]) {
    // All ready
}
```

### Texture Filtering
```swift
texture.filteringMode = .nearest  // Pixel-art (no smoothing) — use for retro games
texture.filteringMode = .linear   // Smooth (default) — use for HD art
```

---

## 5. Actions & Animation

SKAction is the animation system. Actions are **reusable** — create once, run on many nodes.

### Movement
```swift
let moveRight = SKAction.moveBy(x: 100, y: 0, duration: 1.0)
let moveTo = SKAction.move(to: CGPoint(x: 200, y: 300), duration: 1.0)
let follow = SKAction.follow(path, asOffset: true, orientToPath: true, duration: 3.0)
```

### Transform
```swift
let scale = SKAction.scale(to: 2.0, duration: 0.5)
let rotate = SKAction.rotate(byAngle: .pi * 2, duration: 1.0)
let fade = SKAction.fadeOut(withDuration: 0.3)
let resize = SKAction.resize(toWidth: 100, height: 100, duration: 0.5)
```

### Composing Actions
```swift
// Sequence — run one after another
let sequence = SKAction.sequence([moveRight, fade])

// Group — run simultaneously
let group = SKAction.group([moveRight, rotate])

// Repeat
let forever = SKAction.repeatForever(sequence)
let repeat3 = SKAction.repeat(sequence, count: 3)

// Delay
let wait = SKAction.wait(forDuration: 0.5)
let waitRandom = SKAction.wait(forDuration: 1.0, withRange: 0.5) // 0.75-1.25s

// Custom code block
let run = SKAction.run { [weak self] in
    self?.spawnEnemy()
}

// Remove from parent
let remove = SKAction.removeFromParent()
```

### Sprite Animation (Texture Cycling)
```swift
let atlas = SKTextureAtlas(named: "PlayerRun")
let frames: [SKTexture] = (1...8).map { atlas.textureNamed("run_\($0)") }

let animate = SKAction.animate(with: frames, timePerFrame: 0.1, resize: false, restore: true)
sprite.run(SKAction.repeatForever(animate), withKey: "runAnimation")

// Stop a specific animation by key
sprite.removeAction(forKey: "runAnimation")
```

### Timing Modes (Easing)
```swift
let action = SKAction.moveTo(x: 300, duration: 1.0)
action.timingMode = .easeInEaseOut  // Options: .linear, .easeIn, .easeOut, .easeInEaseOut
```

### Common Patterns
```swift
// Spawn enemies on a timer
let spawnSequence = SKAction.sequence([
    SKAction.run { [weak self] in self?.spawnEnemy() },
    SKAction.wait(forDuration: 2.0, withRange: 1.0)
])
run(SKAction.repeatForever(spawnSequence), withKey: "spawning")

// Flash/blink effect
let blink = SKAction.sequence([
    SKAction.fadeAlpha(to: 0.2, duration: 0.1),
    SKAction.fadeAlpha(to: 1.0, duration: 0.1)
])
sprite.run(SKAction.repeat(blink, count: 5))

// Shake effect
func shakeAction(duration: TimeInterval, amplitude: CGFloat) -> SKAction {
    let steps = Int(duration / 0.02)
    var actions: [SKAction] = []
    for _ in 0..<steps {
        let dx = CGFloat.random(in: -amplitude...amplitude)
        let dy = CGFloat.random(in: -amplitude...amplitude)
        actions.append(SKAction.moveBy(x: dx, y: dy, duration: 0.02))
    }
    actions.append(SKAction.move(to: .zero, duration: 0.02))
    return SKAction.sequence(actions)
}
```

---

## 6. Physics & Collision Detection

### Physics Bodies
```swift
// Rectangle
sprite.physicsBody = SKPhysicsBody(rectangleOf: sprite.size)

// Circle
sprite.physicsBody = SKPhysicsBody(circleOfRadius: 25)

// Texture-based (pixel-perfect — expensive, use sparingly)
sprite.physicsBody = SKPhysicsBody(texture: sprite.texture!, size: sprite.size)

// Edge loop (hollow boundary — static only)
physicsBody = SKPhysicsBody(edgeLoopFrom: frame)

// Polygon
let path = CGMutablePath()
path.addLines(between: [CGPoint(x: 0, y: 0), CGPoint(x: 50, y: 100), CGPoint(x: 100, y: 0)])
path.closeSubpath()
sprite.physicsBody = SKPhysicsBody(polygonFrom: path)
```

### Physics Body Properties
```swift
sprite.physicsBody?.isDynamic = true          // Affected by forces/gravity
sprite.physicsBody?.affectedByGravity = true
sprite.physicsBody?.allowsRotation = true
sprite.physicsBody?.mass = 1.0
sprite.physicsBody?.density = 1.0
sprite.physicsBody?.friction = 0.2
sprite.physicsBody?.restitution = 0.5         // Bounciness (0-1)
sprite.physicsBody?.linearDamping = 0.1       // Air resistance
sprite.physicsBody?.angularDamping = 0.1
sprite.physicsBody?.velocity = CGVector(dx: 100, dy: 0)
sprite.physicsBody?.angularVelocity = 1.0
```

### Category Bit Masks — CRITICAL CONCEPT

Define categories as powers of 2 using bit shifts:

```swift
struct PhysicsCategory {
    static let none:       UInt32 = 0
    static let player:     UInt32 = 0x1 << 0  // 1
    static let enemy:      UInt32 = 0x1 << 1  // 2
    static let projectile: UInt32 = 0x1 << 2  // 4
    static let wall:       UInt32 = 0x1 << 3  // 8
    static let powerUp:    UInt32 = 0x1 << 4  // 16
    static let all:        UInt32 = UInt32.max
}
```

Three bit masks per body:
```swift
// categoryBitMask — "What am I?"
player.physicsBody?.categoryBitMask = PhysicsCategory.player

// collisionBitMask — "What do I physically bounce off of?"
// Default is ALL (0xFFFFFFFF) — set explicitly to optimize!
player.physicsBody?.collisionBitMask = PhysicsCategory.wall | PhysicsCategory.enemy

// contactTestBitMask — "What triggers didBegin/didEnd contact callbacks?"
// Default is NONE (0x0) — you MUST set this to receive contact notifications!
player.physicsBody?.contactTestBitMask = PhysicsCategory.enemy | PhysicsCategory.powerUp
```

### Contact Delegate

```swift
class GameScene: SKScene, SKPhysicsContactDelegate {

    override func didMove(to view: SKView) {
        physicsWorld.contactDelegate = self
    }

    func didBegin(_ contact: SKPhysicsContact) {
        // IMPORTANT: bodyA and bodyB order is NOT guaranteed!
        // Sort by category for consistent handling:
        let (firstBody, secondBody) = contact.bodyA.categoryBitMask < contact.bodyB.categoryBitMask
            ? (contact.bodyA, contact.bodyB)
            : (contact.bodyB, contact.bodyA)

        // Guard against already-removed nodes (double-fire issue)
        guard let nodeA = firstBody.node, let nodeB = secondBody.node else { return }

        let contactMask = firstBody.categoryBitMask | secondBody.categoryBitMask

        switch contactMask {
        case PhysicsCategory.player | PhysicsCategory.enemy:
            playerHitEnemy(player: nodeA, enemy: nodeB)
        case PhysicsCategory.projectile | PhysicsCategory.enemy:
            projectileHitEnemy(projectile: nodeA, enemy: nodeB)
        default:
            break
        }
    }

    func didEnd(_ contact: SKPhysicsContact) {
        // Contact ended
    }
}
```

### Applying Forces & Impulses
```swift
// Force (continuous, applied over time — use in update loop)
sprite.physicsBody?.applyForce(CGVector(dx: 10, dy: 0))

// Impulse (instant, one-time — use for jumps, explosions)
sprite.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 50))

// Angular impulse (spin)
sprite.physicsBody?.applyAngularImpulse(0.5)
```

### Physics World
```swift
physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)  // Default Earth gravity
physicsWorld.gravity = CGVector(dx: 0, dy: 0)      // Top-down game — no gravity
physicsWorld.speed = 1.0  // Physics simulation speed multiplier
```

### Joints
```swift
let joint = SKPhysicsJointPin.joint(withBodyA: bodyA, bodyB: bodyB, anchor: anchorPoint)
physicsWorld.add(joint)

// Other joints: SKPhysicsJointFixed, SKPhysicsJointSpring, SKPhysicsJointSliding, SKPhysicsJointLimit
```

---

## 7. Camera

Use `SKCameraNode` for scrolling/zooming — **never move all nodes manually**.

```swift
let cameraNode = SKCameraNode()

override func didMove(to view: SKView) {
    addChild(cameraNode)
    camera = cameraNode
}

override func update(_ currentTime: TimeInterval) {
    // Follow the player
    cameraNode.position = player.position
}
```

### Camera Effects
```swift
// Zoom
cameraNode.setScale(0.5)  // Zoom in 2x

// Smooth follow with lerp
let lerpFactor: CGFloat = 0.1
let dx = player.position.x - cameraNode.position.x
let dy = player.position.y - cameraNode.position.y
cameraNode.position.x += dx * lerpFactor
cameraNode.position.y += dy * lerpFactor

// Constrain camera to world bounds
let constraint = SKConstraint.distance(SKRange(constantValue: 0), to: player)
cameraNode.constraints = [constraint]
```

### HUD Elements
Attach HUD nodes to the camera so they stay on screen:
```swift
let scoreLabel = SKLabelNode(text: "Score: 0")
scoreLabel.position = CGPoint(x: 0, y: size.height / 2 - 50)
cameraNode.addChild(scoreLabel)  // Moves with camera
```

---

## 8. Particles

### From .sks File (Xcode Particle Editor)
Use `File > New > File > SpriteKit Particle File` to create visually in Xcode.

```swift
if let emitter = SKEmitterNode(fileNamed: "Explosion") {
    emitter.position = enemy.position
    emitter.zPosition = 50
    addChild(emitter)

    // Auto-remove after particles finish
    let wait = SKAction.wait(forDuration: TimeInterval(emitter.particleLifetime + emitter.particleLifetimeRange))
    let remove = SKAction.removeFromParent()
    emitter.run(SKAction.sequence([wait, remove]))
}
```

### Programmatic Particles
```swift
let emitter = SKEmitterNode()
emitter.particleTexture = SKTexture(imageNamed: "spark")
emitter.particleBirthRate = 100
emitter.numParticlesToEmit = 0       // 0 = infinite
emitter.particleLifetime = 2.0
emitter.particleLifetimeRange = 0.5
emitter.emissionAngle = .pi / 2      // Upward
emitter.emissionAngleRange = .pi / 4
emitter.particleSpeed = 200
emitter.particleSpeedRange = 50
emitter.particleAlpha = 1.0
emitter.particleAlphaSpeed = -0.5    // Fade out
emitter.particleScale = 0.5
emitter.particleScaleSpeed = -0.2    // Shrink
emitter.particleColor = .orange
emitter.particleColorBlendFactor = 1.0
emitter.particleBlendMode = .add     // Additive blending for glow
emitter.targetNode = self            // Particles stay in world space, not emitter space
```

**Important:** Set `targetNode = self` (the scene) so particles don't move with the emitter node.

---

## 9. Touch/Input Handling

### iOS Touch
```swift
override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let touch = touches.first else { return }
    let location = touch.location(in: self)
    let touchedNodes = nodes(at: location)

    // Check if a specific node was tapped
    if let node = atPoint(location) as? SKSpriteNode, node.name == "button" {
        // Handle button tap
    }
}

override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let touch = touches.first else { return }
    let location = touch.location(in: self)
    player.position = location
}

override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { }
override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { }
```

### macOS Mouse & Keyboard
```swift
#if os(macOS)
override func mouseDown(with event: NSEvent) {
    let location = event.location(in: self)
}

override func keyDown(with event: NSEvent) {
    switch event.keyCode {
    case 0: // 'A'
        moveLeft()
    case 2: // 'D'
        moveRight()
    case 49: // Space
        jump()
    default:
        break
    }
}
#endif
```

### Game Controller (GCController)
```swift
import GameController

func setupControllers() {
    NotificationCenter.default.addObserver(self, selector: #selector(controllerConnected),
                                           name: .GCControllerDidConnect, object: nil)
    GCController.startWirelessControllerDiscovery {}
}

@objc func controllerConnected(_ notification: Notification) {
    guard let controller = notification.object as? GCController,
          let gamepad = controller.extendedGamepad else { return }

    gamepad.leftThumbstick.valueChangedHandler = { pad, x, y in
        // Move player based on x, y (-1 to 1)
    }
    gamepad.buttonA.pressedChangedHandler = { button, value, pressed in
        if pressed { /* jump */ }
    }
}
```

---

## 10. GameplayKit Integration

### Entity-Component System (ECS)

```swift
import GameplayKit

// Component
class SpriteComponent: GKComponent {
    let node: SKSpriteNode

    init(texture: SKTexture) {
        node = SKSpriteNode(texture: texture)
        super.init()
    }
    required init?(coder: NSCoder) { fatalError() }
}

class HealthComponent: GKComponent {
    var health: Int
    var maxHealth: Int

    init(health: Int) {
        self.health = health
        self.maxHealth = health
        super.init()
    }
    required init?(coder: NSCoder) { fatalError() }

    func takeDamage(_ amount: Int) {
        health = max(0, health - amount)
        if health == 0 {
            entity?.component(ofType: SpriteComponent.self)?.node.removeFromParent()
        }
    }
}

// Entity
class PlayerEntity: GKEntity {
    init(imageName: String) {
        super.init()
        addComponent(SpriteComponent(texture: SKTexture(imageNamed: imageName)))
        addComponent(HealthComponent(health: 100))
    }
    required init?(coder: NSCoder) { fatalError() }
}
```

### State Machines

```swift
import GameplayKit

class IdleState: GKState {
    unowned let player: PlayerEntity
    init(player: PlayerEntity) { self.player = player }

    override func isValidNextState(_ stateClass: AnyClass) -> Bool {
        return stateClass is RunningState.Type || stateClass is JumpingState.Type
    }

    override func didEnter(from previousState: GKState?) {
        // Start idle animation
    }

    override func update(deltaTime seconds: TimeInterval) {
        // Check for state transitions
    }
}

// Usage
let stateMachine = GKStateMachine(states: [
    IdleState(player: player),
    RunningState(player: player),
    JumpingState(player: player)
])
stateMachine.enter(IdleState.self)

// In update loop:
override func update(_ currentTime: TimeInterval) {
    stateMachine.update(deltaTime: deltaTime)
}
```

### Other GameplayKit Features
- **GKRandomSource** / **GKRandomDistribution** — better randomization than `arc4random`
- **GKAgent2D** — autonomous movement with goals & behaviors
- **GKMinmaxStrategist** — AI for turn-based games
- **GKRuleSystem** — fuzzy logic for complex AI decisions
- **GKObstacleGraph** / **GKGridGraph** — pathfinding
- **GKNoise** / **GKNoiseMap** — procedural noise generation

---

## 11. SwiftUI Integration

### SpriteView (iOS 14+ / macOS 11+)

```swift
import SwiftUI
import SpriteKit

struct GameView: View {
    @State private var score = 0

    var scene: SKScene {
        let scene = GameScene(size: CGSize(width: 390, height: 844))
        scene.scaleMode = .aspectFill
        return scene
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene)
                .ignoresSafeArea()

            // SwiftUI HUD overlay
            VStack {
                Text("Score: \(score)")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                Spacer()
            }
        }
    }
}
```

### SpriteView Options
```swift
SpriteView(scene: scene,
           transition: nil,
           isPaused: false,
           preferredFramesPerSecond: 60)
    // Options via alternate initializer:
    // .allowsTransparency — scene background is transparent
    // .ignoresSiblingOrder — performance optimization
    // .shouldCullNonVisibleNodes — skip rendering off-screen nodes
```

### Scene <-> SwiftUI Communication
Use a delegate or shared observable model:

```swift
// Shared model
class GameModel: ObservableObject {
    @Published var score: Int = 0
    @Published var isGameOver: Bool = false
}

// Scene holds weak reference
class GameScene: SKScene {
    weak var gameModel: GameModel?

    func playerScored() {
        gameModel?.score += 1
    }
}

// SwiftUI View
struct GameView: View {
    @StateObject var gameModel = GameModel()

    var scene: GameScene {
        let scene = GameScene(size: CGSize(width: 390, height: 844))
        scene.scaleMode = .aspectFill
        scene.gameModel = gameModel
        return scene
    }

    var body: some View {
        VStack {
            Text("Score: \(gameModel.score)")
            SpriteView(scene: scene)
        }
    }
}
```

### Known SwiftUI + SpriteKit Gotchas
- Nodes with negative `zPosition` may not render
- `ignoresSiblingOrder` in SpriteView options may behave differently — always use explicit `zPosition`
- `didMove(to:)` timing can be inconsistent — don't rely on it for one-time setup that depends on view geometry; use `didChangeSize(_:)` as backup
- Don't recreate the scene on every SwiftUI body evaluation — use `@State` or `@StateObject`

---

## 12. Performance & Best Practices

### Critical Performance Rules

1. **Set `ignoresSiblingOrder = true`** on SKView — enables batch rendering by `zPosition` instead of child order. Nodes with the same `zPosition` get batched into a single draw call.

2. **Use texture atlases** — always group related textures into atlases. Dramatically reduces draw calls and memory.

3. **Minimize physics body complexity** — use rectangles/circles over texture-based bodies. Reserve `SKPhysicsBody(texture:size:)` for player or critical objects only.

4. **Optimize bit masks** — set explicit `categoryBitMask`, `collisionBitMask`, and `contactTestBitMask` instead of using defaults (all bits set). This reduces the number of collision pairs SpriteKit tracks.

5. **Remove unused nodes** — call `removeFromParent()` on off-screen or dead nodes. Use `removeAction(forKey:)` to stop actions on removed nodes.

6. **Limit particle emitters** — set `numParticlesToEmit` to a finite number when possible. Set `targetNode = scene` so particles decouple from emitter movement.

7. **Preload textures** — call `SKTextureAtlas.preload` before presenting scenes to avoid frame hitches.

8. **Use `SKShapeNode` sparingly** — it creates a new texture each frame if its path changes. For static shapes, convert to texture: `let texture = view.texture(from: shapeNode)`.

9. **Avoid per-frame allocations** — don't create new `SKAction` objects in `update(_:)`. Create them once and reuse.

10. **Delta time** — always calculate and use delta time in `update(_:)` for frame-rate-independent movement.

### Node Count Guidelines
- **< 200 nodes**: No issues on any device
- **200-500 nodes**: Fine on modern devices, test on older targets
- **500-1000+ nodes**: Optimize aggressively, consider culling

### Debugging
```swift
skView.showsFPS = true
skView.showsNodeCount = true
skView.showsDrawCount = true      // Draw calls — lower is better
skView.showsPhysics = true        // Blue outlines around physics bodies
skView.showsFields = true         // Physics field visualization
skView.showsQuadCount = true      // Rendering quads
```

---

## 13. Common Patterns & Recipes

### Infinite Scrolling Background
```swift
func setupBackground() {
    for i in 0...1 {
        let bg = SKSpriteNode(imageNamed: "background")
        bg.position = CGPoint(x: 0, y: bg.size.height * CGFloat(i))
        bg.anchorPoint = .zero
        bg.name = "background"
        bg.zPosition = -10
        addChild(bg)
    }
}

override func update(_ currentTime: TimeInterval) {
    enumerateChildNodes(withName: "background") { node, _ in
        node.position.y -= 2  // Scroll speed
        if node.position.y < -node.frame.size.height {
            node.position.y += node.frame.size.height * 2
        }
    }
}
```

### Screen Edge Boundary
```swift
physicsBody = SKPhysicsBody(edgeLoopFrom: frame)
physicsBody?.categoryBitMask = PhysicsCategory.wall
physicsBody?.friction = 0
```

### Projectile Spawning
```swift
func fireProjectile(from origin: CGPoint, toward target: CGPoint) {
    let projectile = SKSpriteNode(imageNamed: "bullet")
    projectile.position = origin
    projectile.name = "projectile"

    projectile.physicsBody = SKPhysicsBody(circleOfRadius: projectile.size.width / 2)
    projectile.physicsBody?.isDynamic = true
    projectile.physicsBody?.categoryBitMask = PhysicsCategory.projectile
    projectile.physicsBody?.contactTestBitMask = PhysicsCategory.enemy
    projectile.physicsBody?.collisionBitMask = PhysicsCategory.none
    projectile.physicsBody?.usesPreciseCollisionDetection = true  // For fast-moving objects!

    addChild(projectile)

    let direction = CGVector(dx: target.x - origin.x, dy: target.y - origin.y)
    let length = sqrt(direction.dx * direction.dx + direction.dy * direction.dy)
    let normalized = CGVector(dx: direction.dx / length * 500, dy: direction.dy / length * 500)

    projectile.physicsBody?.velocity = normalized

    // Auto-remove after 3 seconds
    projectile.run(SKAction.sequence([
        SKAction.wait(forDuration: 3.0),
        SKAction.removeFromParent()
    ]))
}
```

### Sound Effects
```swift
// Simple (blocks thread — OK for short sounds)
run(SKAction.playSoundFileNamed("explosion.wav", waitForCompletion: false))

// Better — use SKAudioNode for positional audio
let audioNode = SKAudioNode(fileNamed: "backgroundMusic.mp3")
audioNode.autoplayLooped = true
addChild(audioNode)
```

### Safe Area Handling
```swift
override func didMove(to view: SKView) {
    if let view = self.view {
        let insets = view.safeAreaInsets
        // Adjust HUD positions based on insets
    }
}
```

---

## 14. Common Pitfalls

### Contacts not firing
- `contactTestBitMask` defaults to `0` — you **must** set it explicitly
- Ensure `physicsWorld.contactDelegate = self`
- Ensure your scene conforms to `SKPhysicsContactDelegate`
- At least one body must be dynamic

### bodyA/bodyB order in didBegin
- The order is **not guaranteed** — always sort by `categoryBitMask` or check both orderings
- Guard against nil nodes: `guard let nodeA = contact.bodyA.node else { return }`

### Double-fire contacts removing already-removed nodes
- SpriteKit can report the same collision twice (A->B and B->A)
- Always guard: `guard let node = body.node else { return }`
- Remove the node only once

### Scene created multiple times in SwiftUI
- Don't put scene creation in a computed property that re-evaluates — use `@State` or `@StateObject`

### SKShapeNode performance
- Each `SKShapeNode` with a unique path creates its own texture — very expensive with many shapes
- Convert to sprites or use a texture atlas instead

### Forgetting `ignoresSiblingOrder = true`
- Without this, every node is a separate draw call sorted by child order
- With it, nodes at the same `zPosition` get batched — major performance win

### Physics body on scene node
- Setting `physicsBody` directly on the scene creates an edge boundary around the frame
- This is intentional for walls, but be aware it uses `edgeLoopFrom:` which creates a static body

### Actions on removed nodes
- Running actions on nodes after `removeFromParent()` has no effect
- Use `withKey:` parameter and `removeAction(forKey:)` for cleanup

### Retina / coordinate confusion
- SpriteKit uses **points**, not pixels — a point is 2px on 2x and 3px on 3x displays
- Texture atlases handle @2x/@3x automatically if named correctly

### Memory leaks in closures
- SKAction.run closures can capture `self` strongly — always use `[weak self]`
- SKScene itself can leak if a child node holds a strong reference to the scene
