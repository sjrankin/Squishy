//
//  TimeStretchTests.swift
//  SquishyTests
//

import AVFoundation
import CoreMedia
import Foundation
@testable import Squishy
import Testing

struct TimeStretchTests
{
    /// Writes a mono sine wave of the given length to a new CAF file and returns its URL.
    private func makeToneFile(seconds: Double, in directory: URL) throws -> URL
    {
        let url = directory.appending(path: "tone.caf")
        let sampleRate = 44_100.0
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1))
        let frameCount = AVAudioFrameCount(seconds * sampleRate)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount))
        buffer.frameLength = frameCount
        let samples = try #require(buffer.floatChannelData?[0])
        for frame in 0..<Int(frameCount)
        {
            samples[frame] = Float(sin(2 * Double.pi * 440 * Double(frame) / sampleRate)) * 0.5
        }
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        try file.write(from: buffer)
        return url
    }

    private func makeTemporaryDirectory() throws -> URL
    {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    @Test func exportsAudioToM4A() async throws
    {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let input = try makeToneFile(seconds: 1, in: directory)
        let output = directory.appending(path: "output.m4a")

        try await TimeStretch().scale(input: input, output: output, by: 1)

        #expect(FileManager.default.fileExists(atPath: output.path(percentEncoded: false)))
        let exported = AVURLAsset(url: output)
        let tracks = try await exported.loadTracks(withMediaType: .audio)
        #expect(tracks.count == 1)
        let duration = try await exported.load(.duration).seconds
        #expect(abs(duration - 1) < 0.1)
    }

    @Test func throwsForFileWithoutAudio() async throws
    {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let input = directory.appending(path: "notAudio.txt")
        try Data("Not audio".utf8).write(to: input)
        let output = directory.appending(path: "output.m4a")

        await #expect(throws: (any Error).self)
        {
            try await TimeStretch().scale(input: input, output: output, by: 1)
        }
        #expect(!FileManager.default.fileExists(atPath: output.path(percentEncoded: false)))
    }

    @Test func squishyErrorDescribesItsMessage()
    {
        let error = SquishyError("Something went wrong")
        #expect(error.errorDescription == "Something went wrong")
        #expect(error.localizedDescription == "Something went wrong")
    }
}
