# Setting up the build computer

You need a Linux environment: either **Windows 10/11 with WSL2** (set up automatically by
`build-all.bat`) or **Ubuntu 24.04 directly**. Afterwards both ways are identical.

## A) Windows 10/11: `build-all.bat` (recommended)

Nothing needs to be installed before.

1. Download this branch: on GitHub switch to the branch **`android-17`**, then **Code -> Download ZIP**,
   and unpack it, e.g. to `D:\crdroid-camellia-builder-android-17`. (With Git for Windows:
   `git clone -b android-17 https://github.com/FerFemNemBem/crdroid-camellia-builder.git`.)
   Keeping the repository on a Windows drive lets you edit `config.env` with any editor and use the
   double-click update later.
2. Double-click **`build-all.bat`** in that folder.

What it does, step by step (each step is skipped when it is already done, so you can start it again
at any time):

| step | what happens | your part |
|---|---|---|
| WSL | installs WSL if it is missing | confirm the administrator prompt, **restart Windows**, double-click `build-all.bat` again |
| memory | suggests values for `C:\Users\<you>\.wslconfig` (see below) and writes them if you agree (old file kept as `.wslconfig.backup`) | answer two questions |
| distribution | downloads Ubuntu 24.04 and creates the WSL distribution `crdroid-camellia-17` - your other distributions are not touched | choose the folder for its virtual disk (~450 GB, ideally SSD) |
| config.env | creates `config.env` from `config.env.example`; finished builds go to `crdroid17-out` next to the repository folder | - |
| Ubuntu | `scripts/01-setup-host.sh`: build packages, `repo` tool, ccache; creates your Linux user (named after your Windows user, sudo without password) | - |
| build | `scripts/build-all.sh` inside tmux: check, downloads, sources, keys, prepare, build | wait several hours |

### WSL memory

WSL only uses half of your RAM by default, which is too little for the build - but **Windows needs
at least 16 GB for itself**. `build-all.bat` suggests RAM minus 16 GB (at most 80 %) and 64 GB swap (Android 17 needs it for the build analysis),
for example on a 64 GB PC:

```ini
[wsl2]
memory=48GB
processors=16
swap=64GB
```

**PCs with less than 48 GB RAM** (for example a 32 GB laptop): `build-all.bat` leaves Windows only
8 GB, gives WSL the rest (~24 GB) and at least 32 GB swap; the number of parallel jobs is limited to
one per 2 GB RAM. The build works but takes clearly longer, and the PC should do nothing else meanwhile.

The swap file (`swap.vhdx`) lives in your Windows temp folder on C: and grows while the build needs
it - keep enough space free there, or move it with `swapFile=D:\\WSL\\swap.vhdx` in the same section.

The settings apply to every WSL distribution and take effect after `wsl --shutdown`. **This stops all
running WSL distributions**, so `build-all.bat` asks before.

> [!WARNING]
> Do not give WSL more. During the build WSL uses everything it is allowed to. With 50 of 62 GB, my
> Windows was left with almost no free memory, became unusable for minutes and finally the WSL VM
> was stopped hard - files written shortly before were lost and the WSL disk was damaged (repair:
> [troubleshooting.md](troubleshooting.md)). Also let Windows **manage the page file size
> automatically** (*System -> About -> Advanced system settings -> Performance -> Settings ->
> Advanced -> Virtual memory*) and keep **20+ GB free on drive C:** so it can grow when needed.

### Working inside the distribution

You only need this for manual steps (step-by-step build, troubleshooting). Open the distribution
from PowerShell with `wsl -d crdroid-camellia-17`. You start in your Linux home folder; type **`ccb`** (a
shortcut installed by the setup) to jump into the repository folder. Windows drives appear under
`/mnt/` with a **lower-case letter**: `D:\crdroid-camellia-builder-android-17` is
`/mnt/d/crdroid-camellia-builder-android-17`.

> [!IMPORTANT]
> **Every command of this guide is run inside the repository folder** (`ccb`). A message like
> `scripts/02-check-host.sh: No such file or directory` means you are in the wrong folder.

> [!IMPORTANT]
> The **source tree must live inside the Linux file system** (the default `WORK_DIR=$HOME/android`).
> On a Windows drive (`/mnt/c`, `/mnt/d`, ...) the build is extremely slow and fails.
> Finished builds (`OUTPUT_DIR`) may be on a Windows drive, which is convenient.

## B) Ubuntu 24.04 (native)

```bash
sudo apt-get install -y git
git clone -b android-17 https://github.com/FerFemNemBem/crdroid-camellia-builder.git
cd crdroid-camellia-builder
bash scripts/01-setup-host.sh
```

Open a new terminal afterwards. The setup installs the shortcut `ccb`, which jumps into the
repository folder - all commands of this guide are run from there. Then `bash scripts/build-all.sh`
or the single steps in [build.md](build.md).

## Configuration

Optional - without a `config.env` the defaults are used (test keys, GApps download, Widevine L3,
results in `~/crdroid-out`; on Windows `build-all.bat` creates a `config.env` with the results in
`crdroid17-out` next to the repository folder). To change something:

**Windows (repository on a Windows drive):** open `config.env` in the repository folder with Notepad
(right-click -> *Open with*). If you create it yourself: copy `config.env.example` and rename the copy
to **`config.env`** - turn on *View -> Show -> File name extensions* first, otherwise Windows may
silently name it `config.env.txt`. Windows line endings are fine.

**Linux / inside Ubuntu:**

```bash
ccb
cp config.env.example config.env
nano config.env          # save: Ctrl+O, Enter; quit: Ctrl+X
```

All settings are explained in the file. The most important ones:

| setting | meaning |
|---|---|
| `WORK_DIR` | source tree, cache and keys (~400 GB, Linux file system) |
| `OUTPUT_DIR` | finished builds, downloads, logs; on WSL a Windows drive is handy, e.g. `/mnt/d/crdroid17-out` (= `D:\crdroid17-out`, lower-case letter!) |
| `WITH_GAPPS` | download MindTheGapps (default on; they are never built in) |
| `WIDEVINE_L3` | Widevine L3 instead of L1 (default on: L1 cannot play DRM video with the current kernel; L3 plays in SD) |
| `SIGNING` | `test` (default, nothing to manage) or `own` (recommended for daily use and OTA), see [signing.md](signing.md) - decide before the first installation |
| `OTA_URL` / `OTA_UPLOAD` | only for your own update server, see [ota-server.md](ota-server.md) |
| `WSL_DISTRO` | name of the WSL distribution (default `crdroid-camellia-17`) |

Then check everything (inside the repository folder - `ccb`):

```bash
bash scripts/02-check-host.sh
```

All lines should say `OK` (a `NOTE` is fine). Continue with [build.md](build.md).
