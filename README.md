# Slotwave for macOS

A Mac editor for GTA VI story saves on a jailbroken PS5. Open a local save or connect over your home network, edit a copy, and review the target slot before transferring it back.

**[Download Slotwave for Apple silicon](https://github.com/jthmz/slotwave-macos/releases/latest)** · [Original JB-PS5 release](https://github.com/chewlord76/save-garage-jb-ps5/releases/tag/v1.63.1-jb-ps5.2) · [Credits](CREDITS.md)

![Slotwave artwork showing a sun above flowing aqua contour lines](ui/coast.svg)

## Getting started

1. On an Apple silicon Mac running macOS 13 or newer, unzip the Mac download and move **Slotwave.app** into Applications. Open it in Finder. The app contains its own runtime. No Terminal or Python installation is needed to use it.
2. Choose **Local files & backups** for a file on this Mac. For direct console access, use the matching PS5 companion from the [JB-PS5 release](https://github.com/chewlord76/save-garage-jb-ps5/releases/tag/v1.63.1-jb-ps5.2) on an already jailbroken console. Keep both devices on a trusted network. Allow Local Network access when macOS asks.
3. Enter your console’s IP address and choose **Scan saves**. Supply your own game save keys if prompted. No user keys or saves come with Slotwave.
4. Keep a separate backup before editing. Close the game on the console, save your edits and verify the destination slot before confirming a transfer. Use **Slotwave → Show Backups in Finder** to locate copies made by the direct PS5 workflow.

The Mac build is ad hoc signed and has no Apple notarization. Gatekeeper may block a downloaded copy. Review the source and the release checksum before deciding whether to open it. The checks here used macOS 15.7.5, Apple silicon and a simulated console. Transfers to a physical PS5 remain unverified.

## What changed on Mac

Slotwave uses an AppKit window with a WebKit editor, a dedicated sidebar, an original icon and wave illustration, native file dialogs and a Finder shortcut for backups. The editor runs on a private loopback port with a new session token for every launch. Its files live in `~/Library/Application Support/Slotwave/`, separate from Save Garage. Use the [Slotwave releases](https://github.com/jthmz/slotwave-macos/releases) for Mac updates.

## Build and check

Use an Apple silicon Mac with Xcode Command Line Tools and Python 3.12. From the repository root run the following commands.

```sh
python3.12 -m venv .venv
.venv/bin/python -m pip install -r macos/requirements-build.txt
PYTHON=.venv/bin/python bash macos/build.sh
.venv/bin/python macos/check.py build_out/dist/Slotwave.app
.venv/bin/python -m unittest discover -s tests -p 'test_jb_ps5.py'
```

The app and ZIP appear in `build_out/dist/`. The smoke test uses a temporary profile and checks that the editor rejects requests without a session, serves the interface, includes the PS5 companion and shuts down. The bridge tests use local fixtures.

## Credits and license

**Based on Save Garage by NotHGM (https://github.com/NotHGM/save-garage)** · [Support the original project](https://savegarage.dev/support)

[chewlord76](https://github.com/chewlord76/save-garage-jb-ps5) created the direct LAN fork, PS5 companion integration, backup workflow and mission-aware slot selection. Slotwave builds on [v1.63.1-jb-ps5.2](https://github.com/chewlord76/save-garage-jb-ps5/tree/688ffb4c6534f6c1c49f6f65adab170436f7ee07). The Mac port and new interface are maintained here by [jthmz](https://github.com/jthmz).

Slotwave is an unofficial modified version. NotHGM does not make, check or support this port. Thanks to CoreyLyu76, earthonion, EizoVoid, Noamb15, spk-c and the other [contributors and testers](CREDITS.md). See the [original fork documentation](https://github.com/chewlord76/save-garage-jb-ps5/blob/688ffb4c6534f6c1c49f6f65adab170436f7ee07/README.md) for the upstream feature history.

Distributed under [GNU GPL v3](LICENSE) with the additional terms in [NOTICE], without warranty. Third-party artwork, fonts, icons and libraries retain their respective rights and licenses. GTA VI belongs to Rockstar Games and Take-Two Interactive. This fan project has no affiliation with Rockstar Games, Take-Two Interactive or Sony.

[NOTICE]: NOTICE
