//
//  WaveformShape.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import CoreGraphics
import SwiftUI

/// The line of a waveform, across the whole of the space it is given: the samples if there are any, otherwise a sine wave. It is
/// scaled to that space and never asks for more or less. Drawn with `strokeBorder`, even the thickness of the line stays inside it.
nonisolated struct WaveformShape: InsettableShape
{
    /// The samples to draw, each from -1 (bottom) to 1 (top). `nil` or empty draws the sine wave.
    var Samples: [Float]?

    /// Where the sine wave starts, as a fraction of a wave, 0 to 1. Increasing it moves the waves to the right, so changing it
    /// steadily makes them travel across the space. Not used for samples.
    var Phase: Double = 0

    /// How far in from the edges of its space the line is drawn (set by `strokeBorder`, to half the line's thickness).
    var Inset: CGFloat = 0

    /// How many whole sine waves fit across the space, so each one is this fraction of its width.
    static let SineWaves: CGFloat = 15

    func path(in Rect: CGRect) -> Path
    {
        Path
        {
            Line in
            Line.addLines(Self.Points(Samples: Samples, In: Rect.insetBy(dx: Inset, dy: Inset), Phase: Phase))
        }
    }

    /// The phase of a sine wave that moves steadily: how far along a wave it is at a moment.
    /// - Parameter Time: Seconds, from any fixed starting point (such as `Date.timeIntervalSinceReferenceDate`).
    /// - Parameter WavesPerSecond: How many waves pass a point each second.
    /// - Returns: 0 to 1 (not including 1).
    static func Phase(At Time: Double, WavesPerSecond: Double) -> Double
    {
        let Turns = (Time * WavesPerSecond).truncatingRemainder(dividingBy: 1)
        return Turns < 0 ? Turns + 1 : Turns
    }

    func inset(by Amount: CGFloat) -> WaveformShape
    {
        var Moved = self
        Moved.Inset += Amount
        return Moved
    }

    /// The points the line goes through, left to right.
    /// - Parameter Samples: The samples, each from -1 to 1 (values beyond are clipped). `nil` or empty for the sine wave.
    /// - Parameter Rect: The space to draw in. The middle of its height is 0; its top is 1 and its bottom is -1.
    /// - Parameter Phase: Where the sine wave starts, as a fraction of a wave; a larger phase moves it to the right.
    /// - Returns: For the sine wave, a point for every point of width. For samples, one for each sample, spread evenly across the
    ///   width; or, if there are more than two for each point of width, the highest and lowest of each point's samples.
    static func Points(Samples: [Float]?, In Rect: CGRect, Phase: Double = 0) -> [CGPoint]
    {
        guard Rect.width > 0, Rect.height > 0 else
        {
            return []
        }
        let Half = Rect.height / 2
        // SwiftUI's y goes down, so a higher value is a smaller y.
        func Y(_ Value: CGFloat) -> CGFloat
        {
            Rect.midY - min(max(Value, -1), 1) * Half
        }
        guard let Samples, !Samples.isEmpty else
        {
            let Period = Rect.width / SineWaves
            let Steps = max(Int(Rect.width.rounded(.up)), 2)
            return (0 ... Steps).map
            {
                Step in
                let X = Rect.width * CGFloat(Step) / CGFloat(Steps)
                return CGPoint(x: Rect.minX + X, y: Y(sin(2 * .pi * (X / Period - CGFloat(Phase)))))
            }
        }
        guard Samples.count > 1 else
        {
            let Level = Y(CGFloat(Samples[0]))
            return [CGPoint(x: Rect.minX, y: Level), CGPoint(x: Rect.maxX, y: Level)]
        }
        let Columns = max(Int(Rect.width.rounded(.up)), 2)
        guard Samples.count > Columns * 2 else
        {
            let Last = CGFloat(Samples.count - 1)
            return Samples.indices.map
            {
                Index in
                CGPoint(x: Rect.minX + Rect.width * CGFloat(Index) / Last, y: Y(CGFloat(Samples[Index])))
            }
        }
        // More samples than could be seen: each point of width shows the highest and lowest of the samples that fall in it, and the
        // line going up and down between them fills in the shape of the sound, as audio editors draw it.
        var Points = [CGPoint]()
        Points.reserveCapacity(Columns * 2)
        for Column in 0 ..< Columns
        {
            let Range = Samples[Column * Samples.count / Columns ..< (Column + 1) * Samples.count / Columns]
            let X = Rect.minX + Rect.width * CGFloat(Column) / CGFloat(Columns - 1)
            Points.append(CGPoint(x: X, y: Y(CGFloat(Range.max() ?? 0))))
            Points.append(CGPoint(x: X, y: Y(CGFloat(Range.min() ?? 0))))
        }
        return Points
    }
}
