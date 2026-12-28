<img src="docs/icon.png" width="96" alt="">

# Finder Mate

**English** · [한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-Hans.md) · [Español](README.es.md)

Finder Mate adds a **tab bar, dual mode, colored labels, a Visor, cut and paste, and path copying** to Finder on macOS.

> [!WARNING]
> **Before you install**
>
> - **Basic mode** leaves the security features of your Mac on.
> - **Full mode** needs **SIP and library validation turned off**. This lowers the security of the whole Mac.
> - Finder Mate needs Apple silicon. It is not notarized by Apple, and has been tested on one Mac.
>
> [Read more](#️-read-this-before-you-install)

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

**[Website](https://leeyc09.github.io/finder-mate/?lang=en)**

![Tabs, colored labels, dual mode, moving files and the Visor](docs/demo.gif)

[Watch it as a video](https://leeyc09.github.io/finder-mate/demo.mp4)

## Two modes

|  | Basic mode | Full mode |
|---|---|---|
| Security features of the Mac | **stay on** | SIP and library validation off |
| Finder version | any (macOS 14 or later) | `1865.1.20` only |
| Move files with `⌘X` `⌘V`, copy paths, right-click menu | ✓ | ✓ |
| Dual mode | ✓ two windows side by side | ✓ inside one window |
| Visor | ✓ simple: no slide, and a new window each time | ✓ |
| Tab bar, color labels, Dock bar | – | ✓ |

**Which mode do I get?**

- If your Mac already allows full mode, you get full mode. Otherwise, you get basic mode.
- To choose basic mode yourself, run `./install.sh --basic`.

**If you use basic mode**

- Turn on the right-click menu once: Finder Mate settings → **Turn On…**.
- It has not been tested yet on a Mac with SIP on. [Tell us how it went](https://github.com/leeyc09/finder-mate/issues/new/choose).

## Why it exists

[TotalFinder](https://totalfinder.binaryage.com/) made Finder better for many years. Its maker, BinaryAge, [announced the end of development in January 2021](https://blog.binaryage.com/totalfinder-totalspaces-future/), and the list of supported systems on its website stops at macOS 13.

When I moved my Mac to macOS 27.2, TotalFinder 1.15.1 no longer worked properly: the close button of windows did not respond, for example. So I rewrote the features I used every day from scratch for macOS 27.2.

It contains no code, images or licensing features from TotalFinder. This is a personal project and is not affiliated with BinaryAge or Apple.

## ⚠️ Read this before you install

**Full mode needs security features of your Mac to be off.**

It puts code into Finder, which requires System Integrity Protection (SIP) and library validation to be off.<br>
This **lowers the security of the whole Mac**, not only of Finder. If you are not sure what that means, use basic mode.

**Both modes**

- Do not use Finder Mate on a work Mac or on a Mac with important data.
- This is an early version (0.5) by one person, tested on one Mac.
- It comes with no warranty, so back up first.

## Requirements

| Item | Requirement |
|---|---|
| Mac | Apple silicon (Intel is not supported) |
| macOS | 14 or later. **Tested on 27.2 only** |
| Finder | Basic mode: any version. Full mode: `1865.1.20` only |
| Developer tools | Only to build it yourself: Xcode and an `Apple Development` certificate |

To see your Finder version:

```bash
defaults read /System/Library/CoreServices/Finder.app/Contents/Info CFBundleVersion
```

You need a certificate **only to build it yourself**. The download needs neither Xcode nor a certificate.

1. In Xcode, open **Settings → Accounts** and add your Apple account.
2. Choose **Manage Certificates… → + → Apple Development**.

## Features

### Both modes

| Feature | How to use it |
|---|---|
| Dual mode | `⌘U`. Shows two folders side by side |
| Cut and paste | `⌘X`, then `⌘V`, or the right-click menu |
| Copy Path | Right-click → Copy Path. Path, URL, HFS, Windows or name |
| Visor | <kbd>⌃⌥V</kbd>. Finder slides up from the bottom of the screen, from any app |
| Update notice | Checks once a day and tells you about a new version. You install it yourself |

### Full mode only

| Feature | How to use it |
|---|---|
| Tab bar | Always shown above the window. Drag tabs to reorder them, or drag one out to make a new window |
| New tab | `⌘T` or `+`. Opens the folder you are looking at |
| Reopen a closed tab | `⇧⌘T` |
| Restore tabs | Your windows and tabs come back when Finder restarts |
| Compact tab bar | Settings → Tabs (off by default) |
| Switch tabs by number | `⌘1` to `⌘9` (off by default) |
| Colored labels | Fills file names with the color of their tag |
| Colored sidebar | Shows real folder icons in place of the sidebar symbols |
| Dock progress bar | Shows copy progress on the Finder icon in the Dock |

### Dual mode
![Dual mode](docs/dual.png)

### Colored labels in icon view
![Colored labels in icon view](docs/icons.png)

### Right-click menu
<img src="docs/menu.png" width="280" alt="Right-click menu">

### Settings
<img src="docs/settings-en.png" width="520" alt="Settings">

Choose <b>Settings…</b> from the Finder Mate icon in the menu bar, or open the app once more. The other screenshots show a Mac in Korean.

### Languages

English, 한국어, 日本語, 简体中文 and Español. Finder Mate follows the language of macOS, or you can choose one in **General → Language**. Other languages fall back to English.

The translations are in `lang/*.lproj/Localizable.strings`. If something reads oddly, please open an issue.

## Installation

### 1. Change the security settings (full mode only)

The Mac I tested on has the three settings below. I have not checked whether some of them alone would be enough.

1. Shut down the Mac, hold the power button, and choose **Options → Continue** to enter Recovery.
2. Open **Utilities → Terminal**, run this, and restart.
   ```bash
   csrutil disable
   ```
3. After restarting, run this in Terminal and restart again.
   ```bash
   sudo defaults write /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation -bool true
   sudo nvram boot-args=-arm64e_preview_abi
   ```
   If you already use `boot-args`, check them first with `nvram boot-args`. The command above overwrites them.

### 2. Install

#### Option 1. Download (no Xcode needed)

1. Get `FinderMate-<version>.zip` from the [latest release](https://github.com/leeyc09/finder-mate/releases/latest) and open it.
2. In Terminal, type `bash` and a space.
3. Drag `install.sh` from the folder onto the Terminal window and press Return.

**Read Me First.html**, in the same folder, has the steps in five languages.

To check the download first, compare the result of this command with the SHA-256 in the release notes:

```bash
shasum -a 256 ~/Downloads/FinderMate-*.zip
```

The download is not notarized by Apple, so macOS blocks it. The installer explains this and asks before it removes the block.

#### Option 2. Build it from source

```bash
git clone https://github.com/leeyc09/finder-mate.git
cd finder-mate
./install.sh
```

What `install.sh` does:

1. Checks this Mac and tells you what is missing.
2. Builds the app and tests it.
3. Installs it. macOS asks for your password if something has to go into `/Library/ScriptingAdditions`.

It never changes the security settings. To run only the checks, use `./install.sh --check`.

To see whether each installed part works, use `./install.sh --status`. It checks the files, the app, the right-click menu or the part inside Finder, and the Accessibility permission.

<details>
<summary>Install by hand</summary>

```bash
./build.sh                  # the app
./inside/build.sh           # the part that goes into Finder
./inside/build.sh payload   # tests it, then installs it in your home folder

sudo mkdir -p /Library/ScriptingAdditions
sudo ditto inside/build/FinderMate.osax /Library/ScriptingAdditions/FinderMate.osax
sudo chown -R root:wheel /Library/ScriptingAdditions/FinderMate.osax

mkdir -p ~/Applications
ditto "build/Finder Mate.app" ~/Applications/"Finder Mate.app"
open ~/Applications/"Finder Mate.app"
```

</details>

During the test, several fake Finder windows appear for a moment. This is a safety test, so let it finish.

If you use TotalFinder, quit it and remove it from your login items first. While it is running, Finder Mate waits and stays out of Finder.

### 3. Allow permissions

| Permission | What it is for | Where to turn it on |
|---|---|---|
| **Accessibility** | Receives `⌘X` and `⌘V` to move files | System Settings → Privacy & Security → Accessibility |
| **Automation (Finder)** | Reads the paths of selected files and adds features to Finder | Allow it when macOS asks |
| **Notifications** (optional) | Tells you about a new version | Allow it when macOS asks, the first time a new version is found |
| **Login item** (optional) | Opens it when you start the Mac | Finder Mate settings → General |

If macOS asks whether to allow a “scripting addition” command, allow it. It is needed to add features to Finder.

Installation is complete when the status in the **General** tab says **Running**, or **Basic mode** in basic mode.

### Internet and privacy

- **It uses the internet only to check for updates.** Once a day, and each time it starts, it asks GitHub for the latest version number.
- **It sends nothing about your files or settings.** GitHub sees your IP address, as with any connection.
- **To turn it off:** **General → Check for updates once a day**
- **The paths of open folders stay on this Mac.** They are used to restore your tabs, and are deleted when you turn this off in **Settings → Tabs**.<br>Saved in: `~/Library/Application Support/Finder Mate/tabs.json`

## Troubleshooting

| Problem | What to check |
|---|---|
| Status: **Unsupported Finder version** | Full mode does not support this Finder version. It can happen after a macOS update. Run `./install.sh --basic` to use basic mode |
| There is no tab bar or color | They need full mode. See [Two modes](#two-modes) |
| Basic mode has no right-click menu | Choose **Turn On…** in the settings |
| Status: **Blocked: the signatures do not match** | Run `inside/build.sh` and `inside/build.sh payload` again with the same certificate, then install again |
| Status: **Needs permission to automate Finder** | Check the Automation permission |
| `⌘X` or `⌘V` does not work | Check the Accessibility permission |
| The keyboard and mouse stop working after the Accessibility permission is removed (0.3 and earlier) | Restart the Mac and update to 0.3.1 or later. In older versions, quit Finder Mate before you turn it off or remove it under Accessibility |
| Finder behaves strangely | Turn off **Work inside Finder** in the settings. Finder goes back to normal at once |

If Finder quits twice within a minute, Finder Mate stops by itself.

## Updating

If you used the download, get the new version and run its `install.sh` the same way. If you built it from source, run this in the `finder-mate` folder:

```bash
git pull && ./install.sh
```

It builds and installs the new version, and Finder switches to it at once. The script tells you if Finder has to be restarted.

## Removing it

1. In the settings, turn off **Work inside Finder** (full mode) and **Open at login**, then quit the app.
2. Delete the files.
   ```bash
   sudo rm -rf /Library/ScriptingAdditions/FinderMate.osax
   rm -rf ~/Applications/"Finder Mate.app" ~/Library/"Application Support"/"Finder Mate"
   defaults delete local.findermate
   ```
3. If you changed the security settings for full mode, restore them. **Unless another app needs them off, be sure to do this.**
   ```bash
   sudo defaults delete /Library/Preferences/com.apple.security.libraryvalidation.plist DisableLibraryValidation
   sudo nvram -d boot-args
   ```
   Then run `csrutil enable` in Terminal in Recovery, and restart.

## What does not work yet

- Colored labels in gallery view
- Color for some sidebar icons, such as iCloud, AirDrop, Network and Trash
- A free size and position for the Visor, and changing shortcuts other than the Visor’s
- Two displays, and the Visor over full-screen apps, have not been tested

[SPEC.md](SPEC.md) (in Korean) explains how it works and how it was made.

## Feedback

Did it work, or not? Either way, it helps to know.

- [Send an installation report](https://github.com/leeyc09/finder-mate/issues/new?template=1-install.yml)
- [Report a bug](https://github.com/leeyc09/finder-mate/issues/new?template=2-bug.yml)
- [Correct a translation](https://github.com/leeyc09/finder-mate/issues/new?template=3-translation.yml)
- Code: [CONTRIBUTING.md](CONTRIBUTING.md)
- Security problems: [SECURITY.md](SECURITY.md)

## Support

If Finder Mate helps you, you can buy me a coffee. ☕️

[![Sponsor me on GitHub](https://img.shields.io/badge/Sponsor_me-GitHub_Sponsors-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/leeyc09)

## License

[GPL-3.0](LICENSE). You are free to use and change it. If you distribute a changed version, you must publish its source under the same license.

---

TotalFinder is a name of BinaryAge. Finder and macOS are names or trademarks of Apple Inc.
