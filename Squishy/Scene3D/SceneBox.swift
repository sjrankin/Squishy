//
//  SceneBox.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import simd

/// The box a 3D shape (with its playhead) fills, used to size the shape to the space it is drawn in.
nonisolated struct SceneBox: Sendable
{
    let X: ClosedRange<Double>
    let Y: ClosedRange<Double>
    let Z: ClosedRange<Double>

    /// The eight corners.
    var Corners: [SIMD3<Double>]
    {
        [X.lowerBound, X.upperBound].flatMap
        {
            Across in
            [Y.lowerBound, Y.upperBound].flatMap
            {
                Up in
                [Z.lowerBound, Z.upperBound].map{SIMD3(Across, Up, $0)}
            }
        }
    }

    /// The points a style's view is sized by: the corners of its box, or, for the round shapes, points around their outline, which
    /// fits them more closely than a box would.
    static func Outline(For Style: WaveformStyle) -> [SIMD3<Double>]
    {
        let Around = (0 ..< 48).map{Double($0) / 48}
        switch Style
        {
            case .Disc:
                let Sheet = DiscGeometry.Playhead(Progress: 0).Corners
                let Radius = DiscGeometry.OuterRadius + DiscGeometry.SheetMargin
                let Top = Sheet.map(\.y).max() ?? DiscGeometry.Height
                return Around.flatMap
                {
                    [DiscGeometry.Point(Progress: $0, Radius: Radius, Y: DiscGeometry.Floor),
                     DiscGeometry.Point(Progress: $0, Radius: Radius, Y: Top)]
                }
            case .Sphere:
                return Around.flatMap
                {
                    Turn in
                    (-6 ... 6).map{SphereGeometry.Point(Progress: Turn, Latitude: Double($0) * .pi / 12, Radius: SphereGeometry.SheetRadius)}
                }
            case .Flat, .Circle, .Ribbon, .Surface:
                return For(Style).Corners
        }
    }

    /// The box of a style's shape (for the ribbon and the landscape).
    static func For(_ Style: WaveformStyle) -> SceneBox
    {
        if Style == .Surface
        {
            let Sheet = SurfaceGeometry.Playhead(Progress: 0)
            return SceneBox(X: -1 ... 1, Y: SurfaceGeometry.Floor ... (Sheet.map(\.y).max() ?? 0.5), Z: -0.5 ... 0.5)
        }
        let Sheet = RibbonGeometry.Playhead(Progress: 0)
        let Up = Sheet.map(\.y).max() ?? 0.5
        let Reach = Sheet.map(\.z).max() ?? 0.5
        return SceneBox(X: -1 ... 1, Y: -Up ... Up, Z: -Reach ... Reach)
    }
}
