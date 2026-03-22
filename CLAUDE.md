# Garden — Couples Garden Game

Cozy pixel-art couples garden game built with SwiftUI + SpriteKit for iOS. Two people share a garden: plant seeds, watch them grow, harvest crops, and send gift bouquets to each other. Inspired by Cats & Soup / Sprout Lands aesthetic.

## Build & Run

- Open `garden.xcodeproj` in Xcode 26.2+
- Two targets: **garden** (main app) and **GardenWidgetExtension** (widget)
- iOS deployment target: 26.2, iPhone & iPad
- Bundle ID: `com.madisontomihiro.garden` (widget: `.garden.widget`)
- App Group: `group.com.madison.garden`
- Swift 5.0, MainActor default isolation
- No external dependencies — pure Apple frameworks (SwiftUI, SpriteKit, WidgetKit, Combine)
- No unit tests currently

## Architecture

**SwiftUI** handles navigation, sheets, and overlays. **SpriteKit** renders the garden scene and sprite animations.

### State Management
- **GardenStore** (`Game/GardenStore.swift`) — Singleton owning canonical game state. Persists `GardenState` as JSON to `Documents/garden_state.json`. Accessible from both SwiftUI and SpriteKit.
- **AppStore** (`UI/AppStore.swift`) — Session-level navigation/UI state (routes, onboarding step, inventory, gifts). Not persisted to disk.

### Key Models
- **GardenState** — 14×10 tile grid (row-major flat array), plants/gifts keyed by grid index, character positions
- **PlantCatalog** — Three plant types: strawberry, carrot, tulip. Dev timings: 10/20/30s per growth stage
- **GiftCatalog** — Bouquet costs 3 tulips, 3 wrapping styles (pink/blue/green)

### Navigation Flow
`RootView` → routes via `AppStore.route`: `.onboarding` → `.createGarden` → `.joinGarden` → `.pairing` → `.main`

Onboarding is a 9-step interactive tutorial (welcome → nameGarden → firstPlotReveal → guidedPlanting → acceleratedGrowth → harvestTutorial → bouquetGoal → partnerInvite → transitionHome).

## Game Mechanics

- **Tilling:** Tap soil tile → character walks adjacent → plays hoe animation → plant spawns at stage 0
- **Growth:** 1-second timer checks elapsed time since `plantedAt`, advances sprite through 3 stages
- **Harvest:** Tap mature plant → removed from grid, item added to inventory, widget refreshed
- **Gifting:** Compose bouquet (3 tulips) → choose wrapping → optional message → gift placed on grid → partner taps to claim
- **Movement:** Tap passable tile (grass/soil/stone/flowerDecor) → character walks via SKAction
- **Chickens:** 3 autonomous white chickens wander grass tiles (heart animation or hop, 2-6s intervals)

## Sprite Naming Conventions

| Category | Pattern | Examples |
|----------|---------|---------|
| Tiles | `tile_{type}_{variant}` | `tile_grass_0`–`5`, `tile_soil_0`–`5` |
| Tile edges | `{type}_edge_{dir}` | `grass_edge_t`, `soil_edge_bl` |
| Plants | `plant_{type}_{stage}` | `plant_strawberry_0`–`2` |
| Player | `char_{action}_{dir}_{frame}` | `char_walk_down_0`–`3`, `char_axe_up_a_0` |
| Partner | `char_v{n}_{action}_{dir}_{frame}` | `char_v1_walk_down_0` |
| Chickens | `chicken_white_{action}_{dir}_{frame}` | `chicken_white_walk_down_0` |
| Gifts | `gift_present_0` | |
| UI | `ui_btn_green`, `ui_icon_{r}_{c}`, `ui_wicon_{r}_{c}` | |

## Grid System

- 14 columns × 10 rows, 24pt tile size, 1.5× pixel scale (24/16)
- Character sprites: 48×48 source → 72×72pt
- Chicken sprites: 16×16 source → 24×24pt (bottom-right quadrant of 32×32 sheets)
- BaseTile types: water, grass, soil, bush, flowerDecor, stone, well, edgeFoliage

## Widget

Renders a static PNG snapshot of the garden via `GardenRenderer` (Core Graphics, 4× scale). Shares data through app group container (`garden_snapshot.png` + `garden_status.json`). Refreshes every 30 minutes. Shows gift badge when `hasGift` is true. Live Activity and Control Widget are stubbed but not functional.

## Directory Structure

```
garden/
├── Game/
│   ├── GardenScene.swift         # SpriteKit scene (touch, growth timer, rendering)
│   ├── GardenStore.swift         # Singleton state + JSON persistence
│   ├── GardenRenderer.swift      # Widget snapshot via Core Graphics
│   ├── CharacterAnimator.swift   # Player/partner sprite animation
│   ├── ChickenAnimator.swift     # Chicken AI + animation
│   └── Models/
│       ├── GardenState.swift     # Core state: grid, plants, gifts, characters
│       ├── PlantTypes.swift      # Plant catalog + growth logic
│       └── GiftCatalog.swift     # Gift constants
├── UI/
│   ├── AppStore.swift            # Navigation + session state
│   ├── RootView.swift            # Route switch
│   ├── MainGameView.swift        # Primary game screen + bottom action bar
│   ├── OnboardingView.swift      # 9-step tutorial
│   ├── PixelArtTheme.swift       # Colour palette (SLColor) + reusable components
│   ├── *Sheet.swift              # Modal sheets (Seeds, Gifts, Tasks, Inventory, Customize)
│   └── Create/Join/PairingView   # Garden setup flow
GardenWidget/                     # Widget extension target
Shared/                           # App group shared code (SharedPaths, GardenWidgetStatus)
```

## Current Status

MVP / local-only prototype. Gift exchange is simulated on-device (no cloud sync). Tasks and customization screens are placeholders. Growth timings are set for dev/testing (seconds instead of hours).
