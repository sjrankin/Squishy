//
//  AudioPlayback.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation
import Observation
import UniformTypeIdentifiers

/// The audio file the user dropped on the window: its waveform, and playing it with the Play and Pause buttons.
@MainActor
@Observable
final class AudioPlayback
{
    /// True while audio is playing.
    private(set) var IsPlaying = false

    /// True to start again from the beginning each time the sound plays to its end, until paused. It is a setting of the player, so
    /// it stays as it is when a file is cleared or another dropped.
    var Repeats = false

    /// The audio file to play, or `nil` until one is dropped.
    private(set) var File: URL? = nil

    /// The file's waveform, as made by `WaveformReader.Envelope`: `nil` until it has been read (or with no file).
    private(set) var Samples: [Float]? = nil

    /// The sample size of the rolling mean now applied to the sound, or `nil` while the original, unaltered sound is the one shown
    /// and played.
    private(set) var Rolling: Int? = nil

    /// What has been typed in the sample size box. It is emptied when the rolling mean is cleared: by Reset, by Clear, or by another
    /// file being dropped.
    var SampleSizeText = ""

    /// True from asking for a rolling mean until its waveform arrives.
    private(set) var IsApplyingRolling = false

    /// How loud each pitch is through the sound (with any rolling mean applied), for the Frequency Surface. `nil` until it has been
    /// worked out; `AnalyzeSpectrogram()` starts that. It is empty if the sound could not be analyzed.
    private(set) var Spectrogram: Spectrogram? = nil

    /// True while the spectrogram is being worked out.
    private(set) var IsAnalyzing = false

    /// True when a sound is ready and its spectrogram has not been asked for yet, or has been thrown away because the sound changed.
    var NeedsSpectrogram: Bool
    {
        File != nil && Samples != nil && Spectrogram == nil && !IsAnalyzing
    }

    /// How long the file plays for, in seconds; 0 with no file.
    private(set) var Length: Double = 0

    /// True while the dropped file's waveform is being read, which takes a moment for a long file.
    private(set) var IsReadingWaveform = false

    /// Why the file cannot be played, if it cannot.
    private(set) var Problem: String? = nil

    /// Where playback stands while it is not playing, 0 (the start) to 1 (the end): where it was paused or the playhead was moved
    /// to, or 0. While it plays, `Progress()` works it out from the time since the sound started.
    private(set) var HeldProgress: Double = 0

    /// What the window shows where the file's name goes.
    var FileTitle: String
    {
        File?.lastPathComponent ?? "Drop Audio File on Waveform"
    }

    /// Where commands for the audio engine go. The engine is worked by `AudioEngineWorker`, away from the main thread.
    @ObservationIgnored private let Commands: AsyncStream<AudioEngineCommand>.Continuation
    @ObservationIgnored private var Worker: AudioEngineWorker? = nil
    /// How many frames the file has.
    @ObservationIgnored private var FrameCount: AVAudioFramePosition = 0
    /// Numbers each run of playing, so events about an earlier run (one that was paused or moved) are ignored.
    @ObservationIgnored private var Run = 0
    /// Where the current run of playing started, 0 to 1.
    @ObservationIgnored private var PlayingFrom: Double = 0
    /// How many times faster than normal the sound plays: the inverse of the stretch set by `SetStretch`. Observed, so the times
    /// shown follow the window as it is resized.
    private(set) var Rate: Double = 1
    /// How far the pitch is raised (or, below 0, lowered), in cents, as set by `SetPitch`.
    @ObservationIgnored private(set) var Cents: Double = 0
    /// When the current run's sound started (or its speed last changed), or `nil` until the engine says it has started.
    @ObservationIgnored private var StartedAt: ContinuousClock.Instant? = nil
    /// True while the app holds the sandbox's permission to read `File`.
    @ObservationIgnored private var HasAccess = false
    @ObservationIgnored private var Reading: Task<Void, Never>? = nil
    /// The waveform of the original sound, kept so Reset can show it again without reading the file.
    @ObservationIgnored private var OriginalSamples: [Float]? = nil
    /// Numbers each rolling mean asked for, so a waveform for one since replaced or reset is ignored.
    @ObservationIgnored private var RollingRequest = 0
    /// Numbers each spectrogram asked for, so one for a sound since changed is ignored.
    @ObservationIgnored private var SpectrogramRequest = 0

    init()
    {
        let (Stream, Continuation) = AsyncStream.makeStream(of: AudioEngineCommand.self)
        Commands = Continuation
        let Made = AudioEngineWorker
        {
            [weak self] Event in
            self?.Handle(Event)
        }
        Worker = Made
        // At the default priority, the same as the engine's own threads, so nothing waits on a lower priority.
        Task.detached(priority: .medium)
        {
            await Made.Serve(Stream)
        }
    }

    deinit
    {
        Commands.finish()
    }

    /// Takes the first file AVFoundation can read as audio, in place of the current one (which stops playing), and starts reading
    /// its waveform.
    /// - Parameter Files: The files dropped.
    /// - Returns: True if one was taken; false if none of them is audio AVFoundation can read.
    @discardableResult
    func Load(_ Files: [URL]) -> Bool
    {
        guard let Dropped = Files.first(where: Self.IsAudio) else
        {
            return false
        }
        let Granted = Dropped.startAccessingSecurityScopedResource()
        guard let Opened = try? AVAudioFile(forReading: Dropped) else
        {
            if Granted
            {
                Dropped.stopAccessingSecurityScopedResource()
            }
            return false
        }
        Close()
        File = Dropped
        HasAccess = Granted
        FrameCount = Opened.length
        Length = Self.Seconds(Frames: Opened.length, Rate: Opened.processingFormat.sampleRate)
        Problem = nil
        HeldProgress = 0
        Commands.yield(.Open(Dropped))
        IsReadingWaveform = true
        Reading = Task
        {
            let Envelope = try? await WaveformReader.Envelope(of: Dropped)
            // Only if this is still the file shown: another may have been dropped while this one was read.
            if !Task.isCancelled, File == Dropped
            {
                Samples = Envelope
                OriginalSamples = Envelope
                IsReadingWaveform = false
            }
        }
        return true
    }

    /// Starts playing the file from the playhead: where it was paused or moved to, or the start (also after playing to the end).
    func Play()
    {
        guard File != nil, !IsPlaying else
        {
            return
        }
        Run += 1
        PlayingFrom = HeldProgress < 1 ? HeldProgress : 0
        StartedAt = nil
        IsPlaying = true
        Problem = nil
        Commands.yield(.Play(From: Self.Frame(At: PlayingFrom, Of: FrameCount), Run: Run))
    }

    /// Stops playing, keeping the place so Play carries on from there.
    func Pause()
    {
        guard IsPlaying else
        {
            return
        }
        HeldProgress = Progress()
        Run += 1
        IsPlaying = false
        Commands.yield(.Stop)
    }

    /// Moves the playhead. Playing carries on from there; paused, Play starts from there.
    /// - Parameter Progress: Where to, from 0 (the start) to 1 (the end).
    func Seek(To Progress: Double)
    {
        guard File != nil else
        {
            return
        }
        let WasPlaying = IsPlaying
        IsPlaying = false
        HeldProgress = min(max(Progress, 0), 1)
        if WasPlaying
        {
            Play()
        }
    }

    /// Applies a rolling mean to the sound, from its first frame to its last: each frame becomes the mean of itself and the frames
    /// before it, up to the sample size. The altered waveform is shown, and played, as the original is. Playing carries on from the
    /// same place with the new sound. Applied to the original each time, so a second one replaces the first rather than adding to it.
    /// - Parameter Window: The sample size, in frames; 1 or more.
    func ApplyRolling(Window: Int)
    {
        guard File != nil, OriginalSamples != nil, Window > 0 else
        {
            return
        }
        ChangeSound
        {
            RollingRequest += 1
            Rolling = Window
            IsApplyingRolling = true
            InvalidateSpectrogram()
            Commands.yield(.SetRolling(Window: Window, Request: RollingRequest))
        }
    }

    /// Asks for the spectrogram of the sound, if it is needed. The result arrives later in `Spectrogram`. Does nothing if it is
    /// already there or on its way.
    func AnalyzeSpectrogram()
    {
        guard NeedsSpectrogram else
        {
            return
        }
        SpectrogramRequest += 1
        IsAnalyzing = true
        Commands.yield(.Analyze(Request: SpectrogramRequest))
    }

    /// Throws away the spectrogram, because the sound it was made from has changed.
    private func InvalidateSpectrogram()
    {
        Spectrogram = nil
        IsAnalyzing = false
        SpectrogramRequest += 1
    }

    /// Goes back to the original, unaltered sound and its waveform.
    func ResetRolling()
    {
        guard Rolling != nil else
        {
            return
        }
        ChangeSound
        {
            RollingRequest += 1
            Rolling = nil
            SampleSizeText = ""
            IsApplyingRolling = false
            Samples = OriginalSamples
            InvalidateSpectrogram()
            Commands.yield(.SetRolling(Window: nil, Request: RollingRequest))
        }
    }

    /// Changes the sound that plays. If it is playing, it is stopped first and started again afterwards from the same place, so the
    /// new sound is heard without the user pressing Play.
    private func ChangeSound(_ Change: () -> Void)
    {
        let WasPlaying = IsPlaying
        if WasPlaying
        {
            Pause()
        }
        Change()
        if WasPlaying
        {
            Play()
        }
    }

    /// How far through the file playback is, from 0 (the start) to 1 (the end). Changes continually while playing, so it is read
    /// on every frame (by the playhead's timeline) rather than observed. While playing it is worked out from the time since the
    /// sound started, so the engine (which is busy on other threads) is not asked on every frame.
    func Progress() -> Double
    {
        guard IsPlaying else
        {
            return HeldProgress
        }
        guard let StartedAt else
        {
            return PlayingFrom
        }
        return Self.Progress(From: PlayingFrom, After: StartedAt.duration(to: .now), Length: Length, Rate: Rate)
    }

    /// Where playback has got to after playing for a while.
    /// - Parameter From: Where it started, 0 to 1.
    /// - Parameter After: How long it has played.
    /// - Parameter Length: How long the whole sound is, in seconds, at normal speed.
    /// - Parameter Rate: How many times faster than normal it plays.
    /// - Returns: 0 to 1; it stops at 1, the end.
    nonisolated static func Progress(From Start: Double, After Played: Swift.Duration, Length: Double, Rate: Double = 1) -> Double
    {
        guard Length > 0 else
        {
            return Start
        }
        let Seconds = Double(Played.components.seconds) + Double(Played.components.attoseconds) / 1e18
        return min(max(Start + Seconds * Rate / Length, 0), 1)
    }

    /// Sets how much the sound is stretched in time, from the window's horizontal scale. Above 1 it plays slower, below 1 faster;
    /// either way the pitch stays the same. Takes effect straight away, also while playing.
    /// - Parameter Stretch: The horizontal scale: 2 plays at half speed, 0.5 at double speed.
    func SetStretch(_ Stretch: Double)
    {
        let NewRate = Self.Rate(ForStretch: Stretch)
        guard NewRate != Rate else
        {
            return
        }
        if IsPlaying, StartedAt != nil
        {
            // Carries on from where it has got to, at the new speed.
            PlayingFrom = Progress()
            StartedAt = .now
        }
        Rate = NewRate
        Commands.yield(.SetRate(NewRate))
    }

    /// Sets the pitch from the window's vertical scale: taller raises it, shorter lowers it, in proportion, so twice as tall is an
    /// octave higher and half as tall an octave lower. The speed stays the same. Takes effect straight away, also while playing.
    /// - Parameter Scale: The vertical scale.
    func SetPitch(_ Scale: Double)
    {
        let NewCents = Self.Cents(ForScale: Scale)
        guard NewCents != Cents else
        {
            return
        }
        Cents = NewCents
        Commands.yield(.SetPitch(NewCents))
    }

    /// The pitch change for a vertical scale, in cents (1200 to an octave): the scale taken as a ratio of frequencies, kept within
    /// what the time stretcher can do (two octaves either way).
    nonisolated static func Cents(ForScale Scale: Double) -> Double
    {
        guard Scale > 0, Scale.isFinite else
        {
            return 0
        }
        return min(max(1200 * log2(Scale), -2400), 2400)
    }

    /// The playing speed for a stretch: its inverse, kept within what the time stretcher can do (1/32 to 32 times).
    nonisolated static func Rate(ForStretch Stretch: Double) -> Double
    {
        guard Stretch > 0, Stretch.isFinite else
        {
            return 1
        }
        return min(max(1 / Stretch, 1.0 / 32), 32)
    }

    /// How long the file takes to play at the current stretch, in seconds: its length at normal speed, longer when the window is
    /// stretched across, shorter when it is squeezed.
    var PlayingLength: Double
    {
        Self.PlayingLength(Length, Rate: Rate)
    }

    /// How far into the file playback is, in seconds of playing at the current stretch, so it reaches `PlayingLength` at the end.
    /// Like `Progress()`, it changes continually while playing.
    func Elapsed() -> Double
    {
        Progress() * PlayingLength
    }

    /// How long a sound takes to play at a rate.
    /// - Parameter Length: Its length at normal speed, in seconds.
    /// - Parameter Rate: How many times faster than normal it plays.
    nonisolated static func PlayingLength(_ Length: Double, Rate: Double) -> Double
    {
        Rate > 0 ? Length / Rate : Length
    }

    /// How long a number of frames lasts.
    /// - Parameter Frames: The frames.
    /// - Parameter Rate: Frames per second.
    /// - Returns: Seconds; 0 if the rate is not known.
    nonisolated static func Seconds(Frames: AVAudioFramePosition, Rate: Double) -> Double
    {
        Rate > 0 ? Double(max(Frames, 0)) / Rate : 0
    }

    /// The frame a share of the way through a sound, from 0 to `Length`.
    nonisolated static func Frame(At Progress: Double, Of Length: AVAudioFramePosition) -> AVAudioFramePosition
    {
        AVAudioFramePosition((min(max(Progress, 0), 1) * Double(max(Length, 0))).rounded(.down))
    }

    /// How far through a sound a number of frames is, from 0 to 1.
    /// - Parameter Played: Frames played so far (the player's sample time, which counts only the time spent playing).
    /// - Parameter Length: Frames in the sound.
    nonisolated static func Fraction(Played: AVAudioFramePosition, Of Length: AVAudioFramePosition) -> Double
    {
        guard Length > 0 else
        {
            return 0
        }
        return min(max(Double(Played) / Double(Length), 0), 1)
    }

    /// What the engine reports about a run of playing. Reports about an earlier run (one paused or moved since) are ignored.
    private func Handle(_ Event: AudioEngineEvent)
    {
        switch Event
        {
            case .Started(let Which):
                if Which == Run, IsPlaying
                {
                    StartedAt = .now
                }

            case .Ended(let Which):
                // Played to the end: with Repeat on it starts again; otherwise Play starts it again from the beginning.
                if Which == Run, IsPlaying
                {
                    IsPlaying = false
                    HeldProgress = 0
                    if Repeats
                    {
                        Play()
                    }
                }

            case .Waveform(let Request, let Rolled):
                if Request == RollingRequest, Rolling != nil
                {
                    Samples = Rolled
                    IsApplyingRolling = false
                }

            case .RollingFailed(let Request):
                if Request == RollingRequest, Rolling != nil
                {
                    Rolling = nil
                    IsApplyingRolling = false
                    Samples = OriginalSamples
                    Problem = "The rolling mean could not be made."
                }

            case .Analyzed(let Request, let Grid):
                if Request == SpectrogramRequest
                {
                    Spectrogram = Grid
                    IsAnalyzing = false
                }

            case .Failed(let Which, let Reason):
                if Which == Run, IsPlaying
                {
                    IsPlaying = false
                    HeldProgress = PlayingFrom
                    Problem = "The audio cannot be played: \(Reason)"
                }
        }
    }

    /// Goes back to how the window started: stops playing and lets go of the file, so the moving sine wave and "Drop Audio File
    /// on Waveform" show again. The stretch and pitch stay as the window's size sets them.
    func Clear()
    {
        Close()
    }

    /// Stops playing and lets go of the current file.
    private func Close()
    {
        Reading?.cancel()
        Reading = nil
        Run += 1
        IsPlaying = false
        Commands.yield(.Close)
        FrameCount = 0
        Length = 0
        Samples = nil
        OriginalSamples = nil
        Rolling = nil
        SampleSizeText = ""
        IsApplyingRolling = false
        RollingRequest += 1
        InvalidateSpectrogram()
        IsReadingWaveform = false
        HeldProgress = 0
        if HasAccess, let File
        {
            File.stopAccessingSecurityScopedResource()
        }
        HasAccess = false
        File = nil
    }

    /// True if a file is audio that AVFoundation can read: its type is an audio type, and AVFoundation can open it.
    nonisolated static func IsAudio(_ File: URL) -> Bool
    {
        guard File.isFileURL,
              let Kind = try? File.resourceValues(forKeys: [.contentTypeKey]).contentType ?? UTType(filenameExtension: File.pathExtension),
              Kind.conforms(to: .audio) else
        {
            return false
        }
        // Dropped files are lent to the sandboxed app for as long as it needs them; asking for the access does no harm if it is not
        // needed.
        let Granted = File.startAccessingSecurityScopedResource()
        defer
        {
            if Granted
            {
                File.stopAccessingSecurityScopedResource()
            }
        }
        return (try? AVAudioFile(forReading: File)) != nil
    }
}
