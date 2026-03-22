---
name: import-spritesheet
description: Import a PNG sprite sheet into the game. Parses the grid, registers it in the Xcode asset catalog, creates a SpriteSheet-backed definition file, and maps cells to named textures. Triggers when the user provides a path to a PNG file and wants to add it as a usable texture/sprite sheet in the game. Also triggers for "import sprite", "add sprite sheet", "new texture", "add this png", or similar.
---

# Import Sprite Sheet

When the user provides a PNG file path (and optionally names/descriptions of what's inside), follow this procedure to turn it into a fully usable texture source in the game.

## Inputs to gather

1. **PNG path** — absolute path to the source PNG file (required)
2. **Cell size** — width × height in pixels of each cell in the grid (default: 16×16)
3. **Asset name** — snake_case identifier for this sheet (e.g. `farm_animals`, `ui_buttons`). If not provided, derive from the filename.
4. **Cell descriptions** — what's in the sheet. The user may provide:
   - A simple list of names (mapped left-to-right, top-to-bottom)
   - A grid description like "row 0: idle frames, row 1: walk frames"
   - A general description like "4 characters, each with 4 walk directions, 4 frames each"
   - Nothing — in which case, inspect the image dimensions, compute the grid size, and generate positional names like `{asset_name}_{col}_{row}`

If any required info is missing or ambiguous, ask the user before proceeding.

## Step 1 — Inspect the PNG

Read the image file to visually inspect its contents. Also get its pixel dimensions:

```bash
sips -g pixelWidth -g pixelHeight "<path_to_png>"
```

Calculate the grid dimensions:
- columns = pixelWidth / cellWidth
- rows = pixelHeight / cellHeight

Verify these are clean integers. If not, ask the user to confirm the cell size.

Report to the user: "This is a {columns}×{rows} grid ({total} cells) at {cellWidth}×{cellHeight}px per cell."

## Step 2 — Add to Xcode asset catalog

Create a new imageset in the asset catalog at:

```
garden/Assets.xcassets/{asset_name}.imageset/
```

This requires two files:

### Contents.json
```json
{
  "images" : [
    {
      "filename" : "{asset_name}.png",
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  },
  "properties" : {
    "preserves-vector-representation" : false
  }
}
```

### Copy the PNG
```bash
cp "<source_png_path>" "garden/Assets.xcassets/{asset_name}.imageset/{asset_name}.png"
```

## Step 3 — Build the name map

From the user's descriptions, create a mapping of `(column, row) → name`. Use these conventions based on how names/descriptions are provided:

### If user provides a flat list of names
Map names left-to-right, top-to-bottom (row-major order):
```
names[0] → (col 0, row 0)
names[1] → (col 1, row 0)
...wraps to next row
```

### If user describes rows/columns semantically
Map according to their description. For example:
- "Row 0 is idle frames for 4 directions" → `{prefix}_idle_{direction}_{frame}`
- "Each row is a different character" → `{prefix}_{character}_{col}`

### If user provides a general description
Use the description to infer a naming pattern. For character animation sheets, follow existing conventions:
- `{prefix}_{action}_{direction}_{frame}` (matches CharacterAnimator pattern)
- `{prefix}_{variant}_{action}_{frame}` (matches ChickenAnimator pattern)

### If no description provided
Generate positional names: `{asset_name}_{col}_{row}`

### Naming rules
- All names are snake_case
- Names should be unique across the project
- Follow existing naming patterns in the codebase where applicable:
  - Characters: `char_{action}_{direction}_{frame}`
  - Plants: `plant_{type}_{stage}`
  - Tiles: `tile_{type}_{variant}`
  - UI: `ui_{category}_{row}_{col}`
  - Items: `{type}_item` or `{type}_seed`

## Step 4 — Create the Swift definition file

Create a new file in the appropriate location under `garden/Game/`. The file should:

1. Import SpriteKit
2. Load the sprite sheet once as a static property using the existing `SpriteSheet` utility
3. Expose named textures via computed properties or a lookup method

### Pattern A — Enum-based (for categorized sprites like plants, characters)

Use this when sprites represent distinct game objects with known identities.

```swift
// garden/Game/Models/{TypeName}Def.swift
import SpriteKit

enum {TypeName}Def: String, CaseIterable {
    case name1, name2, name3
    // ...

    /// Textures for this entry, sliced from the shared sheet.
    var textures: [SKTexture] {
        let (col, startRow) = sheetPosition
        return (0..<frameCount).map { Self.sheet.cell(column: col, row: startRow + $0) }
    }

    /// Single texture (if this entry is one cell, not animated).
    var texture: SKTexture {
        let (col, row) = sheetPosition
        return Self.sheet.cell(column: col, row: row)
    }

    private var sheetPosition: (column: Int, row: Int) {
        switch self {
        case .name1: return (0, 0)
        case .name2: return (1, 0)
        // ...
        }
    }

    private static let sheet = SpriteSheet(
        imageNamed: "{asset_name}",
        cellSize: CGSize(width: {cellWidth}, height: {cellHeight})
    )
}
```

### Pattern B — Registry/lookup (for large mixed sheets like UI elements, tile sets)

Use this when sprites don't map cleanly to a single enum or when cells are accessed by name string.

```swift
// garden/Game/Utilities/{AssetName}Sheet.swift
import SpriteKit

enum {AssetName}Sheet {
    private static let sheet = SpriteSheet(
        imageNamed: "{asset_name}",
        cellSize: CGSize(width: {cellWidth}, height: {cellHeight})
    )

    /// Pre-mapped textures by name.
    static let textures: [String: SKTexture] = {
        var map: [String: SKTexture] = [:]
        // Generated from the name map:
        map["{name_0_0}"] = sheet.cell(column: 0, row: 0)
        map["{name_1_0}"] = sheet.cell(column: 1, row: 0)
        // ... all mapped cells
        return map
    }()

    /// Convenience accessor.
    static func texture(named name: String) -> SKTexture? {
        textures[name]
    }

    /// Grid accessor for unmapped cells.
    static func cell(column: Int, row: Int) -> SKTexture {
        sheet.cell(column: column, row: row)
    }
}
```

### Pattern C — Animation frames (for character/creature sprite sheets)

Use this when the sheet contains directional animation frames.

```swift
// garden/Game/{EntityName}Sprites.swift
import SpriteKit

enum {EntityName}Sprites {
    private static let sheet = SpriteSheet(
        imageNamed: "{asset_name}",
        cellSize: CGSize(width: {cellWidth}, height: {cellHeight})
    )

    enum Direction: String, CaseIterable {
        case down, up, left, right
    }

    enum Action: String {
        case idle, walk, attack
        // ...
    }

    /// Get animation frames for a given action and direction.
    static func frames(action: Action, direction: Direction) -> [SKTexture] {
        let (startCol, startRow, count) = layout(action: action, direction: direction)
        return (0..<count).map { sheet.cell(column: startCol + $0, row: startRow) }
    }

    private static func layout(action: Action, direction: Direction) -> (col: Int, row: Int, count: Int) {
        // Map action+direction to grid coordinates based on sheet layout
        // ...
    }
}
```

## Step 5 — Verify and report

After creating all files:

1. Verify the asset catalog imageset was created correctly:
   ```bash
   ls -la "garden/Assets.xcassets/{asset_name}.imageset/"
   ```

2. Verify the Swift file compiles conceptually (check imports, types, SpriteSheet usage).

3. Report to the user:
   - Asset name and location in asset catalog
   - Grid dimensions (columns × rows)
   - Number of named textures registered
   - Swift file location and how to use the textures
   - Example usage code showing how to get a texture and create a sprite:

```swift
// Example: get a texture
let texture = {TypeName}Def.name1.texture

// Example: create a sprite node
let sprite = SKSpriteNode(texture: texture)
sprite.size = GardenGrid.spriteSize({cellWidth}, {cellHeight})
sprite.position = somePosition
scene.addChild(sprite)
```

## Key references in this codebase

- **SpriteSheet parser**: `garden/Game/Utilities/SpriteSheet.swift` — generic grid slicer, `cell(column:row:)` where row 0 = top of image
- **PlantDef example**: `garden/Game/Models/PlantDef.swift` — enum-based pattern with static sheet, `stages` computed property returns `[SKTexture]`
- **Plant rendering**: `garden/Game/Models/Plant.swift` — creates SKSpriteNode from PlantDef stages, uses `GardenGrid.tileSize` for sizing
- **Asset catalog format**: each imageset is a folder with `Contents.json` + the PNG, at `garden/Assets.xcassets/{name}.imageset/`
- **Grid constants**: `GardenGrid.tileSize = 24`, `GardenGrid.pointsPerPixel = 1.5` (24/16), use `GardenGrid.spriteSize(w, h)` for display sizing
- **Texture filtering**: always set `.nearest` for pixel art (SpriteSheet does this automatically)
