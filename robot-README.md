# Smart Robot Car GUI using MATLAB

A MATLAB graphical user interface (GUI) to control a smart robot car over
Bluetooth. The app connects to an **HC-05 Bluetooth module** and sends
single-character commands to the car for driving, speed, lights, horn,
indicators, and more.

![Smart Robot Car GUI preview](gui-preview.png)

![Platform](https://img.shields.io/badge/MATLAB-GUI-orange)
![Bluetooth](https://img.shields.io/badge/Bluetooth-HC--05-blue)

## Features

- **Bluetooth connection** to an HC-05 module (default name `HC-05`,
  channel `1`), with a traffic-light status indicator:
  red = disconnected, grey = connecting, green = connected.
  Click the indicator to connect/disconnect.
- **Drive controls** - big Forward, Reverse, Left and Right buttons, plus
  an 8-direction pad (including diagonals) with a centre Stop button.
  Releasing a button automatically sends Stop.
- **Speed slider** - drag to set speed from 0% to 100% in 10% steps.
- **Toggle tools** - front light, back light, left indicator, right
  indicator, and hazard lights.
- **Horn** - press and hold.
- **Keyboard driving** - enable with the TILT button, then drive with the
  arrow keys or W/A/S/D (diagonals work too, e.g. W+A = forward-left).
- **Voice button** - records 3 seconds of audio, then lets you type a
  command such as `forward`, `back`, `left`, `right`, `stop`, `horn`,
  or `lights`.
- **Settings dialog** - change the Bluetooth device name and channel
  without editing code.
- **Status display** - shows the current movement (FORWARD, LEFT, STOP...)
  and toast messages for every action.
- Automatic detection of a lost Bluetooth link.

## Requirements

- MATLAB with Bluetooth support (`bluetooth` function; legacy
  Instrument Control Toolbox style connections are also handled).
- A smart robot car fitted with an HC-05 Bluetooth module, paired with
  your computer.
- Icon images are included in the `ICONS/` folder
  (see [ICONS/README.md](ICONS/README.md)).

## How to run

1. Pair the HC-05 module with your computer over Bluetooth.
2. Keep `Robot.m` and the `ICONS/` folder together (the code also checks
   the same folder, `Icons/`, and `Button/`).
3. In MATLAB, open that folder and run:

   ```matlab
   Robot
   ```

4. Click the red status light (top-left) to connect. It turns green when
   connected.
5. Drive with the on-screen buttons, or press **TILT** to enable keyboard
   driving with arrow keys / W A S D.

If your module has a different name or channel, click **SETTINGS** in the
app and change them there.

## Bluetooth command protocol

The GUI sends single characters to the car. Your car firmware should
handle these commands:

### Movement

| Command | Action |
|---|---|
| `F` | Forward |
| `B` | Reverse |
| `L` | Left |
| `R` | Right |
| `G` | Forward-left |
| `I` | Forward-right |
| `H` | Reverse-left |
| `J` | Reverse-right |
| `S` | Stop |

### Speed

| Command | Speed |
|---|---|
| `0` - `9` | 0% - 90% (in 10% steps) |
| `q` | 100% |

### Lights, horn and indicators

| Command | Action |
|---|---|
| `W` / `w` | Front light on / off |
| `U` / `u` | Back light on / off |
| `V` / `v` | Horn on / off (hold to sound) |
| `Z` / `z` | Left indicator on / off |
| `Y` / `y` | Right indicator on / off |
| `X` / `x` | Hazard lights on / off |

## Project structure

```
smart-robot-car-gui-matlab/
├── Robot.m          Main GUI application (run this)
├── README.md        This file
└── ICONS/           Button and status-light icon images
```

## Notes

- The GUI window is fixed at 1280 x 600 pixels.
- On startup the app saves a screenshot of itself as `car.png` in the
  same folder.
- The voice button records audio and then asks you to type the command;
  it does not yet do automatic speech recognition.

## Author

Zainab Wasim

## License

MIT License - see [LICENSE](LICENSE).
