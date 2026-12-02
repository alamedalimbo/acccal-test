# acccal

An automated 100% battery calibration manager for **Advanced Charging Controller (ACC)** on rooted Android devices.


## Features
* **Flexible Execution Architecture:** Choose between zero-daemon native ACC hooks (Build 1201+) or a lightweight 15-minute background loop (Build 1200).
* **Cycle-Based Mode (Default):** Triggers every *N* battery cycles (default: `10`), paired with a 35-day stalled-cycle safety net and a 30-day fallback if `cycle_count` is unreadable.
* **Days-Based Mode:** Triggers every *N* days (default: `14`) for devices with unreliable cycle tracking.
* **Monthly Mode:** Triggers on or after a specified day of the month (`01`–`28`).
* **Smart Guards:** Includes a 12-hour cooldown timer, boot system-clock validation (`>= 2026`), and automatic log rotation (caps at 250 lines).

## Requirements
* Rooted Android (**Magisk**, **KernelSU**, or **APatch**)
* **Advanced Charging Controller (ACC)** — install one of the following and reboot once to initialize:
  * [seyedehsanhadi/acc (Fork)](https://github.com/seyedehsanhadi/acc) **(Recommended)**
  * [VR-25/acc (Original)](https://github.com/VR-25/acc)

## Installation
1. Download from the **Releases** page
  
2. Run in a root terminal (upgrades preserve existing settings and baselines):
   ```sh
   su -c sh /sdcard/Download/install_acccalv1-X_XXXX.sh
   ```

## Usage
Control `acccal` via root shell commands:

| Command | Description |
| :--- | :--- |
| `acccal status` | View active status, hook/loop state, and cycle counts |
| `acccal cycle <num>` | Calibrate every *num* cycles |
| `acccal days <num>` | Calibrate every *num* days |
| `acccal monthly <DD>` | Calibrate on or after day *DD* (`01`–`28`) of the month |
| `acccal now` | Force an immediate 100% calibration and reset baselines |
| `acccal plugcheck` | Run the schedule check immediately |
| `acccal on` / `acccal off` | Enable or pause auto-calibration |
| `acccal log [clear]` | View calibration history/errors or clear the log |
| `acccal about` / `version` | View script version, file paths, and credits |
| `acccal help` | Display the CLI help menu |
| `acccal uninstall` | Remove hooks/daemons and delete all acccal files, logs, and shortcuts *(older builds use `acccal delete`)* |
