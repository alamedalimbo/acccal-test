# acccal — ACC Auto-Calibration Manager

[![Latest Release](https://shields.io)](https://github.com)
[![Total Downloads](https://shields.io)](https://github.com)

Lightweight CLI & daemonless `loopCmd` hook for **Advanced Charging Controller (ACC)** by [vr25](https://github.com) (Magisk / KernelSU / APatch). Automatically triggers periodic 100% calibration charges (`acc -f 100`) without breaking your daily charge limit or running extra background daemons.

### 📲 Install / Update
Download **`install_acccal.sh`** from [Releases](https://github.com) and run as root:
```sh
su
sh /sdcard/Download/install_acccal.sh
```

### 🛠️ Commands

| Command | Action |
| :--- | :--- |
| `acccal status` | Check active state, ACC hook, & battery cycle counts |
| `acccal cycle <N>` | Calibrate every `N` cycles *(default: 10)* |
| `acccal days <N>` | Calibrate every `N` days *(default: 14)* |
| `acccal monthly <DD>` | Calibrate on/after day `DD` (`01`–`28`) each month |
| `acccal now` | Force a 100% calibration immediately |
| `acccal log [clear]` | View or clear calibration history log |
| `acccal on` / `off` | Enable or pause auto-calibration |
| `acccal delete` | Remove ACC hook & delete all files |

### 🛡️ Built-in Protections
* **35-Day Stalled-Cycle Safety Net** if the kernel battery cycle counter freezes
* **Boot Clock Guard** waits for NTP time sync before checking schedules
* **12-Hour Cooldown** prevents duplicate triggers
