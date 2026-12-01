//
//  PlayheadShape.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import CoreGraphics
import SwiftUI

/// The playhead: a line from top to bottom of the waveform's space, at the place playback has reached.
nonisolated struct PlayheadShape: Shape
{
    /// How far through the sound playback is, 0 (the left edge) to 1 (the right edge).
    var Progress: Double

    /// How far in from the left and right edges the waveform's line starts and ends, so the playhead lines up with it.
    var Inset: CGFloat = 0

    func path(in Rect: CGRect) -> Path
    {
        let X = Self.X(Progress: Progress, In: Rect, Inset: Inset)
        return Path
        {
            Line in
            Line.move(to: CGPoint(x: X, y: Rect.minY))
            Line.addLine(to: CGPoint(x: X, y: Rect.maxY))
        }
    }

    /// Where across the space the playhead goes.
    static func X(Progress: Double, In Rect: CGRect, Inset: CGFloat) -> CGFloat
    {
        let Left = Rect.minX + Inset
        let Width = max(Rect.width - 2 * Inset, 0)
        return Left + Width * CGFloat(min(max(Progress, 0), 1))
    }

    /// The progress a place across the space stands for: the opposite of `X`, for moving the playhead to where the user clicks.
    /// - Returns: 0 to 1; places beyond the ends of the waveform give its ends.
    static func Progress(AtX X: CGFloat, In Rect: CGRect, Inset: CGFloat) -> Double
    {
        let Width = Rect.width - 2 * Inset
        guard Width > 0 else
        {
            return 0
        }
        return min(max(Double((X - Rect.minX - Inset) / Width), 0), 1)
    }
}
