# Race display (RadioMaster MT12 / EdgeTX)

A **full-screen Lua telemetry script** for the MT12’s **128×64 monochrome** display. It is laid out as a **GT3-style dashboard**: large steering and throttle bars, clear labels, and the telemetry and switch state you need **at a glance**—more readable than the stock EdgeTX main views on this radio.

## What you see

| Area | Content |
|------|--------|
| **Header** | Model name (up to 10 characters), **RSSI** (auto-detected from common sensor names), **TX battery voltage** (if `tx-voltage` is available) |
| **Steering (ST)** | Percentage, **full-width bar**, and **MAX** = current steering dual-rate limit as a **pair of vertical marks** on the bar (from **S2**) |
| **Throttle (TH)** | Percentage, **full-width bar**, and **MAX** = throttle limit cap (from **S1**); fill respects that cap |
| **Switches** | **SA** (3-position), **SB** and **SC** (2-position), shown as text |
| **Trims** | **TS / TT** (trims 1–2) and **T3 / T4** (trims 3–4) with values and bar indicators |
| **Footer** | **Lap/race timer** (starts/stops with **SF**) and **real-time clock** |

**Dual rate on steering and throttle:** the script assumes **channel 1 = steering** and **channel 2 = throttle**. **S2** sets the **steering endpoint / dual-rate amount** (shown as the inner “max” guides on the steer bar). **S1** sets the **throttle cap** (vertical marker on the throttle bar). Map pots and channels in your mixer so these match how you fly—then the bars always reflect your active limits.

## Preview

![Race display on MT12](screenshot/screenshot1.jpg)

## Requirements

- **EdgeTX** with Lua telemetry/scripts enabled  
- **RadioMaster MT12** (or another radio with a compatible 128×64 screen—layout is tuned for MT12)

## Installation

1. **Get the file onto the SD card** — either **connect the radio to the PC** with USB and open **SD storage** / mass-storage mode, **or** power off the radio and move the **microSD** with a card reader.
2. Copy **`race_display.lua`** into the **`SCRIPTS`** tree on the card. On EdgeTX this is normally the telemetry scripts folder: **`SCRIPTS/TELEMETRY/`**  
   Example path: `SCRIPTS/TELEMETRY/race_display.lua`
3. Eject safely (if using USB), put the card back if you removed it, and power on.
4. On the radio, open the **model** → **Display** (model display / screens setup for that model) and **assign** this script as the telemetry screen you want (pick **`race_display`** / `race_display.lua` from the list, depending on how your firmware labels it).
5. From the main radio UI, open **Telemetry** (the Telemetry entry in your menus). The dashboard is shown there after you assigned it in step 4.

If the script does not show up in the list, confirm the `.lua` file is really under **`SCRIPTS/TELEMETRY/`**, the name ends in **`.lua`**, and Lua is enabled in radio settings.

## Files

- **`race_display.lua`** — telemetry Lua script (`run` entry for EdgeTX).
