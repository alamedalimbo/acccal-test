# acccal

An automated 100% battery calibration manager for **Advanced Charging Controller (ACC)** on rooted Android devices.

`acccal` integrates into ACC's `loopCmd` daemon with zero extra background services to periodically run `acc -f 100` while preserving your daily charge limits.

## Features
* **Zero Extra Daemons:** Uses ACC's native loop.
* **Cycle-Based Mode (Default):** Triggers at *N* cycles (default: 10), paired with a 35-day safety net.
* **Days-Based Mode:** Triggers every *N* days (default: 14) for devices with unreliable cycle tracking.
* **Monthly Mode:** Triggers on or after a specified day (`01`–`28`).
* **Smart Guards:** 12-hour cooldown and boot clock validation.

## Requirements
* Rooted Android (Magisk, KernelSU, or APatch)
* **Advanced Charging Controller (ACC)** — install one of the following:
  * [seyedehsanhadi/acc (Fork)](https://github.com/seyedehsanhadi/acc/releases) **(Recommended)**
  * [VR-25/acc (Original)](https://github.com/VR-25/acc/releases)


## Installation
1. Download `install_acccal_1-X.sh` via [Releases](https://github.com/alamedalimbo/acccal/releases).
2. Run in a root terminal:
   ```sh
   su
   sh /sdcard/Download/install_acccal_1-X.sh
   ```

## Usage
Control `acccal` via root shell commands:

| Command | Description |
| :--- | :--- |
| `acccal status` | View active status and counts |
| `acccal cycle <N>` | Calibrate every *N* cycles |
| `acccal days <N>` | Calibrate every *N* days |
| `acccal monthly <DD>` | Calibrate on day *DD* of the month |
| `acccal now` | Force an immediate 100% calibration |
| `acccal on` / `off` | Toggle auto-calibration |
| `acccal log [clear]` | Manage calibration history logs |
| `acccal delete` | Remove ACC hook and clean up files |
