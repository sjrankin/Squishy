//
//  RollingMean.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/2/26.
//

/// A rolling (moving) mean of a run of values.
nonisolated enum RollingMean
{
    /// Replaces each value with the mean of itself and the values before it, starting at the first value and going to the last.
    ///
    /// Each result is the mean of up to `Window` values: the value and the `Window - 1` before it. The first results have fewer
    /// values behind them, so they are the mean of however many there are.
    /// - Parameter Values: The values, such as one channel's samples.
    /// - Parameter Window: How many values are averaged (the sample size). 1 or less leaves the values as they are.
    /// - Returns: The means, as many as there were values.
    static func Apply(to Values: [Float], Window: Int) -> [Float]
    {
        guard Window > 1, !Values.isEmpty else
        {
            return Values
        }
        var Means = [Float](repeating: 0, count: Values.count)
        // A running sum, added to and taken from as the window moves along, so the work is one step per value however big the
        // window is. In Double, so the sum of a long file does not lose the small values.
        var Sum = 0.0
        for Index in Values.indices
        {
            Sum += Double(Values[Index])
            if Index >= Window
            {
                Sum -= Double(Values[Index - Window])
            }
            Means[Index] = Float(Sum / Double(min(Index + 1, Window)))
        }
        return Means
    }
}
