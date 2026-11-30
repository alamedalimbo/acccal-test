# acccal

An automated 100% battery calibration manager for **Advanced Charging Controller (ACC)** on rooted Android devices (Magisk, KernelSU, APatch).

`acccal` hooks directly into ACC's native `loopCmd` daemon—requiring **zero extra background daemons**—to periodically trigger `acc -f 100` so your battery stays calibrated while keeping your daily charge limit intact.

## Features
* **Zero Extra Daemons:** Runs cleanly inside ACC's existing `loopCmd` loop.
* **Cycle-Based Mode (Default):** Triggers a 100% calibration charge every *N* battery cycles (default: 10 cycles), with an automatic 30-day fallback if `cycle_count` is unreadable.
* **Monthly Mode:** Triggers on or after a specific day of the month (`01`–`28`).
* **Smart Cooldown:** Built-in 12-hour cooldown prevents repeated triggers.

## Requirements
* Rooted Android (Magisk, KernelSU, or APatch)
* [Advanced Charging Controller (ACC)](https://github.com) installed and initialized

## Installation
1. Download `install.sh` (or clone this repo).
2. Open a root terminal (Termux / ADB shell) and run:
   ```sh
   su
   sh install.sh
   ```

## Usage
Once installed, use the `acccal` command anywhere in a root shell:

| Command | Description |
| :--- | :--- |
| `acccal status` | View active status, `loopCmd` hook state, and cycle counts |
| `acccal cycle <N>` | Calibrate every *N* battery cycles (e.g., `acccal cycle 10`) |
| `acccal monthly <DD>` | Calibrate on/after day *DD* of each month (`01`–`28`) |
| `acccal now` | Force a one-time 100% calibration immediately |
| `acccal on` / `off` | Enable or pause auto-calibration |
| `acccal log [clear]` | View or clear the calibration history log |
| `acccal delete` | Remove the ACC hook and delete all `acccal` files |
