//
//  WaveformShapeTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import CoreGraphics
import Foundation
@testable import Squishy
import SwiftUI
import Testing

struct WaveformShapeTests
{
    private let Space = CGRect(x: 0, y: 0, width: 600, height: 100)

    @Test func WithNoSamplesItIsASineWaveAcrossTheWidth()
    {
        let Points = WaveformShape.Points(Samples: nil, In: Space)
        #expect(Points.first?.x == 0)
        #expect(Points.last?.x == 600)
        #expect(abs((Points.first?.y ?? 0) - 50) < 0.001)
    }

    @Test func TheSinePeriodIsAFifteenthOfTheWidth()
    {
        // 600 wide, so a period is 40: the first peak (the top, y 0) is a quarter of a period in, at x 10, and the first trough
        // (the bottom, y 100) at x 30.
        let Points = WaveformShape.Points(Samples: nil, In: Space)
        let Peak = Points.first{abs($0.x - 10) < 0.001}
        let Trough = Points.first{abs($0.x - 30) < 0.001}
        #expect(abs((Peak?.y ?? -1) - 0) < 0.001)
        #expect(abs((Trough?.y ?? -1) - 100) < 0.001)
    }

    @Test func TheSineHasFifteenWaves()
    {
        // Each wave crosses the middle going up once.
        let Points = WaveformShape.Points(Samples: nil, In: Space)
        let Rises = zip(Points, Points.dropFirst()).filter{$0.y >= 50 && $1.y < 50}.count
        #expect(Rises == 15)
    }

    @Test func EmptySamplesAlsoGiveTheSine()
    {
        #expect(WaveformShape.Points(Samples: [], In: Space) == WaveformShape.Points(Samples: nil, In: Space))
    }

    @Test func SamplesAreSpreadAcrossTheWidth()
    {
        let Points = WaveformShape.Points(Samples: [1, 0, -1, 2], In: Space)
        #expect(Points == [CGPoint(x: 0, y: 0), CGPoint(x: 200, y: 50), CGPoint(x: 400, y: 100), CGPoint(x: 600, y: 0)])
    }

    @Test func ManySamplesShowEachPointsHighAndLow()
    {
        // 6000 samples across 600 points: ten for each point, alternating 1 and -1, so every point reaches the top and the bottom.
        let Samples = (0 ..< 6_000).map{Float($0 % 2 == 0 ? 1 : -1)}
        let Points = WaveformShape.Points(Samples: Samples, In: Space)
        #expect(Points.count == 1_200)
        #expect(Points.enumerated().allSatisfy{$0.offset % 2 == 0 ? $0.element.y == 0 : $0.element.y == 100})
    }

    @Test func ManySamplesAreThinnedToTwicePerPoint()
    {
        let Samples = [Float](repeating: 0, count: 100_000)
        let Points = WaveformShape.Points(Samples: Samples, In: Space)
        #expect(Points.count <= 1_300)
        #expect(Points.count >= 1_000)
    }

    @Test func TheLineStaysInsideItsSpace()
    {
        // Inset by half a 2-point line, as strokeBorder does: the peaks and troughs stay a point inside the space.
        let Bounds = WaveformShape(Samples: nil).inset(by: 1).path(in: Space).boundingRect
        #expect(abs(Bounds.minY - 1) < 0.01)
        #expect(abs(Bounds.maxY - 99) < 0.01)
        #expect(abs(Bounds.minX - 1) < 0.01)
        #expect(abs(Bounds.maxX - 599) < 0.01)
    }

    @Test func APhaseMovesTheSineToTheRight()
    {
        // A quarter of a wave (10 points of a 40-point period) later, the peak that was at x 10 is at x 20.
        let Points = WaveformShape.Points(Samples: nil, In: Space, Phase: 0.25)
        let Peak = Points.first{abs($0.x - 20) < 0.001}
        #expect(abs((Peak?.y ?? -1) - 0) < 0.001)
        // A whole wave later, it looks the same as at the start.
        let Whole = WaveformShape.Points(Samples: nil, In: Space, Phase: 1)
        let Start = WaveformShape.Points(Samples: nil, In: Space)
        #expect(zip(Whole, Start).allSatisfy{abs($0.y - $1.y) < 0.001})
    }

    @Test func ThePhaseFollowsTheClock()
    {
        #expect(WaveformShape.Phase(At: 0, WavesPerSecond: 1) == 0)
        #expect(abs(WaveformShape.Phase(At: 10.25, WavesPerSecond: 1) - 0.25) < 1e-9)
        #expect(abs(WaveformShape.Phase(At: 1.5, WavesPerSecond: 0.5) - 0.75) < 1e-9)
        #expect(abs(WaveformShape.Phase(At: -0.25, WavesPerSecond: 1) - 0.75) < 1e-9)
    }

    @Test func ThePhaseDoesNotMoveSamples()
    {
        #expect(WaveformShape.Points(Samples: [1, -1], In: Space, Phase: 0.5) == WaveformShape.Points(Samples: [1, -1], In: Space))
    }

    @Test func NoSpaceDrawsNothing()
    {
        #expect(WaveformShape.Points(Samples: nil, In: .zero).isEmpty)
    }
}
