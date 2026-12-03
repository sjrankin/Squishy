//
//  AudioEngineWorker.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation

/// Owns the audio engine and does everything with it, away from the main thread.
///
/// Starting, stopping and scheduling the engine's player wait on the engine's own threads, which run at a lower priority than the
/// main thread. Done on the main thread, that wait is a priority inversion: the app could hang, and Xcode warns of it. Here they run
/// at the engine's own priority, one command at a time in the order given, and the results go back to the main actor as events.
actor AudioEngineWorker
{
    private let Engine = AVAudioEngine()
    private let Player = AVAudioPlayerNode()
    /// Between the player and the speakers: plays the sound faster or slower without changing its pitch, and raises or lowers its
    /// pitch without changing its speed.
    private let Stretcher = AVAudioUnitTimePitch()
    /// The open file's sound as it was read, decoded into memory, or `nil` with none (or one that could not be read).
    private var Source: DecodedAudio? = nil
    /// The sound that plays: `Source`, or `Source` with a rolling mean applied.
    private var Audio: DecodedAudio? = nil
    private var IsAttached = false
    /// True when the player must be connected again, for the format of a newly opened file.
    private var NeedsConnecting = true
    /// The run now playing, or `nil`. An end reported for any other run (one cut short by Stop) is ignored.
    private var CurrentRun: Int? = nil
    private let OnEvent: @MainActor @Sendable (AudioEngineEvent) -> Void

    /// - Parameter OnEvent: Called on the main actor with what happened.
    init(OnEvent: @escaping @MainActor @Sendable (AudioEngineEvent) -> Void)
    {
        self.OnEvent = OnEvent
    }

    /// Carries out the commands as they come, until the stream ends.
    func Serve(_ Commands: AsyncStream<AudioEngineCommand>) async
    {
        for await Command in Commands
        {
            Run(Command)
        }
        Close()
    }

    private func Run(_ Command: AudioEngineCommand)
    {
        switch Command
        {
            case .Open(let File):
                Open(File)

            case .Play(let Start, let Run):
                Play(From: Start, Run: Run)

            case .Stop:
                Stop()

            case .Close:
                Close()

            case .SetRate(let Rate):
                Stretcher.rate = Float(Rate)

            case .SetPitch(let Cents):
                Stretcher.pitch = Float(Cents)

            case .SetRolling(let Window, let Request):
                SetRolling(Window, Request: Request)

            case .Analyze(let Request):
                // Of the sound that plays, so a rolling mean shows in it (as the low pass that it is).
                Report(.Analyzed(Request: Request, Grid: Audio.map{Spectrogram.Analyze($0)} ?? .Empty))
        }
    }

    private func Open(_ File: URL)
    {
        Close()
        Source = try? DecodedAudio(File: File)
        Audio = Source
        NeedsConnecting = true
    }

    /// Makes the sound that plays the original with a rolling mean applied (always from the original, so one after another do not
    /// pile up), or the original itself, and reports the waveform of a rolling mean. The format does not change, so the player stays
    /// connected. Playing was stopped before this, so the next Play uses the new sound.
    private func SetRolling(_ Window: Int?, Request: Int)
    {
        guard let Source else
        {
            return
        }
        guard let Window else
        {
            Audio = Source
            return
        }
        guard let Rolled = Source.WithRollingMean(Window: Window) else
        {
            Audio = Source
            Report(.RollingFailed(Request: Request))
            return
        }
        Audio = Rolled
        Report(.Waveform(Request: Request, Samples: WaveformReader.Envelope(of: Rolled)))
    }

    private func Play(From Start: AVAudioFramePosition, Run: Int)
    {
        guard let Audio else
        {
            Report(.Failed(Run: Run, Reason: "The audio file cannot be opened."))
            return
        }
        Stop()
        do
        {
            if !IsAttached
            {
                Engine.attach(Player)
                Engine.attach(Stretcher)
                IsAttached = true
            }
            if NeedsConnecting
            {
                // Player, then the time stretcher, then the speakers.
                try Engine.connectNode(Player, to: Stretcher, format: Audio.Frames.format)
                try Engine.connectNode(Stretcher, to: Engine.mainMixerNode, format: Audio.Frames.format)
                NeedsConnecting = false
            }
            // From the frame asked for, or from the last frame if that is past the real end.
            let Last = AVAudioFramePosition(Audio.Frames.frameLength) - 1
            guard let Rest = Audio.Rest(From: min(max(Start, 0), Last)) else
            {
                Report(.Failed(Run: Run, Reason: "The audio file has no sound in it."))
                return
            }
            CurrentRun = Run
            Player.scheduleBuffer(Rest, completionCallbackType: .dataPlayedBack)
            {
                [weak self] _ in
                Task
                {
                    await self?.PlayedToEnd(Run)
                }
            }
            if !Engine.isRunning
            {
                try Engine.start()
            }
            try Player.playAudio()
            Report(.Started(Run: Run))
        }
        catch
        {
            CurrentRun = nil
            Report(.Failed(Run: Run, Reason: error.localizedDescription))
        }
    }

    private func Stop()
    {
        // Forgotten first, so the end that stopping reports is ignored.
        CurrentRun = nil
        if IsAttached
        {
            Player.stop()
        }
    }

    private func Close()
    {
        Stop()
        Source = nil
        Audio = nil
    }

    private func PlayedToEnd(_ Run: Int)
    {
        guard Run == CurrentRun else
        {
            return
        }
        CurrentRun = nil
        Report(.Ended(Run: Run))
    }

    private func Report(_ Event: AudioEngineEvent)
    {
        let OnEvent = OnEvent
        Task
        {
            @MainActor in
            OnEvent(Event)
        }
    }
}
