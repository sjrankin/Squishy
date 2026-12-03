//
//  SphereGeometry.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import Foundation
import simd

/// The 3D Frequency Sphere: the sound wrapped around a globe. Time goes around it, like longitude, starting at the front and moving
/// to the right; pitch goes from the bottom (the lowest) to the top (the highest), like latitude; and how loud a pitch is raises the
/// surface there.
nonisolated enum SphereGeometry
{
    /// The radius where the sound is quiet.
    static let BaseRadius = 0.6
    /// How far the loudest point stands out from that.
    static let Height = 0.35
    /// The latitude of the highest pitch (and, below the equator, of the lowest), in radians. The little left over at each pole is
    /// closed with a cap, because there all the moments in time would crowd into one point.
    static let EdgeLatitude = 80.0 * .pi / 180
    /// The radius of the playhead: a little beyond the loudest point.
    static let SheetRadius = BaseRadius + Height + 0.05
    /// How many straight pieces make the playhead's curved edge.
    private static let SheetSteps = 32

    /// The point at a place in the sound (longitude) and a latitude, a distance from the middle.
    static func Point(Progress: Double, Latitude: Double, Radius: Double) -> SIMD3<Double>
    {
        let Longitude = Progress * 2 * .pi
        return SIMD3(sin(Longitude) * cos(Latitude), sin(Latitude), cos(Longitude) * cos(Latitude)) * Radius
    }

    /// The globe for a spectrogram.
    /// - Returns: A four-sided face for each cell between neighboring points, and three-sided ones for the caps; none if the grid has
    ///   fewer than two points each way.
    static func Faces(_ Grid: Spectrogram) -> [Face]
    {
        guard Grid.Columns > 1, Grid.Rows > 1 else
        {
            return []
        }
        func Progress(_ Column: Int) -> Double
        {
            Double(Column) / Double(Grid.Columns - 1)
        }
        func Corner(_ Column: Int, _ Row: Int) -> SIMD3<Double>
        {
            Point(Progress: Progress(Column), Latitude: EdgeLatitude * (2 * Double(Row) / Double(Grid.Rows - 1) - 1),
                  Radius: BaseRadius + Height * Double(Grid.Value(Column: Column, Row: Row)))
        }
        var Faces = [Face]()
        Faces.reserveCapacity((Grid.Columns - 1) * (Grid.Rows + 1))
        for Column in 0 ..< Grid.Columns - 1
        {
            for Row in 0 ..< Grid.Rows - 1
            {
                let Corners = [Corner(Column, Row), Corner(Column + 1, Row), Corner(Column + 1, Row + 1), Corner(Column, Row + 1)]
                let Value = (Grid.Value(Column: Column, Row: Row) + Grid.Value(Column: Column + 1, Row: Row)
                             + Grid.Value(Column: Column + 1, Row: Row + 1) + Grid.Value(Column: Column, Row: Row + 1)) / 4
                Faces.append(Face(OutwardFacing: Corners, Value: Double(Value)))
            }
        }
        // The caps: from the middle of each pole to the edge row nearest it, which they match in color.
        for (Row, Sign) in [(0, -1.0), (Grid.Rows - 1, 1.0)]
        {
            let Mean = (0 ..< Grid.Columns).reduce(0.0){$0 + Double(Grid.Value(Column: $1, Row: Row))} / Double(Grid.Columns)
            let Pole = SIMD3<Double>(0, Sign * (BaseRadius + Height * Mean), 0)
            for Column in 0 ..< Grid.Columns - 1
            {
                let Value = Double(Grid.Value(Column: Column, Row: Row) + Grid.Value(Column: Column + 1, Row: Row)) / 2
                Faces.append(Face(Corners: [Pole, Corner(Column, Row), Corner(Column + 1, Row)], Normal: [0, Sign, 0], Value: Value))
            }
        }
        return Faces
    }

    /// The playhead: a flat half circle standing out from the axis, past the surface, at a place in the sound.
    /// - Parameter Progress: How far through the sound, 0 to 1.
    static func Playhead(Progress: Double) -> PlayheadSheet
    {
        let Place = min(max(Progress, 0), 1)
        let Corners = (0 ... SheetSteps).map
        {
            Point(Progress: Place, Latitude: .pi * (Double($0) / Double(SheetSteps) - 0.5), Radius: SheetRadius)
        }
        let Longitude = Place * 2 * .pi
        return PlayheadSheet(Corners: Corners, Normal: SIMD3(cos(Longitude), 0, -sin(Longitude)))
    }
}
