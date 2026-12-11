# How it works

crDroid 12 is based on LineageOS 23.2 (Android 16). Neither knows the camellia hardware;
that comes from the **device tree**, **kernel** and **kernel modules** maintained by
[cristidclxvi](https://github.com/cristidclxvi), who ported the original camellia device tree of
[dm700-devs](https://github.com/dm700-devs/device_xiaomi_camellia) to Android 16. Android 16 officially needs a newer kernel than
camellia's 4.14 - the device tree therefore ships patches that adapt parts of Android to the old
kernel. This builder adds the parts needed to build all of that as crDroid.

## Local manifest (`manifests/crdroid-16.0/camellia.xml`)

| project | why |
|---|---|
| `cristidclxvi/android_device_xiaomi_camellia` | device tree: partitions, HALs, SELinux, the list of proprietary files, the 8 required patches |
| `cristidclxvi/android_kernel_xiaomi_camellia` | kernel 4.14 with backports |
| `cristidclxvi/android_kernel_modules_xiaomi_camellia` | Wi-Fi, Bluetooth and other drivers for that kernel |
| `LineageOS/android_hardware_mediatek`, `_device_mediatek_sepolicy_vndr`, `_hardware_xiaomi` | shared MediaTek / Xiaomi code |
| `cristidclxvi/android_vendor_mediatek_ims` | MediaTek IMS (VoLTE), pinned to a known commit |
| AOSP `prebuilts/clang/host/linux-x86` at `android-12.1.0_r27` | clang r383902, the compiler the kernel needs |
| `TogoFire/packages_apps_ViPER4AndroidFX` | ViPER4AndroidFX |

Up to crDroid 12.13 the local manifest also replaced 9 projects (CellBroadcastService, Telephony,
Iwlan, NeuralNetworks, keymint, aac, tremolo, hplip, broadcom wlan) with the LineageOS forks, because
crDroid still used the plain AOSP versions (without the CellBroadcastService fork the build failed).
Since crDroid 12.14 crDroid's own manifest uses these forks, so the replacements were removed.

## Patches

Applied by `scripts/06-prepare.sh`, idempotently (already applied ones are detected).

### `patches/device/` - on the device tree

| patch | what |
|---|---|
| `0003-camellia-include-ViPER4AndroidFX` | builds ViPER, registers its audio effect, SELinux `execmem` for the audio HAL; skipped with `WITH_VIPER=false` |
| `0004-camellia-leave-out-liboemcrypto-Widevine-L3` | on by default (`WIDEVINE_L3=true`, switch off with `false`): leaves `liboemcrypto.so` out of the vendor files, so Widevine cannot reach the TEE and falls back to L3. DRM video apps then use the normal decoder instead of the broken secure one and play in SD |
| `0005-camellia-let-the-hotspot-share-a-Wi-Fi-connection` | by fieldmar: the hotspot repeater (one Wi-Fi chip mode with station + access point, so turning the hotspot on no longer turns Wi-Fi off). It is part of the device tree since 23.2-20261207; the file is only used to **remove** it again with `HOTSPOT_REPEATER=false` |

Optional patches follow their switch in both directions: switching one off and running
`06-prepare.sh` again removes it from the device tree (a commit "Remove: ...").

Until December 2026 this folder also carried fieldmar's ViLTE (VoLTE) fix, the "gold" connectivity
firmware list and the Codec2 video decoder fix. cristidclxvi merged all of them into the device tree
with release 23.2-20261207, so they are no longer needed here.
fieldmar's own branch (`camellian-23.2`) additionally carries a few stock modem files; they are not
part of this builder, because I can only test without a SIM card.

### Required patches from the device tree

The device tree ships 10 patches for Android projects (three Bluetooth fixes, the Codec2 video
decoder fix, FM radio, LiveDisplay, sensors, two Wi-Fi fixes and the hotspot following the Wi-Fi
channel). `06-prepare.sh` applies them; a new patch without a target project in its list stops the
script with an error, so nothing is silently left out.

### `patches/crdroid-16.0/` - replacements

Currently none. A file here with the same name as a device tree patch replaces it for crDroid.
(Until December 2026 this held a crDroid version of the Connectivity patch; the device tree dropped
that patch with 23.2-20261207, because the kernel now has the needed BPF features backported.)

## Other steps in `06-prepare.sh`

- **gold firmware**: the 8 `soc2_2_*` connectivity firmware files are not in the stock ROM; they are
  downloaded from crDroid's camellia vendor repository and checked against the SHA-1 values in the
  device tree's `proprietary-files.txt`.
- **vendor files**: `extract-files.py` extracts ~1300 proprietary files from the stock MIUI 14
  recovery ROM. `wifi.cfg` is removed first, otherwise its fixup line would be appended on every run.
- **updater**: only with `OTA_URL` (see [ota-server.md](ota-server.md)).
- **signing**: checks that own keys (with the Bluetooth line) are installed, or none with `SIGNING=test`.

## Source state

Right after every sync `04-sync.sh` saves `repo manifest -r` - the exact upstream revision of every
project, before any patch is applied. `07-build.sh` copies it next to each build (`source-state.xml`) together
with the version of this repository (`build-info.txt`). Release tags of this repository carry such a
file as `manifests/known-good/<tag>.xml` ([updates.md](updates.md#known-good-states)).
