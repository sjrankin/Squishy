//
//  Face.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import simd

/// One flat piece of a 3D shape, drawn as a filled polygon.
///
/// The scene is centered on its middle, with `x` to the right, `y` up, and `z` toward the viewer when the camera is not turned, and
/// reaches no further than about 1 from the middle each way.
nonisolated struct Face: Equatable, Sendable
{
    /// The corners, in order around the edge.
    var Corners: [SIMD3<Double>]
    /// Which way the face points (length 1), for lighting.
    var Normal: SIMD3<Double>
    /// Where the face's color comes from, 0 to 1: the height of the Frequency Surface.
    var Value: Double
    /// How brightly the face is lit, from 0.45 (facing away from the light) to 1 (facing it). Worked out once, when the face is made.
    let Shade: Double

    /// Which way the light comes from: from above, to the left, and from the front.
    private static let Light = simd_normalize(SIMD3<Double>(-0.4, 0.8, 0.5))

    init(Corners: [SIMD3<Double>], Normal: SIMD3<Double>, Value: Double = 0)
    {
        self.Corners = Corners
        self.Normal = Normal
        self.Value = Value
        Shade = min(1, 0.45 + 0.55 * max(0, simd_dot(Normal, Self.Light)))
    }

    /// A four-sided face that faces up, with the way it points worked out from its corners.
    /// - Parameter Corners: The four corners, in order around the edge.
    init(UpwardFacing Corners: [SIMD3<Double>], Value: Double)
    {
        // Across the face one way and then the other; their cross product points out of it, one way or the other.
        let Across = Corners[2] - Corners[0]
        let Other = Corners[3] - Corners[1]
        var Out = simd_normalize(simd_cross(Across, Other))
        if !Out.x.isFinite || !Out.y.isFinite || !Out.z.isFinite
        {
            Out = SIMD3(0, 1, 0)
        }
        if Out.y < 0
        {
            Out = -Out
        }
        self.init(Corners: Corners, Normal: Out, Value: Value)
    }

    /// A four-sided face of a shape around the middle of the scene, with the way it points worked out from its corners: away from
    /// the middle.
    /// - Parameter Corners: The four corners, in order around the edge.
    init(OutwardFacing Corners: [SIMD3<Double>], Value: Double)
    {
        let Middle = (Corners[0] + Corners[1] + Corners[2] + Corners[3]) / 4
        var Out = simd_normalize(simd_cross(Corners[2] - Corners[0], Corners[3] - Corners[1]))
        if !Out.x.isFinite || !Out.y.isFinite || !Out.z.isFinite
        {
            Out = simd_normalize(Middle)
        }
        if simd_dot(Out, Middle) < 0
        {
            Out = -Out
        }
        self.init(Corners: Corners, Normal: Out, Value: Value)
    }

    /// The middle of the corners.
    var Center: SIMD3<Double>
    {
        Corners.reduce(SIMD3<Double>.zero, +) / Double(max(Corners.count, 1))
    }
}
