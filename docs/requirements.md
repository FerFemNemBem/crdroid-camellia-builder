# Requirements

## Computer

| | minimum | recommended |
|---|---|---|
| CPU | 8 threads | 16 threads or more |
| RAM | 32 GB (the PC then does nothing else while building) | 64 GB |
| free disk space | ~350 GB for the source tree and cache, ~15 GB for the results | an SSD; a hard disk works but is very slow |
| operating system | Ubuntu 24.04 (native) | or Windows 10/11 with WSL2 |
| internet | the first download is about 100 GB | a stable connection |

Other Linux distributions may work but are not tested.

### Measured on my PC

16 CPU threads, 62 GB RAM (50 GB assigned to WSL2), SATA SSD, internet via a **100 Mbit/s DSL line**.
Values from a complete run of `build-all.sh` on a fresh WSL distribution, following this guide (18.11.2026, crDroid 12.14):

| step | time | disk space |
|---|---|---|
| stock ROM + MindTheGapps download (`03-download.sh`) | 6 min | ~4 GB |
| first download of the sources (`04-sync.sh`) | 42 min | 125-150 GB |
| first build with an empty compiler cache (`07-build.sh`) | 4 h 25 min | |
| **whole first run (`build-all.sh`)** | **5 h 17 min** | **about 270 GB** (sources + build output + cache) |
| later builds | 7-15 min (cache warm) up to ~2 h (big crDroid update) | +1.3 GB per finished build in `OUTPUT_DIR` |

The finished ROM (ZIP) is about 1.3 GB.

Breakdown of the 270 GB: sources ~125 GB, build output (`out/`) ~130 GB, compiler cache ~12 GB after
the first build (grows with later builds up to `CCACHE_SIZE`, default 50 GB). Add ~4 GB of downloads. On a slower computer, a hard
disk or a slower connection, multiply the times accordingly - and plan for 350-400 GB.

### Measured on a 32 GB laptop

12 CPU threads, 32 GB RAM - `build-all.bat` gave WSL2 22 GB plus 32 GB swap and limited the build to
11 parallel jobs. Complete run of `build-all.bat` on a fresh WSL distribution (19./20.12.2026,
crDroid 12.14; the PC shared the same DSL line during the download):

| step | time |
|---|---|
| stock ROM + MindTheGapps download | 24 min |
| first download of the sources | 1 h 33 min |
| first build with an empty compiler cache | **10 h 40 min** |
| **whole first run** | **12 h 39 min**, about 265 GB |

It works, but the laptop is busy with nothing else for half a day. Leave it plugged in and switch
off sleep mode while it builds.

## Phone

The device tree covers **camellia / camellian**:
Redmi Note 10 5G, Redmi Note 10T 5G, Redmi Note 11 SE and POCO M3 Pro 5G (MediaTek Dimensity 700, MT6833).

> [!IMPORTANT]
> I have only tested **M2103K19G (Redmi Note 10 5G Global)**, and only without a SIM card.
> Other variants should work with the same build, but nobody has confirmed it yet - test results are welcome.

Find your model number in *Settings -> About phone -> All specs* or on the box. NFC models are
"camellian"; the ROM detects the variant itself.

### Firmware

The phone must run **MIUI 14 firmware (Android 13)**. The custom ROM only replaces the system;
modem, bootloader, TEE and other firmware stay as they are. Do not install HyperOS firmware - it is
not supported by this device tree.

**Recommended: MIUI V14.0.6.0 Global**, the version the vendor files of the build are extracted
from - firmware and vendor files then match. How to put it on the phone:
[flash.md -> Firmware](flash.md#firmware-miui-14060-global). My phone first ran the EEA V14.0.4.0
firmware - crDroid booted and worked with it too. I then switched to V14.0.6.0 Global, which my
current builds run on. Other MIUI 14 versions should also work, but I have not tried them.

### Unlocked bootloader

The bootloader must be unlocked. Xiaomi does this with its official **Mi Unlock** tool and a Xiaomi
account; depending on the account there is a waiting period of several days (for me: 7 days).
Step by step, for Windows (official) and with hints for Linux:
[install-example.md -> Unlock the bootloader](install-example.md#2-unlock-the-bootloader).

> [!CAUTION]
> **Never re-lock the bootloader** while a custom ROM is installed. On this phone that leads to a
> device that no longer boots and can only be rescued with special tools. In Xiaomi's Mi Flash tool
> never use "clean all and lock", and never run `flash_all_lock.bat` or `fastboot oem lock` /
> `fastboot flashing lock`.

### Backups

Installing the ROM the first time requires **Format data**: everything on the phone, including
photos and internal storage, is erased. Back up what you need first.

## Tools on the PC

- **platform-tools** (adb and fastboot) from Google to flash the phone - what they are and how to
  install them: [flash.md](flash.md#platform-tools-adb-and-fastboot)
- everything needed for building is installed by `scripts/01-setup-host.sh`
- no account is needed; GitHub is only used anonymously
