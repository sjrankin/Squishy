//
//  FrequencyCircleCanvas.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import SwiftUI

/// Draws a spectrogram as a ring: a cell for each point in time (around) and band of pitch (outward), colored by how loud it is. It
/// is drawn again only when the spectrogram or the size changes, not as the playhead moves.
struct FrequencyCircleCanvas: View
{
    let Grid: Spectrogram

    var body: some View
    {
        Canvas
        {
            Context, Size in
            guard !Grid.IsEmpty else
            {
                return
            }
            let Geometry = CircleGeometry(Size: Size)
            for Column in 0 ..< Grid.Columns
            {
                let From = Angle(radians: CircleGeometry.Angle(Progress: Double(Column) / Double(Grid.Columns)))
                let To = Angle(radians: CircleGeometry.Angle(Progress: Double(Column + 1) / Double(Grid.Columns)))
                for Row in 0 ..< Grid.Rows
                {
                    var Cell = Path()
                    // Along the outer edge one way, and back along the inner edge. Angles that grow go clockwise on the screen.
                    Cell.addArc(center: Geometry.Center, radius: Geometry.Radius(Edge: Row + 1, Rows: Grid.Rows),
                                startAngle: From, endAngle: To, clockwise: false)
                    Cell.addArc(center: Geometry.Center, radius: Geometry.Radius(Edge: Row, Rows: Grid.Rows),
                                startAngle: To, endAngle: From, clockwise: true)
                    Cell.closeSubpath()
                    let Fill = LoudnessColor.For(Double(Grid.Value(Column: Column, Row: Row)))
                    Context.fill(Cell, with: .color(Fill))
                    // Drawn again around the edge in its own color, which closes the hairline gaps between neighboring cells.
                    Context.stroke(Cell, with: .color(Fill), lineWidth: 0.5)
                }
            }
        }
    }
}
