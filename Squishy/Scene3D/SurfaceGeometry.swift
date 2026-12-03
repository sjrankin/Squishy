//
//  SurfaceGeometry.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

/// The Frequency Surface: how loud each pitch is, over time, as a landscape. Time runs left to right (as in the flat waveform), pitch
/// runs from the front (the lowest) to the back (the highest), and the height is how loud.
nonisolated enum SurfaceGeometry
{
    /// How tall the loudest point is, above the floor.
    static let Height = 0.6
    /// The height of the floor, where the sound is quiet.
    static let Floor = -0.3
    /// The most points in time, and bands of pitch, of the coarser landscape drawn while the view is being turned. It has about a
    /// quarter of the cells, so turning keeps up with the pointer.
    static let TurningColumns = 64
    static let TurningRows = 24

    /// The landscape for a spectrogram.
    /// - Returns: A four-sided face for each cell between neighboring points; none if the grid has fewer than two points each way.
    static func Faces(_ Grid: Spectrogram) -> [Face]
    {
        guard Grid.Columns > 1, Grid.Rows > 1 else
        {
            return []
        }
        func Point(_ Column: Int, _ Row: Int) -> SIMD3<Double>
        {
            SIMD3(-1 + 2 * Double(Column) / Double(Grid.Columns - 1),
                  Floor + Height * Double(Grid.Value(Column: Column, Row: Row)),
                  0.5 - Double(Row) / Double(Grid.Rows - 1))
        }
        var Faces = [Face]()
        Faces.reserveCapacity((Grid.Columns - 1) * (Grid.Rows - 1))
        for Column in 0 ..< Grid.Columns - 1
        {
            for Row in 0 ..< Grid.Rows - 1
            {
                let Corners = [Point(Column, Row), Point(Column + 1, Row), Point(Column + 1, Row + 1), Point(Column, Row + 1)]
                // The cell's color is its average height, from 0 to 1.
                let Value = Corners.reduce(0.0){$0 + ($1.y - Floor) / Height} / 4
                Faces.append(Face(UpwardFacing: Corners, Value: Value))
            }
        }
        return Faces
    }

    /// The corners of the playhead: a flat sheet standing across the landscape at a place in the sound.
    /// - Parameter Progress: How far through the sound, 0 to 1.
    static func Playhead(Progress: Double) -> [SIMD3<Double>]
    {
        let X = -1 + 2 * min(max(Progress, 0), 1)
        let Top = Floor + Height + 0.05
        return [[X, Floor, -0.5], [X, Floor, 0.5], [X, Top, 0.5], [X, Top, -0.5]]
    }
}
