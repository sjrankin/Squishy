//
//  PlayheadOcclusionTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import simd
@testable import Squishy
import Testing

struct PlayheadOcclusionTests
{
    /// The parts in front of a sheet standing across the scene at `x`, for a viewer off to one side.
    private func InFront(_ Faces: [Face], SheetX: Double, ViewerX: Double) -> [Face]
    {
        let Sheet = PlayheadSheet(Corners: [[SheetX, 0, 0]], Normal: [1, 0, 0])
        return PlayheadOcclusion.InFront(Faces, Of: Sheet, Viewer: [ViewerX, 0, 0])
    }

    /// A flat square facing the front, from one place across the scene to another.
    private func Square(From Left: Double, To Right: Double) -> Face
    {
        Face(Corners: [[Left, 0, 0], [Right, 0, 0], [Right, 0.2, 0], [Left, 0.2, 0]], Normal: [0, 0, 1], Value: 0.5)
    }

    @Test func OnlyWhatIsOnTheViewersSideIsInFrontOfTheSheet()
    {
        let Faces = [Square(From: -0.8, To: -0.6), Square(From: 0.6, To: 0.8)]
        let FromTheRight = InFront(Faces, SheetX: 0, ViewerX: 2)
        #expect(FromTheRight == [Faces[1]])
        let FromTheLeft = InFront(Faces, SheetX: 0, ViewerX: -2)
        #expect(FromTheLeft == [Faces[0]])
    }

    @Test func AFaceCrossingTheSheetIsCutAtIt()
    {
        let Front = InFront([Square(From: -0.5, To: 0.5)], SheetX: 0.25, ViewerX: 2)
        #expect(Front.count == 1)
        let Across = Front.first?.Corners.map(\.x) ?? []
        #expect(Across.count == 4)
        #expect(abs((Across.min() ?? 0) - 0.25) < 1e-9)
        #expect(abs((Across.max() ?? 0) - 0.5) < 1e-9)
        // It keeps its color and lighting.
        #expect(Front.first?.Value == 0.5)
        #expect(Front.first?.Normal == [0, 0, 1])
    }

    @Test func AFaceOnlyTouchingTheSheetFromBehindIsNotInFront()
    {
        #expect(InFront([Square(From: -0.5, To: 0)], SheetX: 0, ViewerX: 2).isEmpty)
    }

    @Test func MoreOfTheShapeIsInFrontAsTheSheetMovesAwayFromTheViewer()
    {
        let Faces = RibbonGeometry.Faces(Samples: (0 ..< 40).flatMap{_ in [0.5, -0.5]}, Columns: 20)
        let Counts = [0.9, 0.5, 0.1].map
        {
            InFront(Faces, SheetX: RibbonGeometry.Playhead(Progress: $0)[0].x, ViewerX: 2).count
        }
        #expect(Counts[0] < Counts[1])
        #expect(Counts[1] < Counts[2])
    }
}
