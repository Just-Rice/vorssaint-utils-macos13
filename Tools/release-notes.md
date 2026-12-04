Crossaint {{VERSION}} for **macOS 13 Ventura and newer**, on Apple Silicon and Intel Macs.

Crossaint is an unofficial fork of [Vorssaint](https://github.com/vorssaint/vorssaint-utils), renamed with its own icon so it can run on macOS 13. It is not made or supported by the Vorssaint project.

## Install

**Easiest:** open Terminal, paste this and press Return:

```sh
curl -fsSL https://github.com/Just-Rice/vorssaint-utils-macos13/releases/latest/download/install.sh | bash
```

It downloads Crossaint, puts it in Applications and opens it. Run it again any time to update.

**Or with the disk image:**

1. Download **{{DMG}}** below, open it and drag Crossaint into Applications.
2. The first time, macOS asks because the app isn't signed with an Apple Developer ID:
   - **macOS 13 or 14:** right-click Crossaint in Applications, choose **Open**, then **Open** again.
   - **macOS 15 or newer:** open it once, then go to **System Settings › Privacy & Security** and click **Open Anyway**.

## Files

| File | What it is |
|---|---|
| {{DMG}} | Disk image: drag Crossaint into Applications |
| Crossaint.zip | The app zipped, used by the install script |
| install.sh | The one-line installer above |
| SHA256SUMS.txt | Checksums for the files above |

Built from commit {{COMMIT}} on GitHub's macOS runner. It has not been tried on a real macOS 13 or Intel Mac yet, so please report anything that misbehaves in [this repo's issues](https://github.com/Just-Rice/vorssaint-utils-macos13/issues).
