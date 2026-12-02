# Squishy

Stuart Rankin\
December 2026

## Summary
I was given the idea for this program by a friend (thank you, Alan!). Essentially, the program works by loading a sound file (that is supported by `AVFoundation`) and displaying a waveform that represents the sounds in the file.

By stretching the window horizontally, the duration of the sounds is increased. Shortening the length decreases the duration. Making the window taller increases the pitch and shortening the window decreases the pitch.

## Download
A ready-to-run copy of Squishy for the Mac is on the [Releases page](https://github.com/sjrankin/Squishy/releases/latest). Download the `Squishy-*.zip` file from the latest release, unzip it, and drag `Squishy.app` into your Applications folder. The app is signed and notarized by Apple, so it opens like any other Mac app.

**Squishy needs macOS 27 or later.**

PRs are accepted. Please let me know of bugs that need to be fixed.

## Rationale
This program was written out of a sense of curiosity and a desire to amuse a friend. A more production-worthy program would not use the window size for adjustments (simple sliders would suffice). However, the stretching/contracting of the user interface to control the sound satisfies my sense of whimsy.

## Test Data
I used an `.oga` file from Wikimedia Commons that is in public domain: https://commons.wikimedia.org/wiki/File:Rimsky-Korsakov_-_flight_of_the_bumblebee.oga. This file was created by a US government employee in the course of his duties, and by US law, is in public domain.

This file cannot be uploaded to GitHub because it is not a supported type.

## Running
When Squishy first loads, the user will see the start up view with a sine wave flowing through. The sine wave is only an affection and has no functionality.

https://github.com/user-attachments/assets/3ad89ae0-eb53-4e65-91fa-c33562496694

The user loads a sound file by dragging and dropping it onto Squishy's window.

Pressing the Play button will play the sound, and the Pause button pauses. The reset button (the X) button stops the playing, removes the sound file from the program, and redisplays the sine wave.

### User Interface

<img src="Images/SquishyInterface.png" alt="Image of Squishy to point out the features of the user interface." width="500">

Squishy's interface is straightforward. The top line shows the name of the file being processed (or if no file is loaded, instructions on dropping a file). The primary display is the waveform of the file (or moving sine waves if no file loaded). 

When the file is playing, the user can tap on a location and the playback will move to that position.

The column to the left (which shows `1.00` in the example above) is the current mutliplier for the pitch. Reducing the height of the window reduces the pitch. Increasing the height of the window increases the pitch. The number will change to reflect the pitch.

Under the waveform, is a number (`1.00` in the example above) which is the current multipier for the duration of the sound. Increasing the width of the window increases the duration of the sound, and decreasing the width of the window decreases the duration of the sound. The value of the number will change to reflect the width.

Double clicking the waveform will restore the window to default values (`1.00` for the height and `1.00` for the width).

The bottom row has the playback controls (Play, Pause, and Clear) on the left, and the elapsed time and total time (which changes with the width of the window).

## In Action
The following video shows Squishy in action. It was run on a Mac Mini M2 Pro system.

https://github.com/user-attachments/assets/8705e875-e40f-4d62-9f2f-72ae7d473c57

You can listen to the sound change real-time by enabling the speaker on GitHub's video player.



