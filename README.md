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

## Building a Release
This is how a new version of Squishy is compiled, signed, notarized, and uploaded to GitHub. It is for the maintainer; you do not need any of it to build and run Squishy from source (open `Squishy.xcodeproj` in Xcode and run).

### What you need
- Xcode 27 or later, signed in to the Apple Developer account in Xcode's Settings (Accounts).
- A **Developer ID Application** certificate in the Keychain. Apple only notarizes apps signed with it; an ordinary development or "Apple Development" signature is not enough for other people's Macs.
- The [GitHub CLI](https://cli.github.com) (`gh`), signed in with `gh auth login`, and push access to the repository.

### 1. Set the version
In Xcode, select the Squishy target, then General, and set **Version** (for example `1.1`) and, if you like, **Build**. The version is what shows in the app's Info and what the zip file is named after. Commit the change.

### 2. Archive, sign, and notarize
1. Choose the **Any Mac** destination, then **Product > Archive**. This compiles the Release configuration, with the hardened runtime on, and opens the Organizer.
2. Select the new archive and click **Distribute App**.
3. Choose **Direct Distribution** (for distribution outside the Mac App Store) and then **Distribute**. Xcode signs the app with the Developer ID certificate and sends it to Apple to be notarized. This usually takes a few minutes.
4. When the Organizer says the app is ready, click **Export Notarized App** and save it in a folder outside the repository, such as `~/Desktop/SquishyRelease`. The notarization ticket is stapled to the exported `Squishy.app`, so it also opens when the Mac is offline.

### 3. Check the app
From the folder holding the exported `Squishy.app`, make sure it is signed, notarized, and stapled:

```bash
codesign --verify --deep --strict --verbose=2 Squishy.app
spctl -a -vv -t exec Squishy.app
xcrun stapler validate Squishy.app
```

`spctl` should say `accepted` and `source=Notarized Developer ID`, and `stapler` should say `The validate action worked!`. If any of them fails, do not upload; archive again.

### 4. Make the zip
Use `ditto` rather than Finder's Compress, or `zip`, because it keeps the signature and the app's extended attributes intact. Replace `1.1` with the version from step 1.

```bash
ditto -c -k --keepParent Squishy.app Squishy-1.1.zip
```

### 5. Upload to GitHub
Tag the version and create the release with the zip attached. This is public the moment it runs, so check the zip first.

```bash
gh release create v1.1 Squishy-1.1.zip --title "Squishy 1.1" --notes "What changed in this version."
```

`gh release create` creates the `v1.1` tag on the latest commit on GitHub if it does not exist, so push your commits first. The release then appears on the [Releases page](https://github.com/sjrankin/Squishy/releases/latest), which is where the Download section above points. Use `--draft` to create it unpublished, review it on GitHub, and publish it from there.

To replace the zip on a release that already exists, use:

```bash
gh release upload v1.1 Squishy-1.1.zip --clobber
```

### 6. Keep a copy in the repository (optional)
The repository also keeps the latest build in `Squishy/Binaries/`. To update it, replace `Squishy.app` and the zip there with the new ones, and commit them.

```bash
rm -rf Squishy/Binaries/Squishy.app
ditto ~/Desktop/SquishyRelease/Squishy.app Squishy/Binaries/Squishy.app
cp Squishy-1.1.zip Squishy/Binaries/
```

Use `ditto` for the app here too, so the signature and stapled ticket survive the copy.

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



