# Twelve cards for a very small screen

Animated cards for the [Tidbyt](https://tidbyt.com), a wooden box with 64 × 32 lights on the front. They also work on a display that runs [Tronbyt](https://tronbyt.com). Each one plays for 9.4 seconds.

**[See all twelve moving](https://tiny-screen-card.github.io/tidbyt-cards/)**

| Card | What it shows | Where it comes from |
|---|---|---|
| `iss` | The next time you can see the Space Station, and its path | Celestrak orbit data |
| `spacex` | Countdown to the next SpaceX launch, then liftoff | Launch Library 2 |
| `quakes` | The latest earthquake within 500 km | US Geological Survey |
| `daylight` | Today's day length and how much you gained or lost | Calculated |
| `pi` | A wheel rolls out Pi, and today's date is found inside it | Calculated |
| `prime` | A new prime number goes on trial | Calculated |
| `binary` | Eight lamps count from 0 to 255 | Built in |
| `epoch` | Seconds since 1970, and the 2038 bug | Built in |
| `countries` | One country at a time: map, flag, name, capital | Built in |
| `crewtemp` | A tiny crew rebuilds the temperature | Open-Meteo |
| `irishword` | An Irish word quiz | Built in |
| `wilde` | An Oscar Wilde line a day | Built in |

None of the data sources needs a key.

## Try it without a Tidbyt

You need [Python](https://www.python.org/downloads/) 3.10 or newer. Download this project, open a terminal in its folder, then:

```
pip install -r requirements.txt
python run.py pi --preview
```

Open `preview/pi.webp` in a web browser to watch it.

## Put it on your display

1. Copy `settings.example.json` to `settings.json`.
2. In the Tidbyt phone app, open the display's settings and find **Get API key**. Paste the device ID and key into `settings.json`.
3. Leave `server` empty. Change the name, `lat`, `lon`, `altitude` (metres) and `timezone` to your own. For `scenery`, pick `mountains`, `desert` or `dublin`.
4. Run `python run.py pi`. The card joins the rotation. Add `--now` to see it straight away.

For more than one display, add another entry to the list. You can mix Tidbyt and Tronbyt.

### If you use Tronbyt

Follow the same steps, with these differences:

- Open the display's settings in your Tronbyt server and copy the **Device ID** and **Device API Key** from there.
- Set `server` to the address you use to open Tronbyt, such as `"http://192.168.1.20:8000"`.
- In Tronbyt, set the app cycle time to 10 seconds or more, so each card can finish.

To keep every card fresh, leave this running on a computer that stays on:

```
python run.py all --every 15
```

Keep `settings.json` to yourself. Anyone with the key can send pictures to your display.

## Install from inside Tronbyt (new)

The cards are being rewritten in Starlark, so Tronbyt can run them by itself with no Python. Four are ready: **Binary**, **Pi**, **Prime** and **Unix Clock**.

1. In your Tronbyt server, open **Settings** and find **Custom Apps Repository**.
2. Enter `https://github.com/tiny-screen-card/tidbyt-cards`.
3. Add any of the four to your display like any other app.

They pass Pixlet's checks but haven't been tried on a real Tronbyt display yet. Please [open an issue](https://github.com/tiny-screen-card/tidbyt-cards/issues) to say whether they work.

## Good to know

- The first `iss` run downloads a 17 MB file and takes longer.
- Temperatures are in °C and distances in km.
- Tidbyt's service refuses cards that are too big. 138 KB is safe.

## Thanks

The crew temperature idea comes from [SegmentCrew](https://github.com/pcupit/SegmentCrew) by Peter David Cupit. Flags are from [flagcdn.com](https://flagcdn.com), map shapes from [Natural Earth](https://www.naturalearthdata.com), and capital locations from [Wikidata](https://www.wikidata.org). Temperatures are from [Open-Meteo](https://open-meteo.com).

A hobby project, not connected with Tidbyt, Tronbyt, SpaceX or any of the data sources. Made with Claude Code.

## Licence

[MIT](LICENSE): use it, change it and share it, as long as you keep the licence note.
