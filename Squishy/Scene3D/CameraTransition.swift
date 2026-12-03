//
//  CameraTransition.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

import Foundation

/// A smooth move of the camera from one view to another: it starts gently, is quickest half way, and settles gently.
nonisolated struct CameraTransition: Equatable, Sendable
{
    let From: SceneCamera
    let To: SceneCamera
    /// When the move began.
    var Began = ContinuousClock.now

    /// How long a move takes, in seconds.
    static let Seconds = 1.0

    /// The camera part way through the move.
    /// - Parameter Elapsed: Seconds since it began. At 0 or less the camera is at the start; from `Seconds` on it is at the end.
    func Camera(After Elapsed: Double) -> SceneCamera
    {
        let Time = min(max(Elapsed / Self.Seconds, 0), 1)
        guard Time < 1 else
        {
            return To
        }
        // Eased: level at both ends.
        let Part = Time * Time * (3 - 2 * Time)
        // The short way round: a view turned several times over does not spin all the way back.
        let Turn = (To.Yaw - From.Yaw).remainder(dividingBy: 2 * .pi)
        // Ending at the target's angle, whichever whole turn the start was on.
        let FirstYaw = To.Yaw - Turn
        // The zoom changes by an even ratio, so zooming in and out look equally quick.
        let Zoom = From.Zoom * pow(To.Zoom / From.Zoom, Part)
        return SceneCamera(Yaw: FirstYaw + Turn * Part, Pitch: From.Pitch + (To.Pitch - From.Pitch) * Part, Zoom: Zoom)
    }
}
