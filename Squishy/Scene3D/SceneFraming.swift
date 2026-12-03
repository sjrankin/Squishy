//
//  SceneFraming.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import CoreGraphics
import simd

/// Sizes what the camera sees to the space it is drawn in. Like the flat waveform, a 3D shape fills the space across and down, each on
/// its own, so it grows and shrinks with the window in both directions.
///
/// The two scales are set by how the shape looks from its style's starting view. They stay the same as it is turned, except that
/// from an angle where it would not fit they are both reduced together until it does. The round shapes (the 3D circle and the sphere)
/// are not stretched: they have one scale both ways.
nonisolated struct SceneFraming: Sendable
{
    let Camera: SceneCamera
    let Size: CGSize
    private let Lens: SceneCamera.Lens
    private let ScaleAcross: Double
    private let ScaleUp: Double
    /// The middle of what the camera sees, which goes in the middle of the space.
    private let Middle: (Across: Double, Up: Double)

    /// How much of the space the shape fills.
    static let Fill = 0.96

    init(Camera: SceneCamera, Style: WaveformStyle, Size: CGSize)
    {
        self.Camera = Camera
        self.Size = Size
        Lens = SceneCamera.Lens(Camera)
        let Box = SceneBox.Outline(For: Style)
        let Start = Self.Bounds(of: Box, From: .Starting(For: Style))
        let Now = Self.Bounds(of: Box, From: Camera)
        var Across = Size.width * Self.Fill / max(Start.Width, 0.001)
        var Up = Size.height * Self.Fill / max(Start.Height, 0.001)
        // A circle or a globe keeps its shape: one scale both ways, the smaller, so it fits.
        if Style.KeepsProportions
        {
            Across = min(Across, Up)
            Up = Across
        }
        let Shrink = min(1, Size.width * Self.Fill / max(Now.Width * Across, 0.001), Size.height * Self.Fill / max(Now.Height * Up, 0.001))
        ScaleAcross = Across * Shrink * Camera.Zoom
        ScaleUp = Up * Shrink * Camera.Zoom
        Middle = Now.Middle
    }

    /// How wide and tall a shape's outline looks from a camera, and where the middle of that is.
    private static func Bounds(of Points: [SIMD3<Double>], From Camera: SceneCamera) -> (Width: Double, Height: Double, Middle: (Across: Double, Up: Double))
    {
        let Lens = SceneCamera.Lens(Camera)
        let Seen = Points.map{Lens.Look(At: $0)}
        let Left = Seen.map(\.Across).min() ?? 0
        let Right = Seen.map(\.Across).max() ?? 0
        let Bottom = Seen.map(\.Up).min() ?? 0
        let Top = Seen.map(\.Up).max() ?? 0
        return (Right - Left, Top - Bottom, ((Left + Right) / 2, (Bottom + Top) / 2))
    }

    /// Where a point of the scene is on the screen.
    func Project(_ Point: SIMD3<Double>) -> SceneCamera.Projection
    {
        let Seen = Lens.Look(At: Point)
        return SceneCamera.Projection(Point: CGPoint(x: Size.width / 2 + (Seen.Across - Middle.Across) * ScaleAcross,
                                                     // Screen coordinates grow downward.
                                                     y: Size.height / 2 - (Seen.Up - Middle.Up) * ScaleUp),
                                      Depth: Seen.Depth)
    }

    /// The faces as they land on the screen, the furthest first, so that drawing them in order leaves the nearer ones over the
    /// further ones.
    func Sorted(_ Faces: [Face]) -> [SceneCamera.ProjectedFace]
    {
        Faces.map
        {
            Face in
            // One pass over the corners: this runs for every face on every step of a drag.
            var Total = 0.0
            let Points = Face.Corners.map
            {
                Corner in
                let Projected = Project(Corner)
                Total += Projected.Depth
                return Projected.Point
            }
            return SceneCamera.ProjectedFace(Points: Points, Depth: Total / Double(max(Points.count, 1)), Value: Face.Value,
                                             Shade: Face.Shade)
        }
        .sorted{$0.Depth > $1.Depth}
    }
}
