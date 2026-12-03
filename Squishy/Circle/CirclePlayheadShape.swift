//
//  CirclePlayheadShape.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// A line from the edge of the Frequency Circle's hole to its outer edge, at a place in the sound.
nonisolated struct CirclePlayheadShape: Shape
{
    /// How far through the sound playback is, 0 to 1.
    var Progress: Double

    func path(in Rect: CGRect) -> Path
    {
        let Geometry = CircleGeometry(Size: Rect.size)
        return Path
        {
            Line in
            Line.move(to: Geometry.Point(Progress: Progress, Radius: Geometry.InnerRadius))
            Line.addLine(to: Geometry.Point(Progress: Progress, Radius: Geometry.OuterRadius))
        }
    }
}
