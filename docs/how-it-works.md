# How it works

crDroid 13 is based on LineageOS 24.0 (Android 17). Neither knows the camellia hardware;
that comes from the **device tree**, **kernel** and **kernel modules** maintained by
[cristidclxvi](https://github.com/cristidclxvi), who ported the original camellia device tree of
[dm700-devs](https://github.com/dm700-devs/device_xiaomi_camellia) to current Android. Android 17 officially needs a newer kernel than
camellia's 4.14 - the device tree therefore ships patches that adapt parts of Android to the old
kernel. This builder adds the parts needed to build all of that as crDroid.

## Local manifest (`manifests/crdroid-17.0/camellia.xml`)

| project | why |
|---|---|
| `cristidclxvi/android_device_xiaomi_camellia` (`lineage-24.0`) | device tree: partitions, HALs, SELinux, the list of proprietary files, the 12 required patches |
| `cristidclxvi/android_kernel_xiaomi_camellia` | kernel 4.14 with backports |
| `cristidclxvi/android_kernel_modules_xiaomi_camellia` | Wi-Fi, Bluetooth and other drivers for that kernel |
| `LineageOS/android_hardware_mediatek`, `_device_mediatek_sepolicy_vndr`, `_hardware_xiaomi` | shared MediaTek / Xiaomi code |
| `cristidclxvi/android_vendor_mediatek_ims` | MediaTek IMS (VoLTE), pinned to a known commit |
| AOSP `prebuilts/clang/host/linux-x86` at `android-12.1.0_r27` | clang r383902, the compiler the kernel needs |

## Patches

Applied by `scripts/06-prepare.sh`, idempotently (already applied ones are detected).

### `patches/device/` - on the device tree

| patch | what |
|---|---|
| `0001-camellia-leave-out-liboemcrypto-Widevine-L3` | on by default (`WIDEVINE_L3=true`, switch off with `false`): leaves `liboemcrypto.so` out of the vendor files, so Widevine cannot reach the TEE and falls back to L3. DRM video apps then use the normal decoder instead of the broken secure one and play in SD |
| `0002-camellia-do-not-ship-the-LineageOS-update-feed-overlay` | always: since 24.0-20261225 the device tree installs an overlay that points the updater at cristidclxvi's LineageOS release feed. crDroid uses the same updater app, so the overlay would replace crDroid's update URL and your own `OTA_URL` with a feed of LineageOS builds. The patch leaves it out |

The patch follows its switch in both directions: switching it off and running `06-prepare.sh` again
removes it from the device tree (a commit "Remove: ...").

fieldmar's fixes (ViLTE/VoLTE, the "gold" connectivity firmware list, the hotspot repeater and the Codec2
video decoder fix) are part of cristidclxvi's device tree, so they need no patch here. fieldmar's own
branch additionally carries a few stock modem files; they are not part of this builder, because I can
only test without a SIM card.

### Required patches from the device tree

The device tree ships 12 patches for Android projects (three Bluetooth fixes, the Codec2 video
decoder fix, FM radio, LiveDisplay, sensors, two Wi-Fi fixes, the hotspot following the Wi-Fi
channel, wpa_supplicant re-reading the channel list after the country is set (5 GHz DFS channels)
and a dead default APN removed from `vendor/apn`). `06-prepare.sh` applies them; a new patch without a target project in its list stops the
script with an error, so nothing is silently left out.

## Other steps in `06-prepare.sh`

- **gold firmware**: the 8 `soc2_2_*` connectivity firmware files are not in the stock ROM; they are
  downloaded from crDroid's camellia vendor repository and checked against the SHA-1 values in the
  device tree's `proprietary-files.txt`.
- **vendor files**: `extract-files.py` extracts ~1300 proprietary files from the stock MIUI 14
  recovery ROM. `wifi.cfg` gets the line `SapCheckPmkidInDriver 0` (WPA3 hotspot clients); the script checks it is there exactly once.
- **updater**: only with `OTA_URL` (see [ota-server.md](ota-server.md)). Besides the URL it gets the
  permission `ACCESS_LOCAL_NETWORK`: Android 17 silently blocks connections into the home network for
  apps without it, so an OTA server at home would just time out.
- **signing**: checks that own keys (with the Bluetooth line) are installed, or none with `SIGNING=test`.

## Source state

Right after every sync `04-sync.sh` saves `repo manifest -r` - the exact upstream revision of every
project, before any patch is applied. `07-build.sh` copies it next to each build (`source-state.xml`) together
with the version of this repository (`build-info.txt`). Release tags of this repository carry such a
file as `manifests/known-good/<tag>.xml` ([updates.md](updates.md#known-good-states)).
