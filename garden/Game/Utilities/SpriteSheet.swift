//
//  SpriteSheet.swift
//  garden
//
//  Generic grid slicer for uniform sprite sheets.
//

import SpriteKit

/// Slices a uniform-grid sprite sheet into individual SKTextures.
/// Knows nothing about what the textures represent.
struct SpriteSheet {
    let texture: SKTexture
    let columns: Int
    let rows: Int
    private let cellWidth: CGFloat
    private let cellHeight: CGFloat

    init(imageNamed name: String, cellSize: CGSize) {
        self.texture = SKTexture(imageNamed: name)
        texture.filteringMode = .nearest

        let size = texture.size()
        self.columns = Int(size.width / cellSize.width)
        self.rows = Int(size.height / cellSize.height)
        self.cellWidth = 1.0 / CGFloat(columns)
        self.cellHeight = 1.0 / CGFloat(rows)
    }

    /// Row 0 = top of image. Column 0 = left.
    func cell(column: Int, row: Int) -> SKTexture {
        let flippedRow = (rows - 1) - row
        let rect = CGRect(
            x: CGFloat(column) * cellWidth,
            y: CGFloat(flippedRow) * cellHeight,
            width: cellWidth,
            height: cellHeight
        )
        let tex = SKTexture(rect: rect, in: texture)
        tex.filteringMode = .nearest
        return tex
    }

    /// Extract a region spanning multiple cells.
    /// - Parameters:
    ///   - column: Left column (0-based).
    ///   - row: Top row (0-based, 0 = top of image).
    ///   - width: Number of columns to span (default 1).
    ///   - height: Number of rows to span (default 1).
    func region(column: Int, row: Int, width: Int = 1, height: Int = 1) -> SKTexture {
        let flippedRow = (rows - 1) - row - (height - 1)
        let rect = CGRect(
            x: CGFloat(column) * cellWidth,
            y: CGFloat(flippedRow) * cellHeight,
            width: cellWidth * CGFloat(width),
            height: cellHeight * CGFloat(height)
        )
        let tex = SKTexture(rect: rect, in: texture)
        tex.filteringMode = .nearest
        return tex
    }
}
