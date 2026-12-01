//
//  WindowScale.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import CoreGraphics

/// How far the window has been stretched or compressed from the size it opened at: 1 is the starting size, 2 twice as large, 0.5
/// half as large.
nonisolated struct WindowScale: Equatable
{
    /// Across: the current width over the starting width.
    let Horizontal: Double
    /// Up and down: the current height over the starting height.
    let Vertical: Double

    /// - Parameter Size: The window's content size now.
    /// - Parameter Starting: Its content size when it opened. A side of 0 or less gives a scale of 1 on that side.
    init(Size: CGSize, Starting: CGSize)
    {
        Horizontal = Starting.width > 0 ? Double(Size.width / Starting.width) : 1
        Vertical = Starting.height > 0 ? Double(Size.height / Starting.height) : 1
    }
}
