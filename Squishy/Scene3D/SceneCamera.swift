//
//  SceneCamera.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import CoreGraphics
import simd

/// Where the viewer looks at a 3D scene from (a perspective view: nearer is bigger). `SceneFraming` sizes what it sees to a space.
nonisolated struct SceneCamera: Equatable, Sendable
{
    /// How far the scene is turned about the vertical, in radians.
    var Yaw: Double
    /// How far the scene is tipped toward the viewer, in radians: 0 looks straight at it, above 0 looks down on it from above.
    var Pitch: Double
    /// How big the scene is drawn: 1 fits it to the space.
    var Zoom: Double = 1

    /// How far the viewer is from the middle of the scene.
    static let Distance = 3.0
    /// The furthest the scene can be tipped, so it never flips over the top.
    static let MaximumPitch = 1.4
    /// How much the scene can be zoomed.
    static let ZoomRange = 0.4 ... 4.0
    /// Radians turned for each point the pointer is dragged.
    static let RadiansPerPoint = 0.01

    /// The view the Extruded Waveform Ribbon opens with: a little from the side and above.
    static let Ribbon = SceneCamera(Yaw: -0.55, Pitch: 0.3)
    /// The view the Frequency Surface opens with: from the front, high enough to see the landscape.
    static let Surface = SceneCamera(Yaw: -0.35, Pitch: 0.65)

    /// The view the 3D Frequency Circle opens with: from high enough that going around it clockwise is plain.
    static let Disc = SceneCamera(Yaw: -0.35, Pitch: 0.85)
    /// The view the Frequency Sphere opens with: a little to the side of the start of the sound, and above.
    static let Sphere = SceneCamera(Yaw: -0.6, Pitch: 0.35)

    /// Where a style's view starts.
    static func Starting(For Style: WaveformStyle) -> SceneCamera
    {
        switch Style
        {
            case .Surface:
                Surface
            case .Disc:
                Disc
            case .Sphere:
                Sphere
            case .Ribbon, .Flat, .Circle:
                Ribbon
        }
    }

    /// A point on the screen and how far it is from the viewer.
    struct Projection: Equatable, Sendable
    {
        var Point: CGPoint
        /// Distance from the viewer; larger is further away.
        var Depth: Double
    }

    /// A face as it lands on the screen.
    struct ProjectedFace: Sendable
    {
        var Points: [CGPoint]
        var Depth: Double
        var Value: Double
        var Shade: Double
    }

    /// The camera's turn and tip worked out once, for looking at many points: a shape has thousands, and the sines and cosines are
    /// the same for all of them.
    struct Lens: Sendable
    {
        private let CosYaw: Double
        private let SinYaw: Double
        private let CosPitch: Double
        private let SinPitch: Double

        init(_ Camera: SceneCamera)
        {
            CosYaw = cos(Camera.Yaw)
            SinYaw = sin(Camera.Yaw)
            CosPitch = cos(Camera.Pitch)
            SinPitch = sin(Camera.Pitch)
        }

        /// How a point of the scene looks, before it is sized to any space: across and up (nearer is bigger), and how far away it
        /// is. At the middle of the scene a unit looks one unit long.
        func Look(At Point: SIMD3<Double>) -> (Across: Double, Up: Double, Depth: Double)
        {
            // Turned about the vertical, then tipped toward the viewer.
            let TurnedX = Point.x * CosYaw + Point.z * SinYaw
            let TurnedZ = -Point.x * SinYaw + Point.z * CosYaw
            let TippedY = Point.y * CosPitch - TurnedZ * SinPitch
            let TippedZ = Point.y * SinPitch + TurnedZ * CosPitch
            let Depth = max(SceneCamera.Distance - TippedZ, 0.1)
            let Scale = SceneCamera.Distance / Depth
            return (TurnedX * Scale, TippedY * Scale, Depth)
        }
    }

    /// How one point of the scene looks from this camera (see `Lens.Look`).
    func Look(At Point: SIMD3<Double>) -> (Across: Double, Up: Double, Depth: Double)
    {
        Lens(self).Look(At: Point)
    }

    /// Where the viewer is, in the scene's own coordinates.
    var Position: SIMD3<Double>
    {
        SIMD3(-cos(Pitch) * sin(Yaw), sin(Pitch), cos(Pitch) * cos(Yaw)) * Self.Distance
    }

    /// The camera after the pointer is dragged.
    /// - Parameter DeltaX: How far it moved to the right, in points.
    /// - Parameter DeltaY: How far it moved down, in points.
    func Orbited(DeltaX: Double, DeltaY: Double) -> SceneCamera
    {
        var Moved = self
        Moved.Yaw += DeltaX * Self.RadiansPerPoint
        Moved.Pitch = min(max(Pitch + DeltaY * Self.RadiansPerPoint, -Self.MaximumPitch), Self.MaximumPitch)
        return Moved
    }

    /// The camera zoomed by a factor, kept within `ZoomRange`.
    func Zoomed(By Factor: Double) -> SceneCamera
    {
        var Moved = self
        Moved.Zoom = min(max(Zoom * Factor, Self.ZoomRange.lowerBound), Self.ZoomRange.upperBound)
        return Moved
    }
}
