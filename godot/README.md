# Bolzplatz 27 — Godot project

This folder holds the new game. It is a [Godot 4](https://godotengine.org/)
project written from scratch for Bolzplatz 27; it contains no code and no data
from the 2006 game.

> **Status:** a first playable prototype. One five-a-side match on a fenced
> pitch, against the computer or with two players on one machine. Figures,
> pitch and ball are placeholders drawn from primitive shapes. There is no
> sound and no menu yet.

## Running it

You need **Godot 4.8** (the standard build, not the .NET one).

- In the editor: import `godot/project.godot`, then press F5.
- From a terminal, in the repository root:

  ```
  godot --path godot
  ```

Arguments after `--` are read by the match:

| Argument | Effect |
|---|---|
| `--demo` | No human player: the computer plays both teams |
| `--seed=N` | Start the match from random seed `N` |

## Controls

| | Player 1 | Player 2 | Gamepad |
|---|---|---|---|
| Move | W A S D | Arrow keys | Left stick or D-pad |
| Pass | J | Number pad 1 | A |
| Shoot | K | Number pad 2 | B or X |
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
  F1 shows or hides the list of controls.

Player 1 uses the first gamepad, player 2 the second. Keys are bound by their
position on the keyboard, so other layouts work the same way.

## What is in the prototype

- Ball physics of its own: gravity, air drag, spin and curve, bouncing,
  sliding and rolling on grass, goal frame, nets and fence.
- Players with limited acceleration and turning, sprint and stamina.
- Dribbling by touches: the ball is free between two touches and can be lost.
- Passes that are weighted for the distance, shots with an error that grows
  with power and speed.
- Challenges for the ball that work best from the front, and slide tackles
  that reach further but leave the player on the ground.
- Fouls, judged by a referee with a character of his own, the advantage rule,
  yellow and red cards, free kicks with a wall, and penalties.
- Goalkeepers who position themselves, catch, parry, dive and distribute.
- Kick-off, goals, kick-ins, corners, goal kicks, two halves.
- A simple team AI for both teams and for the team-mates of a human player.

Not in yet: headers, handball, a referee you can see on the pitch,
substitutions, extra time and shoot-outs, sound, menus, career and
tournaments. There is no offside, as in the original.

The balance between attack and defence is a first pass and will change.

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

## Layout

| Path | Contents |
|---|---|
| `sim/` | The match simulation: ball, pitch, players, rules, referee, team AI. Plain classes without nodes |
| `match/` | The match scene: drawing, camera, heads-up display, reading the controls |
| `input/` | Default key and gamepad bindings, registered in code at start |
| `tests/` | Headless tests and their runner |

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
- **No art files.** Meshes and textures are made in code until the project
  has its own artwork.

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

GNU General Public License, version 2 or (at your option) any later version —
see [LICENSE](../LICENSE). Every source file states this in its first line.
