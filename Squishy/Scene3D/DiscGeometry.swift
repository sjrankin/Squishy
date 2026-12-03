//
//  DiscGeometry.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import Foundation

/// The 3D Frequency Circle: the Frequency Circle lying flat, as a landscape. Time goes around it, clockwise seen from above, starting
/// at the back; pitch goes outward, from the lowest at the edge of the hole to the highest at the rim; and the height is how loud.
nonisolated enum DiscGeometry
{
    /// The radius of the rim: the highest pitch.
    static let OuterRadius = 1.0
    /// The radius of the hole in the middle: the lowest pitch.
    static let InnerRadius = 0.2
    /// How tall the loudest point is, above the floor.
    static let Height = 0.5
    /// The height of the floor, where the sound is quiet.
    static let Floor = -0.25
    /// How far the playhead reaches past the rim and above the loudest point.
    static let SheetMargin = 0.05

    /// The point at a place in the sound, a distance from the middle, at a height.
    static func Point(Progress: Double, Radius: Double, Y: Double) -> SIMD3<Double>
    {
        let Angle = Progress * 2 * .pi
        // From the back (-z), turning toward the right (+x): clockwise seen from above.
        return SIMD3(sin(Angle) * Radius, Y, -cos(Angle) * Radius)
    }

    /// The landscape for a spectrogram.
    /// - Returns: A four-sided face for each cell between neighboring points; none if the grid has fewer than two points each way.
    static func Faces(_ Grid: Spectrogram) -> [Face]
    {
        guard Grid.Columns > 1, Grid.Rows > 1 else
        {
            return []
        }
        func Corner(_ Column: Int, _ Row: Int) -> SIMD3<Double>
        {
            Point(Progress: Double(Column) / Double(Grid.Columns - 1),
                  Radius: InnerRadius + (OuterRadius - InnerRadius) * Double(Row) / Double(Grid.Rows - 1),
                  Y: Floor + Height * Double(Grid.Value(Column: Column, Row: Row)))
        }
        var Faces = [Face]()
        Faces.reserveCapacity((Grid.Columns - 1) * (Grid.Rows - 1))
        for Column in 0 ..< Grid.Columns - 1
        {
            for Row in 0 ..< Grid.Rows - 1
            {
                let Corners = [Corner(Column, Row), Corner(Column + 1, Row), Corner(Column + 1, Row + 1), Corner(Column, Row + 1)]
                let Value = Corners.reduce(0.0){$0 + ($1.y - Floor) / Height} / 4
                Faces.append(Face(UpwardFacing: Corners, Value: Value))
            }
        }
        return Faces
    }

    /// The playhead: a flat sheet standing from the hole out past the rim, at a place in the sound.
    /// - Parameter Progress: How far through the sound, 0 to 1.
    static func Playhead(Progress: Double) -> PlayheadSheet
    {
        let Place = min(max(Progress, 0), 1)
        let Top = Floor + Height + SheetMargin
        let Reach = OuterRadius + SheetMargin
        let Angle = Place * 2 * .pi
        return PlayheadSheet(Corners: [Point(Progress: Place, Radius: InnerRadius, Y: Floor),
                                       Point(Progress: Place, Radius: Reach, Y: Floor),
                                       Point(Progress: Place, Radius: Reach, Y: Top),
                                       Point(Progress: Place, Radius: InnerRadius, Y: Top)],
                             // Square to the line from the middle outward.
                             Normal: SIMD3(cos(Angle), 0, sin(Angle)))
    }
}
