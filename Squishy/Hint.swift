//
//  Hint.swift
//  Squishy
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

/// The hints shown when the pointer rests on a control the user can click, drag, drop on, or type into. A control that is not
/// available says what it would take to make it so.
nonisolated enum Hint
{
    static func Play(HasFile: Bool, IsPlaying: Bool) -> String
    {
        if !HasFile
        {
            return "Play the audio file. Drop a file on the window first."
        }
        return IsPlaying ? "Play the audio file. It is playing now." : "Play the audio file."
    }

    static func Pause(IsPlaying: Bool) -> String
    {
        IsPlaying ? "Pause the audio file." : "Pause the audio file. Available while it is playing."
    }

    static let Repeat = "Click to turn repeating on or off. While on, the audio file starts again each time it reaches its end."

    static func SampleSize(HasWaveform: Bool) -> String
    {
        HasWaveform
            ? "Type the sample size for the rolling mean: a whole number of 1 or more, such as 20. Then press Return or click Rolling."
            : "The sample size for the rolling mean. Drop an audio file first."
    }

    static func Rolling(HasWaveform: Bool, HasSize: Bool) -> String
    {
        let What = "Apply a rolling mean to the sound, and show and play the result."
        if !HasWaveform
        {
            return What + " Drop an audio file first."
        }
        return HasSize ? What : What + " Type a whole number of 1 or more in the Size box first."
    }

    static func ResetRolling(IsApplied: Bool) -> String
    {
        let What = "Go back to the original, unaltered sound, and empty the Size box."
        return IsApplied ? What : What + " Available after a rolling mean is applied."
    }

    static func ResetView(IsAvailable: Bool) -> String
    {
        let What = "Turn the 3D view back to its starting angle and zoom, without changing the pitch or duration."
        return IsAvailable ? What : What + " Available in the 3D views."
    }

    static func SetDefaultSize(IsAvailable: Bool) -> String
    {
        let What = "Make the window's size now the default, remembered for next time, so the pitch and duration read 1.00."
        return IsAvailable ? What : What + " Available after the window is resized."
    }

    static let View = "Choose how the sound is shown: the flat waveform, a circle of its frequencies, or a 3D ribbon, surface, circle, or sphere."

    static func Clear(HasFile: Bool) -> String
    {
        let What = "Remove the audio file and go back to the default window size."
        return HasFile ? What : What + " Available when a file is loaded."
    }

    static func FileName(HasFile: Bool) -> String
    {
        HasFile ? "Drop another audio file here to replace this one." : "Drop an audio file here."
    }

    static func Display(HasFile: Bool, Style: WaveformStyle) -> String
    {
        let Size = "Double-click to return the window to its default size."
        if !HasFile
        {
            return "Drop an audio file here. " + Size
        }
        switch Style
        {
            case .Flat:
                return "Click to move the playhead there. " + Size
            case .Circle:
                return "Click on the ring to move the playhead to that time: clockwise from the top. Low pitches are inside. " + Size
            case .Ribbon, .Surface, .Disc, .Sphere:
                return "Drag to turn the view; pinch to zoom. " + Size
        }
    }
}
