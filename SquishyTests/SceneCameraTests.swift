//
//  SceneCameraTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import CoreGraphics
import simd
@testable import Squishy
import Testing

struct SceneCameraTests
{
    private let Size = CGSize(width: 600, height: 300)
    private let Straight = SceneCamera(Yaw: 0, Pitch: 0)

    /// Where the corners of a style's box land: the left, right, top and bottom of them.
    private func Extent(_ Camera: SceneCamera, _ Style: WaveformStyle, In Space: CGSize) -> CGRect
    {
        let Framing = SceneFraming(Camera: Camera, Style: Style, Size: Space)
        let Points = SceneBox.For(Style).Corners.map{Framing.Project($0).Point}
        let Left = Points.map(\.x).min() ?? 0
        let Top = Points.map(\.y).min() ?? 0
        return CGRect(x: Left, y: Top, width: (Points.map(\.x).max() ?? 0) - Left, height: (Points.map(\.y).max() ?? 0) - Top)
    }

    @Test func TheMiddleOfTheRibbonIsTheMiddleOfTheSpace()
    {
        let Middle = SceneFraming(Camera: Straight, Style: .Ribbon, Size: Size).Project([0, 0, 0])
        #expect(abs(Middle.Point.x - 300) < 0.001)
        #expect(abs(Middle.Point.y - 150) < 0.001)
        #expect(Middle.Depth == SceneCamera.Distance)
    }

    @Test func RightAndUpAreRightAndUpOnTheScreen()
    {
        let Framing = SceneFraming(Camera: Straight, Style: .Ribbon, Size: Size)
        let Right = Framing.Project([1, 0, 0]).Point
        let Up = Framing.Project([0, 0.5, 0]).Point
        #expect(Right.x > 300)
        #expect(abs(Right.y - 150) < 0.001)
        // Screen coordinates grow downward.
        #expect(Up.y < 150)
    }

    @Test func NearerIsBiggerAndFurtherAway()
    {
        let Near = Straight.Look(At: [1, 0, 0.5])
        let Far = Straight.Look(At: [1, 0, -0.5])
        #expect(Near.Depth < Far.Depth)
        #expect(Near.Across > Far.Across)
    }

    @Test func TurningTheSceneAHalfTurnSwapsLeftAndRight()
    {
        let Turned = SceneCamera(Yaw: .pi, Pitch: 0).Look(At: [1, 0, 0])
        #expect(abs(Turned.Across + Straight.Look(At: [1, 0, 0]).Across) < 1e-9)
    }

    @Test func TippingTheSceneForwardShowsItsTop()
    {
        // From above, the front edge is lower on the screen than the back edge.
        let Tipped = SceneCamera(Yaw: 0, Pitch: 0.6)
        #expect(Tipped.Look(At: [0, 0, 0.5]).Up < Tipped.Look(At: [0, 0, -0.5]).Up)
    }

    @Test func TheViewerIsWhereTheNearestPartsAre()
    {
        #expect(Straight.Position == SIMD3(0, 0, SceneCamera.Distance))
        // After a quarter turn, the start of the sound (the left) is the nearest.
        let Quarter = SceneCamera(Yaw: .pi / 2, Pitch: 0)
        #expect(abs(Quarter.Position.x + SceneCamera.Distance) < 1e-9)
        #expect(Quarter.Look(At: [-1, 0, 0]).Depth < Quarter.Look(At: [1, 0, 0]).Depth)
        #expect(SceneCamera(Yaw: 0, Pitch: 0.5).Position.y > 0)
    }

    @Test func TheFurthestFacesAreDrawnFirst()
    {
        let Near = Face(Corners: [[0, 0, 0.4], [0.1, 0, 0.4], [0.1, 0.1, 0.4], [0, 0.1, 0.4]], Normal: [0, 0, 1])
        let Far = Face(Corners: [[0, 0, -0.4], [0.1, 0, -0.4], [0.1, 0.1, -0.4], [0, 0.1, -0.4]], Normal: [0, 0, 1])
        let Sorted = SceneFraming(Camera: Straight, Style: .Ribbon, Size: Size).Sorted([Near, Far])
        #expect(Sorted.count == 2)
        #expect(Sorted[0].Depth > Sorted[1].Depth)
    }

    @Test func DraggingTurnsAndTipsButNeverFlipsOver()
    {
        let Turned = Straight.Orbited(DeltaX: 100, DeltaY: 50)
        #expect(abs(Turned.Yaw - 100 * SceneCamera.RadiansPerPoint) < 1e-9)
        #expect(abs(Turned.Pitch - 50 * SceneCamera.RadiansPerPoint) < 1e-9)
        #expect(Straight.Orbited(DeltaX: 0, DeltaY: 100_000).Pitch == SceneCamera.MaximumPitch)
        #expect(Straight.Orbited(DeltaX: 0, DeltaY: -100_000).Pitch == -SceneCamera.MaximumPitch)
    }

    @Test func ZoomStaysWithinItsRange()
    {
        #expect(Straight.Zoomed(By: 1000).Zoom == SceneCamera.ZoomRange.upperBound)
        #expect(Straight.Zoomed(By: 0.0001).Zoom == SceneCamera.ZoomRange.lowerBound)
        #expect(Straight.Zoomed(By: 2).Zoom == 2)
    }

    @Test func EachStyleHasItsOwnStartingView()
    {
        #expect(SceneCamera.Starting(For: .Ribbon) == SceneCamera.Ribbon)
        #expect(SceneCamera.Starting(For: .Surface) == SceneCamera.Surface)
    }

    @Test func EachShapeFillsTheSpaceFromItsStartingViewWhateverItsShape()
    {
        for Space in [CGSize(width: 600, height: 300), CGSize(width: 1400, height: 200), CGSize(width: 256, height: 110),
                      CGSize(width: 400, height: 900)]
        {
            for Style in [WaveformStyle.Ribbon, .Surface]
            {
                let Filled = Extent(.Starting(For: Style), Style, In: Space)
                #expect(abs(Filled.width - Space.width * SceneFraming.Fill) < 0.001)
                #expect(abs(Filled.height - Space.height * SceneFraming.Fill) < 0.001)
                #expect(abs(Filled.midX - Space.width / 2) < 0.001)
                #expect(abs(Filled.midY - Space.height / 2) < 0.001)
            }
        }
    }

    @Test func MakingTheWindowWiderMakesTheShapeWiderAndNoTaller()
    {
        let Narrow = Extent(.Surface, .Surface, In: CGSize(width: 400, height: 200))
        let Wide = Extent(.Surface, .Surface, In: CGSize(width: 800, height: 200))
        #expect(abs(Wide.width - 2 * Narrow.width) < 0.001)
        #expect(abs(Wide.height - Narrow.height) < 0.001)
    }

    @Test func TurnedAnyWayTheShapeStaysInTheSpace()
    {
        for Style in [WaveformStyle.Ribbon, .Surface]
        {
            for Yaw in stride(from: -3.0, through: 3.0, by: 0.5)
            {
                for Pitch in stride(from: -1.4, through: 1.4, by: 0.35)
                {
                    let Seen = Extent(SceneCamera(Yaw: Yaw, Pitch: Pitch), Style, In: Size)
                    #expect(Seen.minX >= -0.001 && Seen.maxX <= Size.width + 0.001)
                    #expect(Seen.minY >= -0.001 && Seen.maxY <= Size.height + 0.001)
                }
            }
        }
    }

    @Test func ZoomingMakesTheShapeBigger()
    {
        let Zoomed = Extent(SceneCamera.Ribbon.Zoomed(By: 2), .Ribbon, In: Size)
        #expect(abs(Zoomed.width - 2 * Extent(.Ribbon, .Ribbon, In: Size).width) < 0.001)
    }

    @Test func EveryStyleIsNamedAndOnlyTheFlatOneIsNotThreeD()
    {
        #expect(WaveformStyle.allCases.map(\.Title) == ["2D Waveform", "2D Frequency Circle", "Extruded Waveform Ribbon", "Frequency Surface",
                                                      "3D Frequency Circle", "3D Frequency Sphere"])
        #expect(WaveformStyle.allCases.map(\.IsThreeD) == [false, false, true, true, true, true])
    }
}
