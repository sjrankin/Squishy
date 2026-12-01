# Squishy

Stuart Rankin\
December 2026

## Summary
I was given the idea for this program by a friend (thank you, Alan!). Essentially, the program works by loading a sound file (that is supported by `AVFoundation`) and displaying a waveform that represents the sounds in the file.

By stretching the window horizontally, the duration of the sounds is increased. Shortening the length decreases the duration. Making the window taller increases the pitch and shortening the window decreases the pitch.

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

