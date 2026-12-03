//
//  SceneGeometryTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

@testable import Squishy
import Testing

struct SceneGeometryTests
{
    @Test func TheRibbonHasSixFacesForEachBlock()
    {
        // 10 stretches of the waveform (a high and a low each) in 5 blocks.
        let Samples: [Float] = (0 ..< 10).flatMap{_ in [0.5, -0.5]}
        let Faces = RibbonGeometry.Faces(Samples: Samples, Columns: 5)
        #expect(Faces.count == 30)
    }

    @Test func ABlockReachesFromTheLowestToTheHighestPointOfItsStretches()
    {
        // Two stretches in one block: the block takes the highest high and the lowest low.
        let Faces = RibbonGeometry.Faces(Samples: [0.2, -0.1, 1, -0.6], Columns: 1)
        let Heights = Faces.flatMap(\.Corners).map(\.y)
        #expect(abs((Heights.max() ?? 0) - RibbonGeometry.HalfHeight) < 1e-9)
        // (The samples are Float, so only about seven digits agree.)
        #expect(abs((Heights.min() ?? 0) + 0.6 * RibbonGeometry.HalfHeight) < 1e-6)
    }

    @Test func TheRibbonSpansTheWholeSoundAndHasDepth()
    {
        let Samples: [Float] = (0 ..< 400).flatMap{_ in [1, -1]}
        let Corners = RibbonGeometry.Faces(Samples: Samples).flatMap(\.Corners)
        #expect(abs((Corners.map(\.x).min() ?? 0) + 1) < 1e-9)
        #expect(abs((Corners.map(\.x).max() ?? 0) - 1) < 1e-9)
        #expect(abs((Corners.map(\.z).max() ?? 0) - RibbonGeometry.HalfDepth) < 1e-9)
        #expect(abs((Corners.map(\.z).min() ?? 0) + RibbonGeometry.HalfDepth) < 1e-9)
    }

    @Test func ASilentRibbonIsStillAThinLine()
    {
        let Faces = RibbonGeometry.Faces(Samples: [0, 0, 0, 0], Columns: 2)
        let Heights = Faces.flatMap(\.Corners).map(\.y)
        #expect((Heights.max() ?? 0) - (Heights.min() ?? 0) >= RibbonGeometry.MinimumThickness - 1e-9)
    }

    @Test func NoSamplesGiveNoRibbon()
    {
        #expect(RibbonGeometry.Faces(Samples: []).isEmpty)
    }

    @Test func TheSurfaceHasACellBetweenEveryFourNeighboringPoints()
    {
        let Grid = Spectrogram(Columns: 5, Rows: 4, Values: [Float](repeating: 0.5, count: 20))
        #expect(SurfaceGeometry.Faces(Grid).count == 4 * 3)
    }

    @Test func TheSurfaceRisesWithLoudnessAndLowPitchIsAtTheFront()
    {
        // One loud point at the first column and the lowest pitch.
        var Values = [Float](repeating: 0, count: 6)
        Values[0] = 1
        let Corners = SurfaceGeometry.Faces(Spectrogram(Columns: 3, Rows: 2, Values: Values)).flatMap(\.Corners)
        let Peak = Corners.max{$0.y < $1.y}
        #expect(Peak != nil)
        #expect(abs((Peak?.y ?? 0) - (SurfaceGeometry.Floor + SurfaceGeometry.Height)) < 1e-9)
        // The lowest pitch is at the front (the greatest z) and the start of the sound at the left.
        #expect(Peak?.z == 0.5)
        #expect(Peak?.x == -1)
        #expect(abs((Corners.map(\.y).min() ?? 0) - SurfaceGeometry.Floor) < 1e-9)
    }

    @Test func TheSurfaceFacesPointUp()
    {
        let Values: [Float] = [0, 0.3, 0.6, 0.2, 0.9, 0.1, 0.4, 0.7, 0.5]
        for Face in SurfaceGeometry.Faces(Spectrogram(Columns: 3, Rows: 3, Values: Values))
        {
            #expect(Face.Normal.y > 0)
            #expect(Face.Value >= 0 && Face.Value <= 1)
        }
    }

    @Test func ATooSmallGridGivesNoSurface()
    {
        #expect(SurfaceGeometry.Faces(.Empty).isEmpty)
        #expect(SurfaceGeometry.Faces(Spectrogram(Columns: 1, Rows: 5, Values: [Float](repeating: 0, count: 5))).isEmpty)
    }

    @Test func ThePlayheadStandsAcrossTheShapeAtTheProgress()
    {
        for Corners in [RibbonGeometry.Playhead(Progress: 0.25), SurfaceGeometry.Playhead(Progress: 0.25)]
        {
            #expect(Corners.count == 4)
            #expect(Corners.allSatisfy{abs($0.x + 0.5) < 1e-9})
        }
        #expect(RibbonGeometry.Playhead(Progress: 0).allSatisfy{$0.x == -1})
        #expect(SurfaceGeometry.Playhead(Progress: 1).allSatisfy{$0.x == 1})
        // Progress beyond the ends stays on the shape.
        #expect(RibbonGeometry.Playhead(Progress: 7).allSatisfy{$0.x == 1})
    }

    @Test func AFaceTowardTheLightIsBrighterThanOneAwayFromIt()
    {
        let Toward = Face(Corners: [], Normal: [-0.4, 0.8, 0.5])
        let Away = Face(Corners: [], Normal: [0.4, -0.8, -0.5])
        #expect(Toward.Shade > Away.Shade)
        #expect(Toward.Shade <= 1 && Away.Shade >= 0.45)
    }
}
