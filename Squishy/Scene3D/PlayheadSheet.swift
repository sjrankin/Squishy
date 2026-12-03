//
//  PlayheadSheet.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import simd

/// A 3D view's playhead: a flat sheet standing in the shape at a place in the sound.
nonisolated struct PlayheadSheet: Equatable, Sendable
{
    /// The corners, in order around the edge.
    let Corners: [SIMD3<Double>]
    /// A direction square to the sheet (length 1).
    let Normal: SIMD3<Double>

    /// How far a point is from the plane the sheet lies in: above 0 on the side the normal points to, below 0 on the other.
    func Distance(To Point: SIMD3<Double>) -> Double
    {
        guard let First = Corners.first else
        {
            return 0
        }
        return simd_dot(Point - First, Normal)
    }

    /// The sheet of a 3D style's view.
    /// - Parameter Progress: How far through the sound, 0 to 1.
    static func For(_ Style: WaveformStyle, Progress: Double) -> PlayheadSheet
    {
        switch Style
        {
            case .Disc:
                DiscGeometry.Playhead(Progress: Progress)
            case .Sphere:
                SphereGeometry.Playhead(Progress: Progress)
            case .Surface:
                // Across the landscape: square to the direction of time.
                PlayheadSheet(Corners: SurfaceGeometry.Playhead(Progress: Progress), Normal: [1, 0, 0])
            case .Ribbon, .Flat, .Circle:
                PlayheadSheet(Corners: RibbonGeometry.Playhead(Progress: Progress), Normal: [1, 0, 0])
        }
    }
}
