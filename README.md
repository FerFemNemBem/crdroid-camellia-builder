# crdroid-camellia-builder - Android 17 (crDroid 13)

Build **crDroid 13 (Android 17)** yourself for the **Redmi Note 10 5G / POCO M3 Pro 5G**
(codename `camellia` / `camellian`, MediaTek Dimensity 700) - on Windows 10/11 with one double-click,
or on Ubuntu 24.04 - optionally signed with your own keys and with updates from your own OTA server.

> [!NOTE]
> **This is the `android-17` branch.** The repository has one branch per Android version:
>
> | Branch | ROM | Base |
> |---|---|---|
> | [`android-16`](https://github.com/FerFemNemBem/crdroid-camellia-builder/tree/android-16) | crDroid 12 (Android 16) | LineageOS 23.2, device tree `lineage-23.2` |
> | **`android-17`** (this one) | crDroid 13 (Android 17) | LineageOS 24.0, device tree `lineage-24.0` |
>
> Each branch is complete on its own. Pick one and use only that branch.

> [!WARNING]
> **No warranty. Use at your own risk.**
> Flashing a custom ROM can erase all your data and, if something goes wrong, can leave your phone
> unable to boot. You alone are responsible for your device.
>
> This project is meant as a **test base for your own builds and experiments**. I do **not** use
> the phone as a daily driver - only as a test device.
>
> I have only tested this project **rudimentarily, on my own phone (M2103K19G) without a SIM card**.
> See [What has been tested](#what-has-been-tested).

> [!TIP]
> **Contributions are very welcome!** Ideas, test results from your phone (especially with a SIM card
> or another model variant), bug reports, fixes and pull requests - anything that makes this project
> better is appreciated, and so are discussions among users. I will try to look into the
> repository every now and then and to answer and include what comes in. Just do not rely on a quick
> reaction: this is a hobby project without guaranteed support, and there may be months in which I
> do not look in at all - so an answer may take a while.

## Just want to try it? There is a ready-made build

If you want to see what this guide produces before spending hours on building, take the ready-made
build of this branch from the [Releases](https://github.com/FerFemNemBem/crdroid-camellia-builder/releases)
page (tag `android17-r…`): built exactly with this branch and the default settings (public test keys,
Widevine L3) on a fresh WSL distribution. crDroid 13.2 from the same scripts, built with my own keys, runs on my phone
(see [What has been tested](#what-has-been-tested)).

**Complete installation guide - from unlocking the bootloader to the first start, for Windows and
Linux: [docs/install-example.md](docs/install-example.md)**

> [!IMPORTANT]
> The ready-made build is a **snapshot to try things out**. It will **not get regular updates** - for
> current security patches, build it yourself with this branch (switching from the ready-made build
> to your own build with test keys works without erasing your data).

## Credits

This project stands on the shoulders of others - without their work it would not exist:

- **[dm700-devs](https://github.com/dm700-devs/device_xiaomi_camellia)** - the original camellia
  device tree everything is based on (power HAL, SELinux policy, init files, overlays, build scaffolding)
- **[cristidclxvi](https://github.com/cristidclxvi)** - the port to current Android: the patches that let
  it run on the 4.14 kernel, one build for all models, hardware fixes, kernel and kernel modules
- **Sushrut1101** (dm700-devs) - chose the "gold" connectivity firmware back in 2023
- **[fieldmar](https://github.com/fieldmar/android_device_xiaomi_camellia)** - the VoLTE fix,
  restoring the gold firmware (which also fixes the Bluetooth headset microphone), the hotspot repeater
  mode and the video decoder fix - all part of cristidclxvi's device tree
- **MiCode** (Xiaomi) - the camellia kernel source drop
- **[crDroid](https://github.com/crdroidandroid)** and **[LineageOS](https://github.com/LineageOS)** -
  the ROM itself
- **[MindTheGapps](https://github.com/MindTheGapps)** - the optional Google apps

Details in [NOTICE](NOTICE).

> [!NOTE]
> I created this project together with **Claude**, an AI assistant by Anthropic - from finding the
> required fixes to writing the scripts and this documentation. Commits carry a `Co-Authored-By: Claude` line.

## What you get

- crDroid 13.x (Android 17, based on LineageOS 24.0), built from source on your own computer
- signed with the public test keys (default, nothing to manage) or with **your own release keys** (one setting, recommended for daily use)
- the fixes of the device tree: VoLTE, gold connectivity firmware, hotspot as a repeater (Wi-Fi stays
  connected and is shared), video decoder fix, Bluetooth fixes
- optional: OTA updates from **your own web server** through the built-in crDroid updater
- one double-click on a fresh Windows PC for everything, one double-click later to check for updates and rebuild

This repository itself only contains scripts, a manifest and patches. All source code, the
proprietary vendor files and the optional Google apps are downloaded from their original sources
while you build. The only ready-made ROM is the build on the Releases page.

## What has been tested

On my own Redmi Note 10 5G Global (M2103K19G), which I use **without a SIM card**, WLAN only:

| Works | Not tested |
|---|---|
| WLAN, Bluetooth audio (pairing, music, pause/resume, reconnect) | phone calls, SMS, mobile data, VoLTE, dual SIM (on my phone - see the test by wizm0hit below) |
| speaker, microphone, volume keys, local video, YouTube, Spotify, Disney+ (in SD, see below; 45 min without a problem), Netflix | wired headphones, FM radio |
| camera (rear photo and video with sound, front photo), GPS, compass, NFC | other models / variants (see [requirements](docs/requirements.md)) |
| display (brightness, auto brightness, rotation, refresh rate), fingerprint sensor, charging, charge control | long-term battery life |
| Google account and Play Store (MindTheGapps), hotspot (phone on 2.4 GHz Wi-Fi), OTA updates from an own server (Android 17 needs an extra permission, `06-prepare.sh` adds it) | |

**Tested by [wizm0hit](https://github.com/wizm0hit)** with the ready-made build `android17-r2` on a **Redmi Note 10T 5G (M2103K19I, India)**
with SIM cards from Jio and Airtel, December 2026 (fresh install):

| Works | Problems |
|---|---|
| **5G standalone (SA)** on Jio: mobile data and calls (calls move to LTE and back to 5G afterwards, as on stock MIUI) | none found |
| **5G NSA** on Airtel, with calls | |
| **dual SIM**: both SIMs register without a restart; calls, SMS and mobile data on both | |
| phone calls (incoming and outgoing), SMS (sending and receiving), VoLTE, mobile data on LTE | |
| Bluetooth earbuds (OPPO Enco 3 Pro), over 30 minutes without a drop | |
| fast charging (lock screen shows "Charging rapidly") | |

On `android17-r1` wizm0hit saw no 5G SA (Jio stayed on LTE), one crash of the messaging app
with a reboot while sending an SMS, and "unavailable" mobile data with two SIM cards. None of this
happened again on r2, and there were no unexpected reboots.

**Known problems:**
- **Widevine L1 / HD streaming**: with Widevine L1, Disney+ refuses playback ("something went wrong"): the licence is obtained (Widevine L1 works,
  HDCP 2.3), but the MediaTek *secure video path* fails - the protected memory in the TEE
  (GenieZone/MTEE) cannot be set up, so the secure video decoder stops. Stock MIUI with the same
  firmware (and an unlocked bootloader) plays fine, so the cause is on the kernel side, not the
  firmware. Reported upstream / under investigation. **Therefore the build uses Widevine L3 by
  default** (`WIDEVINE_L3=true` in `config.env`): Disney+ and similar apps play, but only in SD.
  Set it to `false` once the kernel is fixed.
- **Netflix** logs in and plays on my phone (crDroid 13.2, built with my own keys; not yet checked with
  the test keys). The app queries Google's Play Integrity, and a phone with an unlocked bootloader only
  passes *basic integrity* - so this can change with any app update, as on practically every custom ROM.

## Requirements in short

- a PC with **8+ CPU threads (16 recommended), 32+ GB RAM (64 recommended), ~450 GB free SSD space**
- **64 GB swap** for WSL/Linux: Android 17's build analysis alone needs about 46 GB of memory
  (`build-all.bat` sets it up on Windows)
- **Windows 10/11** (WSL2 is installed automatically) or **Ubuntu 24.04**
- a phone with an **unlocked bootloader** and **MIUI 14 firmware**
- patience: the first run takes about 6-10 hours

**For reference, my numbers** (16 threads, 62 GB RAM of which 45 GB for WSL2 plus 64 GB swap,
SATA SSD, 100 Mbit/s DSL line; complete run of `build-all.bat` on a fresh WSL distribution):

| | time | disk space |
|---|---|---|
| first download of the sources | 1 h 54 min (+3 h of automatic retries, see requirements) | ~150 GB |
| first build, empty compiler cache | **4 h 25 min** | |
| whole first run | **9 h 34 min** | WSL virtual disk **409 GB** |
| later builds (cache warm, few changes) | 10-60 min | +1.2 GB per finished build |

Details: [docs/requirements.md](docs/requirements.md)

## Quick start

**Windows 10/11 (nothing needs to be installed before):**

1. Download this branch: **Code -> Download ZIP** on the `android-17` branch page (or
   `git clone -b android-17 https://github.com/FerFemNemBem/crdroid-camellia-builder.git`) and unpack it,
   for example to `D:\crdroid-camellia-builder-android-17`.
2. Double-click **`build-all.bat`** in that folder.

It installs WSL if needed (one administrator prompt, then restart Windows and double-click
`build-all.bat` again), suggests memory settings for WSL, creates its own Ubuntu 24.04 distribution
(`crdroid-camellia-17`, you choose the folder - about 450 GB), sets it up and builds. **Then wait about
6-10 hours** - no need to watch it. With the default test keys it asks nothing more; the build runs
inside tmux with a status bar (current step, elapsed time, disk usage). Close the window any time -
it keeps running; double-click `build-all.bat` again to see it or to resume after an interruption.

The finished ROM ends up in the folder `crdroid17-out\builds\<date-time>` next to the repository folder.
Install it: [docs/flash.md](docs/flash.md). Later updates: double-click `scripts\windows\update.bat`
([docs/updates.md](docs/updates.md)).

**Ubuntu 24.04 (native):**

```bash
git clone -b android-17 https://github.com/FerFemNemBem/crdroid-camellia-builder.git
cd crdroid-camellia-builder
cp config.env.example config.env     # optional: adjust paths and options
bash scripts/01-setup-host.sh        # packages, repo tool, ccache   (once)
bash scripts/build-all.sh            # everything else, inside tmux (several hours)
```

**Step by step instead of `build-all.sh`** (details in [docs/build.md](docs/build.md)):

```bash
bash scripts/02-check-host.sh        # is this computer ready?
bash scripts/03-download.sh          # stock ROM for the vendor files (+ GApps if enabled)
tmux new -s build                    # recommended for the long steps
bash scripts/04-sync.sh              # source code, ~150 GB         (1-3 h)
bash scripts/05-keys.sh              # own signing keys - only with SIGNING=own
bash scripts/06-prepare.sh           # patches, firmware, vendor files
bash scripts/07-build.sh             # build                        (4-5 h the first time)
bash scripts/08-publish.sh           # optional: upload to your own OTA server
```

## Documentation

| | |
|---|---|
| [requirements.md](docs/requirements.md) | hardware, phone models, firmware, bootloader |
| [setup.md](docs/setup.md) | what build-all.bat does on Windows, manual setup of Ubuntu or WSL2 |
| [build.md](docs/build.md) | the build, step by step |
| [install-example.md](docs/install-example.md) | installing the ready-made build - complete, for beginners |
| [flash.md](docs/flash.md) | installing your own build, GApps, updates, rescue |
| [updates.md](docs/updates.md) | staying up to date, known-good states |
| [signing.md](docs/signing.md) | own keys vs. test keys, backups |
| [ota-server.md](docs/ota-server.md) | optional: updates from your own server |
| [how-it-works.md](docs/how-it-works.md) | what the manifest and every patch do and why |
| [troubleshooting.md](docs/troubleshooting.md) | known problems and their solutions |

## Working on it with Claude

The repository contains notes for the AI assistant Claude, so you can continue where this project
left off - debugging a failed build, adapting a patch after an upstream change, analysing a phone
log or preparing a new release:

- [`CLAUDE.md`](CLAUDE.md) - project overview and hard rules (Claude Code reads it automatically)
- [`.claude/skills/crdroid-camellia-builder/SKILL.md`](.claude/skills/crdroid-camellia-builder/SKILL.md) -
  the known pitfalls with their fixes and step-by-step procedures for maintenance

Open the repository with [Claude Code](https://claude.com/claude-code) and describe your problem.
Without Claude these files are still a readable summary of everything learned while building this.

## Configuration

Everything that differs between computers lives in `config.env` (copy of
[config.env.example](config.env.example), ignored by git; `build-all.bat` creates it on Windows):
directories, number of jobs, GApps download, Widevine L3, signing mode, OTA server. Without a
`config.env` sensible defaults are used.

## License

[Apache License 2.0](LICENSE). This project is not affiliated with crDroid, LineageOS or Xiaomi.
