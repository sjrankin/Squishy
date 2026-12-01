//
//  AudioPlaybackTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/1/26.
//

import AVFoundation
import Foundation
@testable import Squishy
import Testing

@MainActor
struct AudioPlaybackTests
{
    /// A new empty folder for one test's files.
    private func MakeFolder() throws -> URL
    {
        let Folder = FileManager.default.temporaryDirectory.appending(path: "SquishyTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: Folder, withIntermediateDirectories: true)
        return Folder
    }

    /// A short silent audio file.
    private func MakeAudio(_ Name: String, In Folder: URL) throws -> URL
    {
        let File = Folder.appending(path: Name)
        let Format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let Buffer = try #require(AVAudioPCMBuffer(pcmFormat: Format, frameCapacity: 4_410))
        Buffer.frameLength = 4_410
        let Writer = try AVAudioFile(forWriting: File, settings: Format.settings)
        try Writer.write(from: Buffer)
        return File
    }

    @Test func ItStartsPausedWithNoFile()
    {
        let Playback = AudioPlayback()
        #expect(!Playback.IsPlaying)
        #expect(Playback.File == nil)
        #expect(Playback.FileTitle == "Drop Audio File on Waveform")
    }

    @Test func PlayDoesNothingWithNoFile()
    {
        let Playback = AudioPlayback()
        Playback.Play()
        #expect(!Playback.IsPlaying)
    }

    @Test func PlayAndPauseSwitchIt() throws
    {
        let Folder = try MakeFolder()
        let Playback = AudioPlayback()
        #expect(Playback.Load([try MakeAudio("Tone.caf", In: Folder)]))
        Playback.Play()
        #expect(Playback.IsPlaying, "\(Playback.Problem ?? "")")
        Playback.Pause()
        #expect(!Playback.IsPlaying)
    }

    @Test func TheWaveformIsReadAfterADrop() async throws
    {
        let Folder = try MakeFolder()
        let Playback = AudioPlayback()
        #expect(Playback.Load([try MakeAudio("Tone.caf", In: Folder)]))
        for _ in 0 ..< 100 where Playback.Samples == nil
        {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(Playback.Samples?.isEmpty == false)
    }

    @Test func AnAudioFileIsTakenAndItsNameShown() throws
    {
        let Folder = try MakeFolder()
        let Audio = try MakeAudio("Tone.caf", In: Folder)
        let Playback = AudioPlayback()
        Playback.Play()
        #expect(Playback.Load([Audio]))
        #expect(Playback.File == Audio)
        #expect(Playback.FileTitle == "Tone.caf")
        #expect(!Playback.IsPlaying, "a new file starts paused")
    }

    @Test func ClearGoesBackToTheStart() async throws
    {
        let Folder = try MakeFolder()
        let Playback = AudioPlayback()
        #expect(Playback.Load([try MakeAudio("Tone.caf", In: Folder)]))
        Playback.Seek(To: 0.5)
        Playback.Play()
        Playback.Clear()
        #expect(!Playback.IsPlaying)
        #expect(Playback.File == nil)
        #expect(Playback.FileTitle == "Drop Audio File on Waveform")
        #expect(Playback.Samples == nil, "the sine wave shows again")
        #expect(!Playback.IsReadingWaveform)
        #expect(Playback.Length == 0)
        #expect(Playback.Progress() == 0)
        // A waveform still being read when Clear was chosen must not come back afterwards.
        try await Task.sleep(for: .milliseconds(200))
        #expect(Playback.Samples == nil)
    }

    @Test func FilesThatAreNotAudioAreRefused() throws
    {
        let Folder = try MakeFolder()
        let Text = Folder.appending(path: "Notes.txt")
        try Data("hello".utf8).write(to: Text)
        // Named like audio, but not audio inside.
        let Fake = Folder.appending(path: "Fake.wav")
        try Data("not audio".utf8).write(to: Fake)
        let Playback = AudioPlayback()
        #expect(!Playback.Load([Text, Fake]))
        #expect(Playback.File == nil)
        #expect(!AudioPlayback.IsAudio(URL(string: "https://example.com/song.mp3")!))
    }

    @Test func TheFirstAudioFileAmongOthersIsTaken() throws
    {
        let Folder = try MakeFolder()
        let Text = Folder.appending(path: "Notes.txt")
        try Data("hello".utf8).write(to: Text)
        let First = try MakeAudio("First.caf", In: Folder)
        let Second = try MakeAudio("Second.caf", In: Folder)
        let Playback = AudioPlayback()
        #expect(Playback.Load([Text, First, Second]))
        #expect(Playback.File == First)
    }
}
