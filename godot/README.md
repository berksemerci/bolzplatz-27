# Bolzplatz 27 — Godot project

This folder holds the new game. It is a [Godot 4](https://godotengine.org/)
project written from scratch for Bolzplatz 27; it contains no code and no data
from the 2006 game.

> **Status:** a first playable prototype. One five-a-side match on a fenced
> pitch, against the computer or with two players on one machine. The match
> has a look and a sound of its own, made entirely in code, and menus around
> it.

## Running it

You need **Godot 4.8** (the standard build, not the .NET one).

- In the editor: import `godot/project.godot`, then press F5.
- From a terminal, in the repository root:

  ```
  godot --path godot
  ```

The game opens in its main menu. Arguments after `--` change that:

| Argument | Effect |
|---|---|
| `--match` | Skip the menu: straight into a match against the computer |
| `--demo` | Skip the menu: straight into a match with no human player, the computer plays both teams |
| `--seed=N` | Start the match from random seed `N` |
| `--cup` | With `--match` or `--demo`: the match may not end level, extra time and penalties follow |
| `--half=N` | With `--match` or `--demo`: a half lasts `N` seconds instead of 150 |
| `--time=T` | With `--match` or `--demo`: the time of day, `day` (the default), `evening`, or `night` under floodlights |

## Controls

The game starts with these:

| | Player 1 | Player 2 | Gamepad |
|---|---|---|---|
| Move | W A S D | Arrow keys | Left stick or D-pad |
| Pass | J | Number pad 1 | A |
| Shoot, slide tackle | K | Number pad 2 | B or X |
| Sprint | L or Shift | Number pad 3 | RB or RT |
| Switch player | Space | Number pad 0 | LB or Y |

- Hold pass or shoot longer for more power; the kick happens on release.
- A pass goes to the team-mate in the direction you hold. Without a direction
  it goes to a team-mate nearby.
- Without the ball, the pass button switches to the player nearest to the ball
  and the shoot button is a slide tackle in the direction you run.
- At a penalty, hold a direction to pick that corner and hold the button for
  power. No direction shoots down the middle.
- F2 lets a second player join or leave (blue team), R starts a new match,
  F1 shows or hides the list of controls. The list shows the keys and buttons
  of the people who play as they are bound at that moment.

Keys are bound by their position on the keyboard, so other layouts work the
same way; the game names a key by what is printed on it on your keyboard.

**Gamepads.** The first gamepad that is plugged in belongs to player 1, the
second to player 2, the third and fourth to players 3 and 4, who have no keys
(a match is played by one or two people so far). Players 1 and 2 can use
their keys and their gamepad side by side. Gamepads can be plugged in and
pulled out while the game runs: a gamepad that comes back goes to the player
who had it. The table names the buttons as a gamepad in the Xbox style does.
The game uses the names of the gamepad it finds (Cross and Circle, or the
letters where a Nintendo gamepad has them), and where it cannot tell, it
names a button by where it is: bottom button, right shoulder.

**Changing them.** None of this is fixed. For each of the four players the
game knows which of the two sets of keys and which gamepad he has, what
every action is bound to, and how far a stick has to be pushed before it
counts; it also knows whether gamepads may rumble. A key can only be used
once on the keyboard and a button once per player: one that is taken is
refused, or the two actions swap. F1, F2, R and Escape, and Start on a
gamepad, are kept for the game itself.

All of it is saved in `controls.json` in the game's user data and read when
the game starts. If the file is missing, damaged or from another version of
the game, the controls above apply.

A gamepad rumbles briefly at a goal, at a foul, and when the player you
control is brought down.

There is no screen to change the controls on yet; the game already keeps,
saves and reads everything described here.

## What is in the prototype

- Ball physics of its own: gravity, air drag, spin and curve, bouncing,
  sliding and rolling on grass, goal frame, nets and fence.
- Players with limited acceleration and turning, sprint and stamina.
- Dribbling by touches: the ball is free between two touches and can be lost.
- Passes that are weighted for the distance, shots with an error that grows
  with power, with the shooter's speed and with an opponent close by.
- Challenges for the ball that work best from the front, and slide tackles
  that reach further but leave the player on the ground. A ball at an
  opponent's feet has to be won before it can be played.
- Fouls, judged by a referee with a character of his own, the advantage rule,
  yellow and red cards, free kicks with a wall, and penalties.
- Goalkeepers who position themselves, catch, parry, dive and distribute.
- Kick-off, goals, kick-ins, corners, goal kicks, two halves.
- Sound made in code: the ball, the players, the referee's whistle, the
  people around the cage and the town behind it.
- For a match that somebody has to win: extra time of two short halves, and
  if that is level too, a penalty shoot-out. Five penalties each, taken in
  turn at the same goal by the outfield players from the best shot down and
  then the goalkeeper, until one team cannot be caught; after five each, the
  first pair of which only one goes in decides it.
- A team AI for both teams and for the team-mates of a human player. It
  keeps the ball and passes it, shoots when a corner of the goal is open,
  and defends with one player on the ball and a second one between ball and
  goal.

- A look of its own: figures that run, kick, slide, dive, fall and cheer, a
  cage with turf, goals and a chain-link fence, a neighbourhood around it,
  and three times of day. See [How it looks](#how-it-looks).

Not in yet: headers, handball, a referee you can see on the pitch,
substitutions, music, and screens for a season or a career. There is no
offside, as in the original.

## Balance

Attack and defence are tuned on matches the computer plays against itself.
Over sixty matches of two halves of two and a half minutes each, a match
has on average:

| | Per match |
|---|---|
| Goals | 3.1 |
| Shots | 21, of which 14 % are goals |
| Passes | 189, of which 88 % arrive |
| Time a team keeps the ball | 4.2 seconds at a time |
| Fouls | 4.5 |
| Yellow cards | 1.2 |

Three out of four penalties are scored (74 % of 300).

`tools/balance_report.gd` plays such matches and prints these figures and
more:

```
godot --headless --path . --script res://tools/balance_report.gd -- 24
```

The arguments are the number of matches, the seconds per half and the number
of penalties to try; all three can be left out.

Neither end of the pitch is the better one to play towards. Whatever is left
to chance on the pitch is rolled the way a team plays, so a match with the
teams at the other ends is the same match turned by half a circle.
`tests/test_symmetry.gd` plays both and compares them tick by tick.

These figures describe the computer against itself. How hard it is to play
against has not been tuned yet.

## Fouls and cards

The slide tackle is the only way to commit a foul.

- A slide that reaches the ball first is fair, even if the opponent then
  stumbles over it. A slide that reaches the man first, or goes through him
  from behind, brings him down and is a possible foul.
- Whether it is given depends on the referee. He has three values: how much
  he sees (`competence`), how quickly he shows a card (`strictness`) and
  whether he leans towards a team (`bias`). An average referee misses about
  one foul in six.
- If the fouled player had already played the ball and his team still has it,
  the referee plays **advantage**. If the other team wins the ball within two
  seconds, he gives the free kick after all.
- Cards are shown when play next stops. A tackle from behind is usually a
  yellow card; one from the side, or a late one after the ball has gone,
  sometimes is; late and from behind can be a red card at once. A second
  yellow card is a red one.
- A player who is sent off watches from behind the fence, and his team plays
  on with one player less. A team cannot lose more than two players; after
  that a red card becomes a last warning.
- A foul gives a **free kick** where it happened, with the opponents four
  metres away; close to goal two of them form a wall. A foul in the
  offender's own penalty area gives a **penalty** from six metres. The
  goalkeeper cannot react to a penalty in time: he picks a side as it is
  struck.

## Sound

There are no sound files in the project. Every sound is computed when the game
starts, from sine waves, noise, envelopes and simple filters, into 16-bit
samples; nothing was recorded and nothing comes from elsewhere.
`audio/sound_bank.gd` holds one recipe per sound, with a comment above each
that says how it is put together. Building all of them takes about a fifth of
a second, and they come out the same on every run.

- **Ball:** three kicks from a pass to a shot, chosen by how fast the ball
  leaves the foot; a bounce on the turf; the ring of post and crossbar; the
  rattle of the fence; the net; the goalkeeper's gloves catching and parrying.
- **Players:** a challenge for the ball, the scrape of a slide tackle, a
  player going down.
- **Referee:** a pea whistle. One short blast for a foul, for a ball that is
  out and before a kick-off, a free kick or a penalty; a long one for a goal
  and for a penalty given; two for half-time and three for full time.
- **Surroundings:** traffic far away and wind, each a loop without a seam,
  and birds now and then. The few dozen people around the cage murmur,
  louder as the ball comes near a goal; they cheer a goal, go "ooh" at a near
  miss or a great save, and applaud.
- **Interface:** move, confirm and back, for the menus to come.

`match/match_audio.gd` plays them during a match, from the events of the
simulation and from what the ball does. Ball and players are heard where they
are on the pitch; the whistle, the crowd and the surroundings are not placed
anywhere. Loudness and pitch follow what happened, such as the speed of the
ball, and vary a little from one time to the next.

The audio buses are Master, which has a limiter, and below it Effects, Crowd,
Ambience, Interface and Music, which is empty so far.
`audio/audio_settings.gd` sets the volume of a bus from 0 to 1 and mutes it.

To listen to the sounds one by one, write them out as `.wav` files:

```
godot --headless --path . --script res://tools/export_sounds.gd -- <folder>
```

The folder is created if it is not there; a path that is not absolute counts
from this folder. The tool also prints the length and the level of each sound.

So far the sounds have been tuned by measuring them (length, level, where
their energy lies) and not by ear.

## Teams

The game comes with sixteen teams from the same invented town, from the
Harbour Herons down to the Underpass Echoes. The teams, their colours and
their players are made up for this game; none stands for a real club or a
real person. Each has a squad of eight: five who play and three on the bench.
A player has a position and seven ratings from 0 to 1 (pace, acceleration,
control, passing, shooting, stamina and, for goalkeepers, handling), and the
match is played with the ratings of the five who start.

A team is a small JSON file. Teams that people make themselves are kept in
the `teams` folder of the game's user data and are found when the game
starts; one that has the id of a team of the game takes its place.

If two teams wear shirts that look alike, the away team changes into its
second kit, and each goalkeeper gets a shirt nobody else on the pitch wears.

## Competitions

`competition/` holds leagues, cups and a season made of both. They are plain
classes that keep the fixtures and the results; there is no screen for them
yet.

- **League.** Any even number of teams from four up. Everybody plays
  everybody twice, once at home and once away; the fixtures are made with
  the circle method, and nobody is at home or away three times in a row. A
  win is three points, a draw one. The table is ordered by points, then by
  goal difference, then by goals scored, then by the matches between the
  teams that are still level, and at last by name.
- **Cup.** A knockout for 4, 8 or 16 teams with one match per tie. The whole
  tree is drawn at random before the first round. A tie cannot end level:
  on the pitch it goes to extra time and then to penalties, and a quick
  result that is level goes straight to a shoot-out of five penalties each
  and then one each until one team is ahead.
- **Season.** The sixteen teams play in two divisions of eight, the better
  half in the first. Each division is a league of fourteen rounds, and the
  four rounds of the Town Cup, in which all sixteen play, lie between them.
  At the end the last two of the first division change places with the
  first two of the second, and the next season starts with a history of the
  ones before: champions, cup winners and where your own team finished.

One team of a season can be your own. Its matches are played on the pitch;
all other matches of a matchday get a quick result. A league, a cup and a
season can be written to JSON and read again at any point, also in the
middle of a matchday. They name teams by their id, and a team that has been
deleted in the meantime is replaced by a stand-in, so that the season can be
played to its end.

### Quick results

A match of two halves of two and a half minutes takes the simulation several
seconds, too long for the seven other matches of a matchday. `QuickMatch`
makes a result from the ratings of the two teams instead, drawn so that it
looks like one the simulation would have given them:

- Each team gets fifteen chances, each a goal with the same probability. On
  average a team scores `1.37 * exp(2.44 * lead - lead * lead)` goals, where
  `lead` is its rating minus the rating of its opponent.
- Every goal has a minute and a scorer from the five who play: nearly
  always a forward, and of two forwards the better shot a little more often.
- Shots, passes, fouls, cards and the share of the ball are drawn around what
  the simulation gives two teams that far apart.
- Being at home helps as little as it does in the simulation: not at all.
- In a shoot-out every penalty is scored three times out of four, as a
  penalty is in a match.

The constants were fitted to 2100 real matches the computer played against
itself: 300 for each of seven gaps in rating, between the teams of the game
and, for the two widest gaps, copies of them with all ratings moved apart.
The table has what the simulation gave, with the stronger team first, and
what `QuickMatch` makes of the same pairs. "Spread" is the standard deviation
of the goal difference.

| Gap in rating | | Goals | Won | Drawn | Lost | Spread |
|---|---|---|---|---|---|---|
| 0.00 | real | 1.37 : 1.39 | 38 % | 24 % | 38 % | 1.70 |
| | quick | 1.39 : 1.35 | 37 % | 27 % | 36 % | 1.57 |
| 0.05 | real | 1.55 : 1.22 | 45 % | 25 % | 30 % | 1.52 |
| | quick | 1.56 : 1.21 | 46 % | 25 % | 29 % | 1.58 |
| 0.10 | real | 1.73 : 1.06 | 52 % | 28 % | 20 % | 1.60 |
| | quick | 1.70 : 1.07 | 53 % | 24 % | 23 % | 1.57 |
| 0.15 | real | 1.97 : 0.91 | 63 % | 25 % | 13 % | 1.58 |
| | quick | 1.93 : 0.93 | 62 % | 22 % | 17 % | 1.59 |
| 0.20 | real | 2.07 : 0.87 | 66 % | 19 % | 15 % | 1.64 |
| | quick | 2.14 : 0.82 | 69 % | 19 % | 12 % | 1.62 |
| 0.30 | real | 2.49 : 0.62 | 79 % | 14 % | 7 % | 1.73 |
| | quick | 2.61 : 0.61 | 82 % | 12 % | 6 % | 1.65 |
| 0.40 | real | 3.18 : 0.41 | 91 % | 8 % | 1 % | 1.70 |
| | quick | 3.09 : 0.44 | 90 % | 7 % | 2 % | 1.70 |

The teams of the game are rated from 0.52 to 0.73: in the first season two
teams of one division are at most 0.11 apart, the best and the worst of the
cup 0.22. The mean of 300 matches is only known to within about 0.2 goals,
and a share of them to within about 6 points. The quick results differ from
the real ones by at most 0.12 goals and 4 points in any row. A hundred more
matches per gap, played after the constants were fitted, are matched as
well as a hundred matches can tell: to within 0.23 goals and 6 points.

`tools/quick_match_report.gd` plays such matches and prints this table and
more: shots, passes, fouls, cards, who scores and when. It takes about an
hour:

```
godot --headless --path . --script res://tools/quick_match_report.gd -- 300
```

What the quick results leave out: they only know one figure of a team, its
rating, and not whether its strength lies in goal or up front. And they are
fitted to halves of two and a half minutes and to the computer playing both
teams at its normal level; a match of another length or against a person
will not have the same number of goals.
## Interface

Around the match there is a main menu, a screen to set up a quick match (the
two teams, who plays, how good the computer is, how long a half lasts and
whether somebody has to win), a pause menu in the match (Escape, or Start on
a gamepad), the result with its figures, the settings, and the credits with
the licences. Every screen can be used with the keyboard alone, with a
gamepad alone or with the mouse.

The screens are built in code and live in `ui/`. They all look the way
`ui/ui_theme.gd` says: it holds the few colours of the game by name and
builds the theme (buttons, labels, panels, sliders, tabs and so on) from
them. The `UiHost` singleton lays that theme over the engine's own at the
start, so a control made anywhere in the game has it without asking. The
font is the one built into the engine. The logo and the icon are SVG files in
`art/`.

To add an entry to the main menu, add one line to `entries` in
`ui/main_menu.gd`: the text of the button and either the path of the scene
it leads to or a method to call.

```gdscript
var entries: Array[Array] = [
	["Quick match", Ui.QUICK_MATCH],
	["Season", "res://ui/season.tscn"],
	...
```

A new screen extends `UiScreen`, which gives it the background, the heading,
the row of buttons at the bottom, the way back with Escape or B, and the
focus. `Ui.go(scene)` changes to another screen and `Ui.play_match(setup)`
starts a match and comes back with its result.

The settings are kept in `settings.cfg` in the game's user data by
`Ui.settings` (`ui/game_settings.gd`). Whoever needs a new setting declares
it there, and `SettingsScreen.set_tab("Sound", fill)` fills a tab of the
settings screen with lines for it. The "Sound" tab holds a volume for
everything and one for each kind of sound.

The interface asks for its sounds by name: `Ui.play(&"move")` is called
wherever one belongs, and `ui/ui_host.gd` plays the sound of the bank that
goes with it.

## Layout

| Path | Contents |
|---|---|
| `sim/` | The match simulation: ball, pitch, players, rules, referee, team AI. Plain classes without nodes |
| `audio/` | The sounds, each made in code, and the volume of the audio buses |
| `data/` | Teams, players, what is decided before a match and what is left of it afterwards |
| `game/` | What outlives a scene: the teams and the match to play next |
| `competition/` | Leagues, cups, a season of both, and quick results for matches nobody plays |
| `ui/` | The interface around the match: theme, menus, quick match, pause, result, settings, credits |
| `art/` | The logo and the icon, as SVG |
| `match/` | The match scene: drawing, camera, heads-up display, reading the controls |
| `match/shaders/` | Shaders for the turf, wire, ground, scenery and soft shadows |
| `input/` | The controls: devices, keys and buttons of each player, their defaults, and saving them |
| `tests/` | Headless tests and their runner |
| `tools/` | Scripts for development, such as the balance report |

## How it is built

- **Simulation and display are separate.** Everything under `sim/` is plain
  `RefCounted` code that knows nothing about nodes, rendering or input
  devices. The scene under `match/` reads its state and draws it.
- **Fixed steps.** The simulation advances 60 times per second, whatever the
  frame rate. The display interpolates between two steps.
- **Reproducible.** A match takes a seed and uses only its own random number
  generator. The same seed and the same commands give the same match, which
  the tests rely on and which replays and network play will need.
- **Units and axes.** Metres, seconds, kilograms. `x` runs along the pitch
  (goal lines at ±20), `z` across it (touchlines at ±10), `y` is up.
- **No art files.** Meshes, textures and shaders are made in code; see the
  next section.

## How it looks

The look is low-poly and plain: flat colours, few textures, soft light.
Nothing is loaded from a file. `MeshBuilder` puts coloured shapes together
into one mesh, and the views use it for everything they draw.

- **Figures** (`player_mesh.gd`, `player_view.gd`). Each player is one mesh
  on a skeleton of thirteen bones. Shirt, shorts, socks, skin, hair, boots
  and the number on the back are vertex colours. There are no animation
  clips: every frame the view works out a pose from what the player in the
  simulation is doing. Legs are placed by where the feet have to be, so a
  foot on the ground stays where it is while the body moves over it, and
  steps get longer and quicker with speed. Kicks, throws and celebrations
  are started by events of the match; slides, dives and falls follow the
  timers of the simulation.
- **Pitch and cage** (`pitch_view.gd`). The turf is one plane; its stripes,
  wear and lines are drawn by a shader from the dimensions in `Pitch`, so
  lines stay sharp at any distance. Goals and fence are built from the same
  dimensions as their colliders. Nets and chain-link are flat panels with a
  grid drawn by a shader. The fence on the camera's side is cut down to its
  kerb.
- **Neighbourhood** (`stadium_view.gd`). Paving, lawns, trees, benches, a
  kiosk, street lamps, parked cars and blocks of flats, merged into five
  meshes. Nothing tall stands between the camera and the pitch.
- **Light** (`match_lighting.gd`). One sun, or at night the floodlights, is
  the only light that casts shadows. Ball and players also have a soft spot
  on the ground under them, which shows how high the ball is.
- **Camera** (`camera_rig.gd`). From the side, as on television. It follows
  the ball with a delay, looks a little ahead of it, and draws back when the
  ball is fast or high.

A frame of the match takes about 60 draw calls and 100 000 triangles.

## Tests

From this folder:

```
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```

The first command is only needed once after cloning, or after adding a class.
The runner exits with code 1 if a test fails. To run a part of the tests, add
a filter: `-- ball` runs only the test files whose name contains "ball".

Each file `tests/test_*.gd` extends `TestCase`; every method that starts with
`test_` is one test.

GitHub runs the same commands for every pull request and every push to
`master`, and then starts the game for ten seconds without a window. See
[`.github/workflows/tests.yml`](../.github/workflows/tests.yml).

## Licence

The code is licensed under the GNU General Public License, version 2 or (at
your option) any later version — see [LICENSE](../LICENSE). Every source file
states this in its first line.

Everything else that was made for the game is licensed under CC BY-SA 4.0 —
see [LICENSE-ASSETS.md](../LICENSE-ASSETS.md). Folders of assets list their
files in a `README.md`.

`tests/test_licences.gd` checks both, and that no fonts, archives, built
libraries or add-ons have found their way into the project.
