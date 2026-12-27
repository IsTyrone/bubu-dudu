<p align="center">
  <a href="https://istyrone.github.io/bubu-dudu/"><img src="icon.png" width="200" alt="Bubu and Dudu hugging"></a>
</p>

<h1 align="center">Bubu &amp; Dudu</h1>

<p align="center">
  A small, free fan game about a white panda and a brown bear.<br>
  <b><a href="https://istyrone.github.io/bubu-dudu/">▶ Play it in your browser</a></b>
</p>

<p align="center">
  <img src="assets/levels/1.png" width="24%" alt="Sunny Meadow">
  <img src="assets/levels/2.png" width="24%" alt="Sunset Hills">
  <img src="assets/levels/3.png" width="24%" alt="Starry Night">
  <img src="assets/levels/4.png" width="24%" alt="Snowy Peaks">
  <img src="assets/levels/5.png" width="24%" alt="Maple Woods">
  <img src="assets/levels/6.png" width="24%" alt="Cherry Blossoms">
  <img src="assets/levels/7.png" width="24%" alt="Sandy Desert">
  <img src="assets/levels/8.png" width="24%" alt="Northern Lights">
  <img src="assets/levels/9.png" width="24%" alt="Dudu Gotta Go!">
</p>

**Contents:** [Why I made this](#why-i-made-this) · [Features](#features) · [Controls](#controls) · [Phones and tablets](#phones-and-tablets) · [System requirements](#system-requirements) · [Tech stack](#tech-stack) · [How it works](#how-it-works) · [Project structure](#project-structure) · [Run it yourself](#run-it-yourself) · [Tests](#tests) · [Credits](#credits) · [License](#license)

## Why I made this

My girlfriend and I are big fans of Bubu and Dudu, and we wanted to play a game about them. There are only a few on the internet, and most are either paid or not as well developed, so I made one for us.

This project is only a showcase of my development and prompt engineering skills. It is free to play, and I am not making any money from it.

## Features

- **Two games in one**: the adventure below, and kart racing over the hills, bought with 150 coins from the adventure (your best scores stay). Race the computer, or each other with two players on one keyboard or tablet. Three roads: easy has hills and rocks, hard adds holes, ledges and high roads, and insane has wider holes and islands to hop across. A boost is ready when its bar is full
- **Nine levels**, each with its own look, from a sunny meadow to the northern lights, and a special one where Dudu has to reach the toilet in time, and Bubu throws him the paper
- **Three ways to play**, swapped at any time: Bubu is faster and jumps higher, Dudu is slower and easier to land, and together (Bubu riding on Dudu) they are in between
- **Four enemies** to jump on or punch: Kuku, Febri, birds that swoop down and dragons that breathe fire
- **Easy, hard and insane mode**: hard has faster enemies, more fire and no checkpoint, but twice the chance of a diamond. Insane has even faster enemies and fire, and only three lives: every hit or fall costs one, and without any left it is game over and back to the levels
- **Diamonds**, sometimes hidden in question blocks or dropped by a beaten bird, which buy six outfits each for Bubu and Dudu in the skin shop. They wear them on every move, and Dudu the bee sips his lemonade when he stands still
- **Promo codes** for free diamonds, typed in the skin shop. Each works a limited number of times in total, and once on each device
- **Updates by itself**: when a new version is out, the menu shows a progress bar and the game opens again, with everything saved
- **A kiss at the flag**: the other bear waits there, Bubu jumps into Dudu's arms, and they tumble into the grass
- Coins, question blocks, a progress bar, and a hug at the end of every level
- Your best coin score is saved for each level
- **A checkpoint** halfway through every level in easy mode, also marked on the progress bar
- Sound effects, made from scratch by `tools/make_sounds.py`, except for the cry
- A pause window, which also opens by itself when you switch to another app, and settings for volume, mute and music
- **Christmas decorations** from December 1 to January 6: Santa hats and capes, snow, blinking lights, a tree at every flag, a snowy main menu and a Christmas song
- **Plays without internet** after the first visit
- Plays in the browser on computers, tablets and phones, with touch buttons that size themselves to the screen

## Controls

| | Keyboard | Touch |
|---|---|---|
| Move | A / D or arrow keys | ‹ and › |
| Jump (hold to go higher) | Space | ↑ |
| Run | hold Shift | » (tap for on or off) |
| Punch (not when both are together) | F | glove |
| Swap: Bubu, Dudu, both together | E | ⇄ |
| Pause | P, or the button under the coins | two bars |
| Back to the levels | Esc | four squares |

Volume, mute and music are behind the gear on the main menu, and in the pause window.

In easy mode, each level has a small flag halfway. Once you touch it, falling brings you back there instead of to the start.

## Phones and tablets

The game fits every iPhone and iPad that can run iOS or iPadOS 16.4, from the iPhone 8 to the folding iPhone Duo and the 13-inch iPad Pro, and the Samsung Galaxy A56. Hold the device sideways.

- **iPad and iPhone:** open the link in Safari. For full screen, tap **Share → Add to Home Screen** and open the game from there. It needs iPadOS or iOS 16.4 or newer.
- **Android:** open the link in Chrome. The game asks for full screen when you press Play.

## System requirements

The game runs in the browser, so there is nothing to install. The first visit downloads about 34 MB.

**To play without internet,** open the game once while online and wait for the "Saved!" message. On an iPhone or iPad, add it to the Home Screen first and open it from there. A new version is downloaded while you play and starts the next time you open the game.

**Phones and tablets**

| | Minimum | Recommended |
|---|---|---|
| iPhone and iPad | iOS or iPadOS 16.4 (iPhone 8, iPad 5th generation or newer) | The latest iOS or iPadOS |
| Android | Android 7.0 with Chrome 95 | Android 9 or newer with the latest Chrome |
| Memory | 2 GB | 4 GB |
| Graphics | OpenGL ES 3.0 | OpenGL ES 3.2 |

**Windows PC and Mac**

| | Windows PC | Mac |
|---|---|---|
| System, minimum | Windows 10 | macOS 11 Big Sur |
| System, recommended | Windows 11 | macOS 14 Sonoma or newer |
| Processor | 64-bit Intel or AMD with SSE4.2, or ARM | Intel or Apple silicon |
| Memory | 4 GB, 8 GB recommended | 4 GB, 8 GB recommended |
| Graphics | Built-in graphics with WebGL 2 | Built-in graphics with WebGL 2 |
| Browser | Chrome or Edge 95, Firefox 100, or newer | Safari 16.4, Chrome or Edge 95, Firefox 100, or newer |

Memory, graphics and system versions follow [Godot's own requirements](https://docs.godotengine.org/en/latest/about/system_requirements.html). Browser versions are the oldest that support the WebAssembly features the game uses.

To open the project in the Godot editor, the same computers work, but an Apple silicon Mac needs macOS 13.

## Tech stack

| Part | Technology | What it does here |
|---|---|---|
| Game engine | [Godot 4.8](https://godotengine.org) | Scenes, 2D physics, animation, particles, sound and input |
| Game code | GDScript | All of the gameplay, menus and touch controls |
| Graphics | Godot's Compatibility renderer (OpenGL / WebGL 2) | Runs on phones and in every modern browser |
| Shader | Godot shading language | Plants and flags that sway in the wind |
| Web version | WebAssembly, HTML5 and JavaScript | Godot's single-threaded web export, so it needs no special server settings |
| World art | SVG written by GDScript | Skies, hills, tiles, plants and buttons are drawn by code and saved as PNG |
| Character art | Python 3 with Pillow, NumPy and SciPy | Cuts the characters and outfits out of GIFs, cleans up their lines and colors, and lines them up as sprite sheets |
| Local web server | Node.js | One small file for trying the web version, with no packages to install |
| Tests | GDScript, run by Godot without a window | Checks the rules and plays every level from start to finish |
| Hosting | GitHub Pages | Serves the `docs` folder |
| AI-assisted development | [Claude Code](https://claude.com/claude-code) | The game was built by describing, testing and refining it through prompts |

## How it works

- **Movement** is set in tiles and seconds, not in forces. Each bear has a small file with its jump height, time to the top of the jump and speeds, and gravity is worked out from those. Jumps are forgiving: you can press a moment late after leaving a ledge, or a moment early before landing.
- **Ground** picks its own edges. A level only stores "grass", "soil" or "block", and `ground.gd` chooses the matching picture when the level starts.
- **Updates**: the game compares its version with the published one when it opens. An old version gets a dark screen with a progress bar over the menu, downloads only the files that changed, and opens again. Without internet, or if the download fails, the old version can be played.
- **Promo codes** are counted online, so a limit holds for everybody together, even if many people redeem at the same moment. The counter saves the code, the time and a random number for the device, nothing about the player. Each internet connection gets 20 tries a minute, against guessing.
- **Songs** are played equally loud, using measurements made by `tools/song_loudness.py`. After adding a song, run it and put the number in `music.gd`.
- **Slow devices** get less snow, leaves and petals: `light_mode.gd` thins them out if the game stays below 40 pictures per second for a few seconds.
- **Levels** are listed in one place, `levels.gd`. The level pictures, the Next button and the saved scores all follow that list.
- **Level layouts** for 2 to 9 began as short plans in `make_levels.gd`, which built the scenes. They can be edited by hand afterwards, and the tool never overwrites a level that exists.
- **Any screen shape** is filled by showing more of the world instead of black bars: more sky on an iPad, more to the sides on a phone. Phones also get a closer view, and the smallest ones the closest.
- **Christmas** is added on top when a screen opens, by `christmas.gd`, if the date on the device is in season. The levels themselves are not changed, so the game goes back to normal by itself. The Santa hat follows the head using positions measured in every picture.
- **Outfits** are cut out of GIFs and fitted onto the bears' normal animations by `make_skins.py` and `dress_bears.py`, which also redraws every outline in one color and thickness. The shop shows the original pictures.
- **Touch buttons** are sized in inches rather than pixels, and stay clear of camera cut-outs. Touching the screen brings them up, and pressing a key puts them away.

## Project structure

```text
bubu-dudu/
├── assets/               Pictures, tiles and the interface theme
│   ├── characters/       Sprite sheets
│   ├── effects/          Particles: hearts, dust, snow, petals
│   ├── levels/           Pictures for the level screen
│   ├── sounds/           Sound effects
│   ├── tiles/            Ground tiles for each theme
│   ├── ui/               Buttons, icons and the theme
│   └── world/            Skies, hills, plants, coin and flag
├── characters/           Animations, and the speed and jump of each bear and of the two together
├── scenes/
│   ├── characters/       Player, Kuku (enemy), Febri, bird, dragon and fireball
│   ├── levels/           Levels 1 to 9
│   ├── objects/          Coin, checkpoint, flag and toilet
│   └── ui/               Menus, settings, skin shop, progress bar, pause and touch buttons
├── scripts/
│   ├── audio/            Music and sound settings
│   ├── characters/       Player, enemies and camera
│   ├── levels/           Level list, scores, skins and ground
│   ├── objects/          Coin, checkpoint, flag and toilet
│   └── ui/               Menus, skin shop, counters and touch controls
├── songs/                Your own music goes here (see its README)
├── tests/                Automatic checks
├── tools/                Scripts that make the art, levels and icons
├── docs/                 The finished web version, served by GitHub Pages
├── export_presets.cfg    Web export settings
└── project.godot         Open this in Godot
```

## Run it yourself

1. Install [Godot 4.8](https://godotengine.org/download).
2. Clone this repository:
   ```bash
   git clone https://github.com/IsTyrone/bubu-dudu.git
   ```
3. In Godot, choose **Import**, pick `project.godot`, and press **F5** to play.

**To build the web version,** install the export templates (**Editor → Manage Export Templates**), then run this from the project folder, where `godot` is your Godot program (or set `GODOT` to its path). It needs [Node.js](https://nodejs.org), and also writes the file that lets the game open without internet:

```bash
node tools/export.js
node tools/serve.js      # then open http://localhost:8060
```

**To see it on every iPhone and iPad,** open `http://localhost:8060/simulator.html` while that server runs. It copies the screen size, camera cut-out and touch of each device in `tools/devices.json`, but not Safari itself or the speed of a real device.

**To make promo codes,** you need a free [Cloudflare](https://dash.cloudflare.com/sign-up) account, where a small program (`tools/promo/worker.js`) counts how often each code was used. Set it up once, from `tools/promo`:

```bash
npm install
npx wrangler login
npx wrangler d1 create bubu-promo                              # put the id it shows in wrangler.jsonc
npx wrangler d1 execute bubu-promo --remote --file schema.sql
npx wrangler deploy                                            # put the address it shows in scripts/ui/promo.gd
```

After that, `node tools/promo/make_code.js` (or `Make promo code.cmd` on Windows) opens a small menu to make a code (its name, the diamonds and how many times it can be redeemed), to show the codes of a month, or to search for one. The first time it asks you to choose a password for that window. A new code works straight away, without a new version of the game. Without an address in `promo.gd`, the shop has no promo button.

**To add a level,** copy one of the scenes in `scenes/levels`, change it in the editor, and add a line to `scripts/levels/levels.gd`. Then run `tools/make_level_pictures.gd` to take its picture. The level screen has room for ten.

The music, the cry and the original GIFs are not included, so a fresh copy has no music and a simple beep for the cry, and the tools that cut out the characters need your own GIFs. The finished sprite sheets are included.

## Tests

Open the project in Godot once first, so it can prepare the pictures. Then, for example:

```bash
godot --headless --fixed-fps 60 --path . --script res://tests/test_levels.gd
```

| Test | What it checks |
|---|---|
| `test_player` | Walking, running, jumping, falling and swapping bears |
| `test_enemy` | Stomping, punching, getting hit, and enemies turning at ledges |
| `test_polish` | Coins, question blocks, particles and the camera |
| `test_levels` | A robot player finishes every level with each bear and with the two together, and from the checkpoint; reaching the blocks, scores and the end screen |
| `test_race` | The choice of games, unlocking, and the races against the computer and for two |
| `test_extras` | Diamonds, the skin shop, promo codes, birds, dragons, hard and insane mode, the kiss and the toilet level |
| `test_menu` | The main menu, by mouse and keyboard |
| `test_settings` | Volume, mute, songs, saved settings, the pause window, pausing by itself, the progress bar and the lighter mode |
| `test_christmas` | The Christmas dates, that the hat fits every picture of both bears, and that everything is normal again afterwards |
| `test_touch` | Touch buttons, and the fit on every device in `tools/devices.json` (run without `--headless`) |
| `tools/promo/test_worker.js` | The online counter for promo codes, including many people at once and guessing, and the list of codes by month (see the top of the file) |
| `tests/test_update.js` | The update screen, playing without internet and damaged downloads, in a real Chrome (see the top of the file) |
| `test_block_visible` | Blocks are drawn correctly after being hit (run without `--headless`) |

## Credits

Game design, development and prompt engineering by **[IsTyrone](https://github.com/IsTyrone)**, built with Claude Code.

This is an unofficial, non-commercial fan project. Bubu, Dudu and the other characters, and the music, belong to their respective owners, and this project is not connected to them.

If you own something used here and would like it credited differently or removed, please [open an issue](https://github.com/IsTyrone/bubu-dudu/issues).

## License

© 2026 IsTyrone. All rights reserved. You are welcome to play the game, read the code and run it privately to learn from it. Please do not re-upload it, sell it or present it as your own. The full terms, and what they do not cover, are in [LICENSE](LICENSE).
