# Oh No My Hair

A two-player, one-keyboard co-op puzzle platformer drawn in crayon.
Made for the World Cup of Game Development jam (theme **Better Together**).
Godot 4.7, GDScript, 1280x720.

Play in the browser: itch.io _(link added after upload)_.

## The story

Two best friends go to the barber for new haircuts, together. The barber pops out for a
minute and leaves his robot assistant in charge, but on the way out he spills super-grow
tonic all over it. Snip, snap, snip: the robot won't stop, the door clicks shut, and the
friends' hair turns into something new. His is as hard as a helmet. Hers spins round and
round and lifts her off the floor. Holding hands, they run for the back door.

That is how **Twin-Tails** and **Pompadour** got their names.

The game opens with a 10-page picture-book story (about a minute) and ends with a 7-page one
(35 seconds). Any key, click or pad button turns the page; Esc or Skip ends it.

## Controls

| | Move | Jump | Skill | Attack |
|---|---|---|---|---|
| **Twin-Tails** (pink, left hand) | A / D | W | **G**: hold to glide, grab your friend to carry them, pull levers | **F**: hair whip (stuns) |
| **Pompadour** (blue, right hand) | ← / → | ↑ | **K**: dash (smashes gel walls), launches a friend standing on your head | **L**: parry scissors |

Down drops through a thin shelf, or lets go while being carried.
**Esc** pauses (Resume / Restart / How to play / Map), **R** restarts the room, **F1** or **H** opens the help.
Pompadour gets one dash per jump in the air; landing gives it back.

### Doing it together

| Combo | Twin-Tails | Pompadour | What happens |
|---|---|---|---|
| Carry | hold G next to him, then glide | hangs on (can still parry) | fly over a pit together |
| Launch | stand on his head | K | she shoots up about 9 tiles |
| Sling Dash | carry him through the air | K while hanging | he is flung 7 tiles flat, through gel walls |
| Hair Catch | hold G: open pigtails catch a parried (blue) scissor; let go to toss it | L first | the scissor flies straight up and rings bells |
| Hair-copter | glide in a dryer's warm air | stand on her head | both rise fast (a carry rises too, at half speed) |

## The salon

- **Hair is your health.** Each friend has 3 hearts; every hit snips a puff off. Lose them all
  and it's a *Bad haircut!*: restart the room or go back to the map.
- **Hair dye** pools cost a heart and send that friend back to where they came into the room.
- **Hair gel** walls need a dash to smash, and some grow back.
- **Levers**, **bells** and **staff doors** open the way. Some levers only hold for a few seconds.
- **Showers** soak you all the way to the floor. Wet hair is heavy: Twin-Tails can't glide,
  Pompadour bounces off gel, and you both jump lower. Hair dries on its own in 7 seconds.
- **Hair dryers** lift a glider in their warm air and dry you if you stand at the nozzle.
  A pouring shower stops the warm air.
- **Water valves**: one dash and the showers piped to it stop for a few seconds
  (the drops by the wheel count down).
- **Rolling dryers**: one dash and the dryer rolls along the floor until a wall or a
  wooden wedge stops it. Its air rises to whatever is above it.
- **Hot flat irons** go cold → "!" → red-hot. Touching a hot one costs a heart.
- **Growth tonic** grows one heart of hair back.

## Four chapters, fifteen rooms

| Chapter | Rooms | What it's about |
|---|---|---|
| 1 Fresh Cut | Mirror, Mirror · The Washing Basin · The Gel Curtain · Split Ends | gliding, carrying, launching, smashing gel |
| 2 Return to Sender | Return to Sender · Scissor Corridor · Double Ding | parrying scissors, Hair Catch, ringing bells |
| 3 Wash & Blow-Dry | Blow-Dry Bar · Shampoo Station · Rinse & Repeat · Spin Cycle | showers, dryers, water valves, the rolling dryer |
| 4 The Assistant | Closing Time · The Chair · Rush Hour · The Runaway Assistant | everything at once |

**Rush Hour** (4-3) is three waves of robots dropping from the ceiling vents. Three boards are
nailed across the exit and one falls off with each wave cleared. A red "!" warns of every wave.
Robots that bump you stop to think for a moment instead of chasing you into the dye. A whipped,
dazed robot can be knocked flying into the dye.

**The Runaway Assistant** (4-4) is the final exam. The robot can only be hurt while it's dazed:
stomping its head takes 2, a dash takes 1, and a whip keeps it dazed a second longer.
Each phase adds a new way to daze it, one from each chapter: parry its scissors back, lure it
into a gel wall, open a valve so the shower shorts it out, and toss a scissor up to ring the bell.

Clearing a chapter plays a short scene with "Clear!" and your time. Clearing the last one
plays the ending.

## Menus

- **New Game / Continue / About** are drawn on the cover. There are three save slots;
  Continue shows each save's picture, place and time.
- A new save plays the opening story once, then opens the **map**. Click the friends' next stop to start.
- **Story** on the map replays the opening, and the ending once all four chapters are cleared.
- **Rooms** on the map (after all four chapters) lets you replay any single room. It never
  changes your chapter records.
- **About** has three pages: Controls, Combos and Credits.
- Menus work with the mouse, arrows / Tab and Enter. On the map, **1–4** picks a chapter and **P** plays it.
- The desktop build has a Quit button; the web build doesn't.

## Running it from source

1. Install **Godot 4.7.x standard** (not .NET).
2. Import `project.godot` in the Project Manager, or once from a terminal:
   `godot --headless --editor --import --path .`
3. F5 opens the title. To jump into one room:

```
godot --path . res://scenes/levels/level_06.tscn -- --room=3
```

`--room=N` counts from 1. Chapter 4 lives in `level_06.tscn` (its save ID is older than the
chapter order).

## Tests

Each test plays the game with simulated input and exits with 0 when it passes.
Headless (18):

```
godot --headless --fixed-fps 60 --audio-driver Dummy --path . --script res://tests/test_<name>.gd
```

`<name>` is one of: menu, navigation, opening, ending, postgame, levers, combos, level_01,
level_02, level_03, level_06, gates, checkpoints, boss_pairs, story_roster, clips,
boss_attacks, boss_encounter.

Three tests need a window (drop `--headless`): `test_ui_layout`, `test_map_selection`, `test_room_text`.

The level tests can also play like a clumsy human: set `SLOPPY=1` and `SEED=1` (2, 3…)
before running `test_level_01/02/03/06`.

CI (`.github/workflows/crayon-validation.yml`) runs most of them on Godot 4.8 for Linux.

## Web export

`export_presets.cfg` has one **Web** preset: single-threaded, no SharedArrayBuffer needed,
output `build/web/index.html`. `tests/`, `tools/`, `docs/`, `art_src/` and `archive/` are
left out of the export.

```
godot --headless --path . --export-release "Web" build/web/index.html
```

Zip the *contents* of `build/web/` so that `index.html` sits at the root of the ZIP.
On itch.io, choose the HTML project kind and mark the upload "This file will be played in the browser".
Notes from the earlier submission: [`docs/releases/2026-10-19.md`](docs/releases/2026-10-19.md).

## Repo layout

- `scenes/player/`: the shared Player and the two haircuts (`abilities/`)
- `scenes/props/`: levers, gel walls, doors, dye, hot irons, showers, dryers, water valves, rolling dryer, tonic
- `scenes/enemies/`: clipper bots, scissor launchers, scissors and the barber bot (the boss)
- `scenes/systems/`: `Level` and `Room` (rooms, respawn, camera), `WaveArena` (Rush Hour),
  `BossEncounter` (the finale), `Progress` (chapters, saves, records)
- `scenes/ui/`: cover, map, HUD, menus, help, story pages and clear scenes
- `scenes/levels/`: the four chapters
- `assets/`: all art, fonts and sound
- `tools/`: level builders and art/audio scripts. `build_level_01/02/03.gd` regenerate
  chapters 1–3. **Chapter 4 (`level_06.tscn`) is hand-tuned: don't run `build_level_06.gd`.**
- `tools/art/`: the crayon art scripts (`make_title.py`, `make_story.py`, `make_crayon_set.py`,
  `fit_friends.py` and more; Python 3 with numpy, scipy and Pillow). Several older scripts
  there would overwrite the current art: check `docs/art/` before running anything.
- `art_src/`: source drawings, ignored by Godot
- `docs/design/`: design notes, room by room in `compact_rooms_2026-12-17.md`
- `tests/`: the tests above
- `archive/`: retired prototypes, ignored by Godot
