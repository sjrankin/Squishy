//
//  PlayheadOcclusion.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import simd

/// Works out which parts of a 3D shape are in front of the playhead's sheet, so the sheet can stand inside the shape instead of
/// floating over it.
///
/// The sheet is flat, so wherever a line of sight goes through it, whatever is on the viewer's side of its plane is in front of it
/// and whatever is on the other side is behind. Drawing the shape, then the sheet, then the front parts again puts it in its place.
nonisolated enum PlayheadOcclusion
{
    /// The parts of the faces on the viewer's side of the sheet's plane. Faces that cross it are cut there.
    /// - Parameter Faces: The shape.
    /// - Parameter Sheet: Where the sheet stands.
    /// - Parameter Viewer: Where the viewer is (`SceneCamera.Position`).
    static func InFront(_ Faces: [Face], Of Sheet: PlayheadSheet, Viewer: SIMD3<Double>) -> [Face]
    {
        let Side: Double = Sheet.Distance(To: Viewer) > 0 ? 1 : -1
        let Slight = 1e-9
        return Faces.compactMap
        {
            Face in
            // How far each corner is on the viewer's side; below 0 is behind the sheet.
            let Reach = Face.Corners.map{Sheet.Distance(To: $0) * Side}
            guard let Most = Reach.max(), let Least = Reach.min(), Most > Slight else
            {
                return nil
            }
            if Least >= -Slight
            {
                return Face
            }
            var Cut = Face
            Cut.Corners = []
            for Index in Face.Corners.indices
            {
                let Next = (Index + 1) % Face.Corners.count
                if Reach[Index] >= 0
                {
                    Cut.Corners.append(Face.Corners[Index])
                }
                // An edge that goes through the sheet is cut where it does.
                if (Reach[Index] >= 0) != (Reach[Next] >= 0)
                {
                    let Share = Reach[Index] / (Reach[Index] - Reach[Next])
                    Cut.Corners.append(Face.Corners[Index] + (Face.Corners[Next] - Face.Corners[Index]) * Share)
                }
            }
            return Cut
        }
    }
}
