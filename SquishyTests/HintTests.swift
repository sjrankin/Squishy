//
//  HintTests.swift
//  SquishyTests
//
//  Created by Claude/Stuart Rankin on 12/3/26.
//

@testable import Squishy
import Testing

struct HintTests
{
    @Test func AnUnavailableControlSaysWhatItNeeds()
    {
        #expect(Hint.Play(HasFile: false, IsPlaying: false).contains("Drop a file"))
        #expect(Hint.Rolling(HasWaveform: true, HasSize: false).contains("Size box"))
        #expect(Hint.ResetView(IsAvailable: false).contains("3D views"))
        #expect(Hint.SetDefaultSize(IsAvailable: false).contains("resized"))
    }

    @Test func TheDisplayHintFollowsWhatCanBeDoneThere()
    {
        #expect(Hint.Display(HasFile: false, Style: .Flat).hasPrefix("Drop"))
        #expect(Hint.Display(HasFile: true, Style: .Flat).hasPrefix("Click"))
        #expect(Hint.Display(HasFile: true, Style: .Circle).contains("ring"))
        #expect(Hint.Display(HasFile: true, Style: .Surface).hasPrefix("Drag"))
    }
}
