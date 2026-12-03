//
//  CircleGeometry.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import CoreGraphics
import Foundation

/// Where things are on the Frequency Circle. Time goes around it, clockwise from the top; pitch goes outward, from the lowest at the
/// inner edge of the ring to the highest at the outer edge. The circle stays round, as big as the shorter side of its space allows.
nonisolated struct CircleGeometry: Equatable, Sendable
{
    /// The space the circle is drawn in.
    let Size: CGSize

    /// How far in from the edge of its space the circle stays, so the playhead's ends are not cut off.
    static let Margin = 4.0
    /// The radius of the hole in the middle, as a part of the outer radius. Without it the lowest pitches would have almost no room.
    static let HoleSize = 0.2
    /// How far outside the ring (or inside the hole) a click still counts, in points.
    static let ClickSlack = 6.0

    var Center: CGPoint
    {
        CGPoint(x: Size.width / 2, y: Size.height / 2)
    }

    /// The radius of the outer edge: the highest pitch.
    var OuterRadius: Double
    {
        max(min(Size.width, Size.height) / 2 - Self.Margin, 0)
    }

    /// The radius of the edge of the hole: the lowest pitch.
    var InnerRadius: Double
    {
        OuterRadius * Self.HoleSize
    }

    /// The angle of a place in the sound, in radians as drawing measures them: from the right, going clockwise on the screen.
    /// - Parameter Progress: How far through the sound, 0 (the top) to 1 (the top again, once around).
    static func Angle(Progress: Double) -> Double
    {
        Progress * 2 * .pi - .pi / 2
    }

    /// The radius of an edge between bands of pitch: 0 is the lowest edge, `Rows` the highest.
    func Radius(Edge: Int, Rows: Int) -> Double
    {
        InnerRadius + (OuterRadius - InnerRadius) * Double(Edge) / Double(max(Rows, 1))
    }

    /// The point at a place in the sound, a distance from the middle.
    func Point(Progress: Double, Radius: Double) -> CGPoint
    {
        let Angle = Self.Angle(Progress: Progress)
        return CGPoint(x: Center.x + cos(Angle) * Radius, y: Center.y + sin(Angle) * Radius)
    }

    /// The place in the sound a click stands for: the one in that direction from the middle.
    /// - Returns: 0 to just under 1, or `nil` for a click off the ring (well outside the circle, or inside its hole).
    func Progress(At Click: CGPoint) -> Double?
    {
        let Across = Click.x - Center.x
        let Down = Click.y - Center.y
        let Distance = hypot(Across, Down)
        guard OuterRadius > 0,
              Distance >= max(InnerRadius - Self.ClickSlack, 1),
              Distance <= OuterRadius + Self.ClickSlack else
        {
            return nil
        }
        // The angle from the top, clockwise: across takes the place of "up" in the usual formula.
        let Turn = atan2(Across, -Down) / (2 * .pi)
        return Turn < 0 ? Turn + 1 : Turn
    }
}
