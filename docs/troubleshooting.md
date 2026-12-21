# Troubleshooting

Logs: `$OUTPUT_DIR/logs/<step>.log`. Search them for `FAILED:`, `error:` or `!!!`.

## Downloads

**The stock ROM download is very slow** - `03-download.sh` already picks the fastest Xiaomi mirror
(see the measured speeds in `$OUTPUT_DIR/logs/03-download.log`). If all are slow, try again later
(evenings are often busy) or set your own mirror list with `STOCK_MIRRORS` in `config.env`.
Interrupting is safe: running the script again resumes the download.

## Sync

**`429 Too Many Requests` / `RESOURCE_EXHAUSTED`** - the Google/GitHub servers limit downloads.
`04-sync.sh` waits and retries five times. Lower `SYNC_JOBS` (e.g. 4) if it keeps happening, or try
later.

**The progress shows "51h left" (or similar)** - normal in the first minutes; the estimate settles
once more data has been processed.

## Prepare

**`!!! ... does not apply`** - upstream changed the code a patch touches. See
[updates.md](updates.md#when-a-patch-no-longer-applies).

**`stock ROM missing or not verified`** - run `scripts/03-download.sh`. If the checksum keeps failing,
delete the ZIP in `$OUTPUT_DIR/downloads` and download again.

**`wifi.cfg: SapCheckPmkidInDriver 2x instead of 1x`** - should not happen anymore (the file is
removed before extraction); run `06-prepare.sh` again.

## Build

**Killed / out of memory / the PC freezes** - not enough RAM. On WSL raise `memory=` and `swap=`
in `.wslconfig` (then `wsl --shutdown`), or lower `JOBS` in `config.env`.

**`soong_build` killed / "out of memory" right at the start of the build** - Android 17's build
analysis needs ~46 GB in a single process. RAM plus swap must be at least ~80 GB: set `swap=64GB` in
`.wslconfig` (then `wsl --shutdown`; `build-all.bat` suggests it). Lowering `JOBS` does not help here.

**Disk full** - source tree, build output and cache need ~400 GB (on WSL: the virtual disk grows to ~410 GB).

**WSL: deleted files, but the disk file on Windows stays big** - the virtual disk (`ext4.vhdx`) grows
automatically but does not shrink by itself. Automatic reclaiming for "sparse" disks is still
experimental in WSL and often does nothing. Reliable way (PowerShell **as administrator**;
`wsl --shutdown` stops **all** WSL distributions):

```powershell
wsl -d <distribution> -- sudo fstrim -av
wsl --shutdown
wsl --manage <distribution> --set-sparse false
diskpart
```
```
select vdisk file="<folder>\ext4.vhdx"
attach vdisk readonly
compact vdisk
detach vdisk
exit
```
`compact vdisk` takes up to half an hour for a large disk. diskpart refuses sparse files ("must not be
set as sparse"), hence switching it off first. **Leave sparse switched off afterwards**: my
disk was damaged shortly after switching it back on (see the next entry), and Microsoft itself had
disabled sparse disks for a while because of data loss. Compact by hand when needed instead.

**Build fails with syntax errors in files that are fine on GitHub, or git reports `index file corrupt`,
`bad signature 0x00000000`, `bad shallow line`** - the ext4 file system inside the WSL disk lost
writes, typically after the WSL VM was stopped hard (crash, forced shutdown, sleep during a build).
Files that were written shortly before are cut off or full of zeros. `dmesg | grep EXT4-fs` shows
errors and "Remounting filesystem read-only". Repair it from **another** distribution (PowerShell as
administrator; `wsl --shutdown` stops all distributions):

```powershell
wsl --shutdown
wsl --manage <distribution> --set-sparse false
wsl --mount --vhd "<folder>\ext4.vhdx" --bare
wsl -d <other distribution>
```
```bash
lsblk -o NAME,SIZE,MOUNTPOINT          # the disk of the right size WITHOUT mount point
sudo e2fsck -f -y -D /dev/sdX
exit
```
```powershell
wsl --unmount "<folder>\ext4.vhdx"
```

e2fsck repairs the structure, not file contents. Afterwards, in the damaged distribution, repair the
source tree and throw away the build output (it may contain zeroed files that end up in the image
unnoticed; ccache checks its own entries and can stay):

```bash
cd "$WORK_DIR/crdroid"            # your WORK_DIR from config.env
repo list -p | while read -r p; do
  g=$(git -C "$p" rev-parse --absolute-git-dir 2>/dev/null) || { echo "BROKEN: $p"; continue; }
  rm -f "$g/index.lock"
  git -C "$p" status >/dev/null 2>&1 || { rm -f "$g/index"; git -C "$p" reset -q 2>/dev/null || { echo "BROKEN: $p"; continue; }; }
  git -C "$p" ls-tree -r HEAD >/dev/null 2>&1 || { echo "BROKEN: $p"; continue; }
  git -C "$p" checkout -q -- .
done
rm -rf out
```
Projects listed as `BROKEN` (usually a zeroed `.git/shallow`): delete them and fetch them again with
`rm -rf <path> .repo/projects/<path>.git` and `repo sync -c -d --force-sync <path>`. Then run the
build again; `06` re-applies all patches. Signing keys live outside the source tree - check them with
`openssl x509 -noout -in <key>.x509.pem` and restore from your backup if needed.

## Phone

**"Bluetooth keeps stopping", the switch flips back** - own keys without the Bluetooth line in
`keys.mk`. Run `bash scripts/05-keys.sh` (adds it), rebuild, install. Details: [signing.md](signing.md).
Check with `adb logcat | grep "No match for app"` - no output means every system app got its
SELinux domain.

**Disney+ (or another DRM video app) shows "something went wrong" when playing** - the MediaTek
secure video path does not work with the source-built kernel (details in the README, "Known
problems"). Check that `WIDEVINE_L3=true` (the default) in `config.env`, rebuild and install the update.
Widevine then reports L3 (check with the app *DRM Info*) and videos play in SD. Some apps remember
the old security level - clear their app data once. Expected in *DRM Info*: Security Level L3, a different
system ID, Max HDCP Level "None". Set it back to `false` when the kernel is fixed.

**Updater still shows the installed build as "download complete" and offers to install it again** -
the updater keeps downloaded files until they are deleted. Harmless; delete the entry in the updater
to free the space (about 1.2 GB). Installing it again would just rewrite the same version.

**GitHub answers `429 Too Many Requests`** - many syncs and API checks in a short time. Wait an hour
and run the step again. The build itself does not depend on it: all patches are in this repository.

**Apps or System UI crash ("device lost", crashes in `libgpu_aux.so`) after changing the GPU renderer**
- do not force the renderer to **Vulkan** in *Developer options*. The closed MIUI 14 graphics drivers
cannot handle Android's UI and video on Vulkan (found by fieldmar). Set it back to the default
(OpenGL); this ROM never turns Vulkan on by itself.

**Sideload stops at 47 %** - normal. The phone shows the real result.

**Play Store crashes right after opening; logcat: `SecurityException: You either need MANAGE_USERS or
CREATE_USERS permission to: query users`** - the Google apps are missing from the system, usually after
a ROM update without installing MindTheGapps again. The Play Store that updated itself into your data
is still there, but without the system copy it gets no privileged permissions. Check with
`adb shell pm list packages -s | grep -E "vending|gms"` (empty = missing). Fix: `adb reboot sideload`,
sideload MindTheGapps, reboot - apps and data stay. Do **not** uninstall the Play Store.

**Updater says "The update check failed. Try again later"** - normal without an own OTA server
(`OTA_URL` empty, also in the ready-made build): there are no official crDroid builds for camellia.
Update by sideloading, see [flash.md](flash.md#updating-later). **With** an own OTA server on
Android 17: the updater needs the permission `ACCESS_LOCAL_NETWORK` for a server in the home network,
otherwise the check just times out - `06-prepare.sh` adds it; builds made before this fix need it once
by sideload. Also check that the phone is not in a guest Wi-Fi (no access to the home network).

**`08-publish.sh` cannot reach the OTA server by name, although `ping` to its IP works** - a VPN on
the build PC often blocks DNS requests to the home router (WSL uses Windows' DNS settings). Check with
`nslookup <server name> <router IP>`; disconnect the VPN for the upload and run `scripts/08-publish.sh`
again - no rebuild needed. The phone is not affected, it asks the router itself.

**OTA download on the phone is slow** - the updater can download over several connections at once
(setting in the updater).

**Hotspot: devices cannot connect, or it is very slow** - the chip has a single radio, so the hotspot
runs on the channel of the phone's own Wi-Fi connection. If your router uses a 5 GHz DFS channel
(52-144), devices may see the hotspot but cannot connect. Connect the phone to a **2.4 GHz** network
(on many routers: give the 2.4 GHz band its own network name) - then the hotspot works at normal speed
(tested: about half of the phone's own Wi-Fi speed arrives at the connected laptop).

**Updater finds nothing** - the installed build is the newest (expected), `os_sdk_level` is missing
in the JSON (use `08-publish.sh`), the URL in the build differs from `OTA_URL` (build and install
once more), or the phone cannot reach the server (open the JSON URL in the phone's browser).

**Boot loop after `fastboot -w`** - on camellia `fastboot -w` reports success but does not actually
wipe the data partition. Boot into the recovery (*Volume up + Power*, or `fastboot reboot recovery`)
and use **Factory reset -> Format data / factory reset** instead.

**Phone does not boot after an update** - after a few failed attempts it switches back to the
previous slot. Otherwise see [flash.md](flash.md#if-something-goes-wrong).

## Collecting a log from the phone

```
adb logcat -b all -c
(reproduce the problem)
adb logcat -b all -d > logcat.txt
```
