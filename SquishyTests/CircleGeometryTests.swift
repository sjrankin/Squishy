//
//  CircleGeometryTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import CoreGraphics
@testable import Squishy
import Testing

struct CircleGeometryTests
{
    /// Wider than tall: the circle is set by the height, so its outer radius is 100 and its middle (200, 104).
    private let Geometry = CircleGeometry(Size: CGSize(width: 400, height: 208))

    @Test func TheCircleIsRoundAndFillsTheShorterSide()
    {
        #expect(Geometry.OuterRadius == 100)
        #expect(Geometry.Center == CGPoint(x: 200, y: 104))
        #expect(CircleGeometry(Size: CGSize(width: 208, height: 400)).OuterRadius == 100)
    }

    @Test func TimeGoesClockwiseFromTheTop()
    {
        let Quarters = [(0.0, CGPoint(x: 200, y: 4)), (0.25, CGPoint(x: 300, y: 104)),
                        (0.5, CGPoint(x: 200, y: 204)), (0.75, CGPoint(x: 100, y: 104))]
        for (Progress, Expected) in Quarters
        {
            let Point = Geometry.Point(Progress: Progress, Radius: 100)
            #expect(abs(Point.x - Expected.x) < 1e-9 && abs(Point.y - Expected.y) < 1e-9)
        }
    }

    @Test func AClickGivesTheTimeInThatDirection() throws
    {
        for Progress in [0.0, 0.1, 0.25, 0.5, 0.6, 0.75, 0.99]
        {
            for Radius in [25.0, 60, 100]
            {
                let Found = try #require(Geometry.Progress(At: Geometry.Point(Progress: Progress, Radius: Radius)))
                #expect(abs(Found - Progress) < 1e-9)
            }
        }
    }

    @Test func AClickOffTheRingMeansNoPlace()
    {
        // The very middle, deep in the hole, and well outside.
        #expect(Geometry.Progress(At: Geometry.Center) == nil)
        #expect(Geometry.Progress(At: Geometry.Point(Progress: 0.3, Radius: 5)) == nil)
        #expect(Geometry.Progress(At: CGPoint(x: 10, y: 104)) == nil)
        #expect(CircleGeometry(Size: .zero).Progress(At: .zero) == nil)
    }

    @Test func LowPitchesAreInsideAndHighOnesOutside()
    {
        #expect(Geometry.Radius(Edge: 0, Rows: 48) == Geometry.InnerRadius)
        #expect(Geometry.Radius(Edge: 48, Rows: 48) == Geometry.OuterRadius)
        #expect(Geometry.Radius(Edge: 10, Rows: 48) < Geometry.Radius(Edge: 11, Rows: 48))
    }

    @Test func OnlyTheFlatViewsTakeAClickAsAPlace() throws
    {
        let Size = CGSize(width: 400, height: 208)
        let Right = CGPoint(x: 280, y: 104)
        #expect(try abs(#require(WaveformStyle.Circle.Progress(AtClick: Right, In: Size)) - 0.25) < 1e-9)
        #expect(try abs(#require(WaveformStyle.Flat.Progress(AtClick: Right, In: Size)) - 279.0 / 398) < 1e-9)
        #expect(WaveformStyle.Ribbon.Progress(AtClick: Right, In: Size) == nil)
        #expect(WaveformStyle.Surface.Progress(AtClick: Right, In: Size) == nil)
    }

    @Test func QuietIsBlueAndLoudIsRed()
    {
        #expect(LoudnessColor.Hue(0) == 0.68)
        #expect(LoudnessColor.Hue(1) == 0)
        #expect(LoudnessColor.Hue(2) == 0)
    }
}
