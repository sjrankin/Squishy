//
//  RoundSceneTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import CoreGraphics
import simd
@testable import Squishy
import Testing

/// The 3D Frequency Circle and the Frequency Sphere.
struct RoundSceneTests
{
    /// A grid that is silent but for one loud point.
    private func Grid(LoudColumn: Int = 2, LoudRow: Int = 3) -> Spectrogram
    {
        var Values = [Float](repeating: 0, count: 9 * 6)
        Values[LoudColumn * 6 + LoudRow] = 1
        return Spectrogram(Columns: 9, Rows: 6, Values: Values)
    }

    @Test func TheDiscGoesClockwiseFromTheBackSeenFromAbove()
    {
        let Back = DiscGeometry.Point(Progress: 0, Radius: 1, Y: 0)
        let Right = DiscGeometry.Point(Progress: 0.25, Radius: 1, Y: 0)
        #expect(simd_distance(Back, [0, 0, -1]) < 1e-9)
        #expect(simd_distance(Right, [1, 0, 0]) < 1e-9)
    }

    @Test func ALoudPointStandsUpFromTheDisc()
    {
        let Faces = DiscGeometry.Faces(Grid())
        #expect(Faces.count == 8 * 5)
        let Highest = Faces.flatMap(\.Corners).max{$0.y < $1.y} ?? .zero
        #expect(abs(Highest.y - (DiscGeometry.Floor + DiscGeometry.Height)) < 1e-9)
        // A quarter of the way round (column 2 of 0...8): to the right.
        #expect(Highest.x > 0 && abs(Highest.z) < 1e-9)
        #expect(Faces.allSatisfy{$0.Normal.y >= 0})
    }

    @Test func ALoudPointStandsOutFromTheSphere()
    {
        let Faces = SphereGeometry.Faces(Grid())
        // The cells, and a cap of triangles at each pole.
        #expect(Faces.count == 8 * 5 + 2 * 8)
        let Furthest = Faces.flatMap(\.Corners).max{simd_length($0) < simd_length($1)} ?? .zero
        #expect(abs(simd_length(Furthest) - (SphereGeometry.BaseRadius + SphereGeometry.Height)) < 1e-9)
        // A quarter of the way round, and above the middle (row 3 of 0...5).
        #expect(Furthest.x > 0 && Furthest.y > 0 && abs(Furthest.z) < 1e-9)
        #expect(Faces.allSatisfy{simd_dot($0.Normal, $0.Center) > 0})
    }

    @Test func AnEmptyGridMakesNoShape()
    {
        #expect(DiscGeometry.Faces(.Empty).isEmpty)
        #expect(SphereGeometry.Faces(.Empty).isEmpty)
    }

    @Test(arguments: [WaveformStyle.Disc, .Sphere])
    func ThePlayheadIsFlatAndStandsAtItsPlace(_ Style: WaveformStyle)
    {
        for Progress in [0.0, 0.2, 0.5, 0.85, 1]
        {
            let Sheet = PlayheadSheet.For(Style, Progress: Progress)
            #expect(abs(simd_length(Sheet.Normal) - 1) < 1e-9)
            #expect(Sheet.Corners.allSatisfy{abs(Sheet.Distance(To: $0)) < 1e-9})
        }
        // A quarter of the way round, it reaches to the right and nowhere else sideways.
        let Quarter = PlayheadSheet.For(Style, Progress: 0.25)
        #expect(Quarter.Corners.allSatisfy{$0.x > -1e-9 && abs($0.z) < 1e-9})
        #expect((Quarter.Corners.map(\.x).max() ?? 0) > 0.9)
    }

    @Test(arguments: [WaveformStyle.Disc, .Sphere])
    func TheRoundShapesKeepTheirShapeAndStayInTheSpace(_ Style: WaveformStyle)
    {
        for Space in [CGSize(width: 900, height: 200), CGSize(width: 256, height: 600)]
        {
            for Yaw in stride(from: -3.0, through: 3.0, by: 1.0)
            {
                let Framing = SceneFraming(Camera: SceneCamera(Yaw: Yaw, Pitch: 0.4), Style: Style, Size: Space)
                let Points = SceneBox.Outline(For: Style).map{Framing.Project($0).Point}
                #expect(Points.allSatisfy{$0.x >= -0.001 && $0.x <= Space.width + 0.001 && $0.y >= -0.001 && $0.y <= Space.height + 0.001})
            }
        }
        // Wider space, same size: the shape is set by the shorter side.
        func Width(_ Space: CGSize) -> Double
        {
            let Framing = SceneFraming(Camera: .Starting(For: Style), Style: Style, Size: Space)
            let Across = SceneBox.Outline(For: Style).map{Framing.Project($0).Point.x}
            return (Across.max() ?? 0) - (Across.min() ?? 0)
        }
        #expect(abs(Width(CGSize(width: 900, height: 200)) - Width(CGSize(width: 1800, height: 200))) < 0.001)
    }

    @Test func TheFrequencyViewsAskForTheSpectrogram()
    {
        #expect(WaveformStyle.allCases.map(\.UsesSpectrogram) == [false, true, false, true, true, true])
    }
}
