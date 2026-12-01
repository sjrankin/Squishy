//
//  TimeStretch.swift
//  Squishy
//
//  Created by Stuart Rankin on 12/1/26.
//

import AVFoundation
import CoreMedia
import Foundation

/// Copies the audio track of a media file into a new M4A file.
final class TimeStretch
{
    /// Reads the first audio track of `input` and exports it to `output` as M4A.
    ///
    /// - Note: `scale` is not used yet; the exported audio has the same duration as the input.
    /// - Parameters:
    ///   - input: The URL of the source media file.
    ///   - output: The URL to write the M4A file to. Nothing may already exist at this URL.
    ///   - scale: The intended time scale factor.
    /// - Throws: `SquishyError` if the input has no audio track or the export can't be set up,
    ///   or any error from AVFoundation while loading or exporting.
    func scale(input: URL, output: URL, by scale: Double) async throws
    {
        let asset = AVURLAsset(url: input)
        let composition = AVMutableComposition()

        let sourceTrack: AVAssetTrack?
        do
        {
            sourceTrack = try await asset.loadTracks(withMediaType: .audio).first
        }
        catch
        {
            throw SquishyError("Error loading tracks")
        }

        guard let sourceTrack else
        {
            throw SquishyError("The input file has no audio track")
        }

        guard let compositionTrack = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid) else
        {
            throw SquishyError("Unable to create an audio track")
        }

        let duration = try await asset.load(.duration)
        let range = CMTimeRange(start: .zero, duration: duration)

        try compositionTrack.insertTimeRange(range, of: sourceTrack, at: .zero)

        let NewDuration = CMTimeMultiplyByFloat64(duration, multiplier: scale)
        compositionTrack.scaleTimeRange(range, toDuration: NewDuration)
        
        guard let exporter = AVAssetExportSession(asset: composition,
                                                  presetName: AVAssetExportPresetAppleM4A) else
        {
            throw SquishyError("Unable to create an export session")
        }

        try await exporter.export(to: output, as: .m4a)
    }
}
