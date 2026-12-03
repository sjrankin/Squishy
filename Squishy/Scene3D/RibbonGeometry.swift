//
//  RibbonGeometry.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

/// The Extruded Waveform Ribbon: the waveform made solid, as a row of blocks. Each block runs from the quietest to the loudest point
/// of its stretch of the sound, and has depth, so turning the view shows the waveform has body.
nonisolated enum RibbonGeometry
{
    /// How many blocks the sound is cut into.
    static let ColumnCount = 160
    /// How far the ribbon reaches to the front and to the back of the middle.
    static let HalfDepth = 0.25
    /// How far up the loudest point (1) reaches.
    static let HalfHeight = 0.5
    /// The thinnest a block is, so silence still shows as a thin line.
    static let MinimumThickness = 0.01

    /// The blocks for a waveform.
    /// - Parameter Samples: As `WaveformReader.Envelope` makes them: each stretch's highest then lowest point, from -1 to 1.
    /// - Parameter Columns: How many blocks.
    /// - Returns: Six faces for each block; none for no samples.
    static func Faces(Samples: [Float], Columns: Int = ColumnCount) -> [Face]
    {
        let Stretches = Samples.count / 2
        guard Stretches > 0, Columns > 0 else
        {
            return []
        }
        let Blocks = min(Columns, Stretches)
        var Faces = [Face]()
        Faces.reserveCapacity(Blocks * 6)
        for Block in 0 ..< Blocks
        {
            // The stretches this block covers (at least one).
            let First = Block * Stretches / Blocks
            let Last = max((Block + 1) * Stretches / Blocks, First + 1)
            var High: Float = -1
            var Low: Float = 1
            for Stretch in First ..< Last
            {
                High = max(High, Samples[Stretch * 2])
                Low = min(Low, Samples[Stretch * 2 + 1])
            }
            var Top = Double(High) * HalfHeight
            var Bottom = Double(Low) * HalfHeight
            if Top - Bottom < MinimumThickness
            {
                let Middle = (Top + Bottom) / 2
                Top = Middle + MinimumThickness / 2
                Bottom = Middle - MinimumThickness / 2
            }
            let Left = -1 + 2 * Double(Block) / Double(Blocks)
            let Right = -1 + 2 * Double(Block + 1) / Double(Blocks)
            // How loud the block is, for a touch of brightness.
            let Loudness = min(max(Double(max(abs(High), abs(Low))), 0), 1)
            Faces += Box(Left: Left, Right: Right, Bottom: Bottom, Top: Top, Loudness: Loudness)
        }
        return Faces
    }

    /// The six faces of a block.
    private static func Box(Left: Double, Right: Double, Bottom: Double, Top: Double, Loudness: Double) -> [Face]
    {
        let Front = HalfDepth
        let Back = -HalfDepth
        return [
            Face(Corners: [[Left, Bottom, Front], [Right, Bottom, Front], [Right, Top, Front], [Left, Top, Front]],
                 Normal: [0, 0, 1], Value: Loudness),
            Face(Corners: [[Left, Bottom, Back], [Right, Bottom, Back], [Right, Top, Back], [Left, Top, Back]],
                 Normal: [0, 0, -1], Value: Loudness),
            Face(Corners: [[Left, Top, Back], [Right, Top, Back], [Right, Top, Front], [Left, Top, Front]],
                 Normal: [0, 1, 0], Value: Loudness),
            Face(Corners: [[Left, Bottom, Back], [Right, Bottom, Back], [Right, Bottom, Front], [Left, Bottom, Front]],
                 Normal: [0, -1, 0], Value: Loudness),
            Face(Corners: [[Left, Bottom, Back], [Left, Bottom, Front], [Left, Top, Front], [Left, Top, Back]],
                 Normal: [-1, 0, 0], Value: Loudness),
            Face(Corners: [[Right, Bottom, Back], [Right, Bottom, Front], [Right, Top, Front], [Right, Top, Back]],
                 Normal: [1, 0, 0], Value: Loudness),
        ]
    }

    /// The corners of the playhead: a flat sheet standing across the ribbon at a place in the sound.
    /// - Parameter Progress: How far through the sound, 0 to 1.
    static func Playhead(Progress: Double) -> [SIMD3<Double>]
    {
        let X = -1 + 2 * min(max(Progress, 0), 1)
        let Up = HalfHeight + 0.05
        let Reach = HalfDepth + 0.05
        return [[X, -Up, -Reach], [X, -Up, Reach], [X, Up, Reach], [X, Up, -Reach]]
    }
}
