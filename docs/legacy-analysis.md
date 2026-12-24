# Legacy analysis: how Bolzplatz 2006 works

This document describes the original game as it is implemented in the Java
sources under `game/src`. It is the Phase 1 deliverable of Bolzplatz 27 and
the reference for rebuilding the game on Godot 4: what the original does,
with which numbers, where it is broken, and what follows for the new game.

## How to read this document

- **Sources.** The Java sources are in this repository. The game data (teams,
  stadiums, menus, configuration) is not part of it and was read from the
  [upstream repository](https://github.com/Xenoage/Bolzplatz2006) at commit
  `66f7043`. In a clone of upstream, for example:
  `git show 66f7043:game/data/config/player.xml`.
- **File references** are relative to `game/src/com/xenoage/bp2k6/` and look
  like `match/Match.java:641`. Paths starting with `data/` refer to the
  upstream data at `66f7043`. The Java sources were not edited in this fork,
  so line numbers match upstream.
- **Nothing was run.** The original cannot be built from this fork, so every
  statement comes from reading code and data. Statements marked *(inferred)*
  are conclusions drawn from the code rather than something the code says
  directly.
- **Verification.** More than sixty statements were re-checked against the
  source lines, among them the pitch dimensions, the clock, the goal test, the
  referee formulas, the physics integration, the AI constants, the result
  simulation and every entry in [Known defects](#11-known-defects). The
  remaining numbers come from a single reading and carry their file reference
  so that they can be checked.
- **Conventions.** Metres, seconds, metres per second. `x` runs along the
  pitch (goals at `x = ±20`), `z` across it (touchlines at `z = ±10`), `y` is
  up. `side` is −1 for the team defending the left goal and +1 for the right.
  Player attributes are integers from 0 to 10.

## 1. Summary

1. **It is five-a-side street football.** Pitch 40 × 20 m, one goalkeeper and
   four outfield players per team, no offside, no substitutions. The team
   size is hard-coded in more than a dozen places.
2. **Much of the game logic is separate from the engine.** 71 of 222 source
   files import Irrlicht. The physics step, the team AI, the referee, the
   action system and all game modes have no engine imports and can be read as
   a specification on their own. The central match classes mix rules with
   scene handling.
3. **The simulation is thin.** Only the ball is simulated. There is no rolling
   friction, drag or spin; the time step is the frame time, and ball behaviour
   depends on the frame rate. Players move at constant speed, turn instantly
   and never collide with each other.
4. **The AI is one state machine per team.** It runs five times per second,
   sends players to fixed slots, and has no difficulty setting. A human
   player's team-mates never go for the ball or tackle while defending.
5. **The referee is the most original system.** Each referee has competence,
   strictness and loyalty; he can miss fouls, disallow correct goals, and be
   bribed in career mode.
6. **Career mode is a league pyramid with a stadium builder.** Money buys
   stands, floodlights, attractions, lawn care and bribes. There are no
   transfers, wages or training, and players never improve.
7. **Several features are broken in this source revision**, including loading
   a career save game and the effect of career events on team strength.

The consequence for Bolzplatz 27: treat the original as a specification for
match flow, restarts, the referee model and the career structure, and design
ball physics, player movement, goalkeeping and AI anew.
[Section 12](#12-what-this-means-for-bolzplatz-27) gives the details.

## 2. Code base

222 Java files, about 52,000 lines, Java 5 style. Package root:
`com.xenoage.bp2k6`.

| Package | Files | Lines | Purpose |
|---|---:|---:|---|
| `match` | 98 | 24,786 | Match, teams, ball, physics, characters, AI, referee, stadium, crowd, weather, camera, commentator |
| `gui` | 37 | 10,071 | Screens, groups, controls, actions, bitmap fonts, menu-scene loader |
| `gamemodes` | 27 | 5,720 | Career, World Cup, leagues, tables, match days, career events, save games |
| `util` | 31 | 4,903 | Maths, collision, XML, configuration files, language packs, logging |
| `audio` | 18 | 3,101 | Sound engine abstraction with Java Sound, OpenAL and null back ends |
| `input` | 5 | 1,545 | Keyboard, mouse, joysticks, key assignment |
| root | 3 | 1,489 | `Main`, `GameEngine`, `Settings` |
| `tools` | 1 | 428 | Settings tool (Swing) |

Within `match`: `characters` 39 files (players, goalkeeper, actions,
animation), `stadium` 25, root 11, `referee` 8, `physics` 6, `camera` 4,
`teamai` 2, `weather` 2, `terrain` 1.

### External dependencies

| Library | Files importing it | Used for |
|---|---:|---|
| Irrlicht 1.2 through Jirr (`net.sf.jirr`) | 71 | Rendering, scene graph, window, timer, keyboard and mouse |
| `javax.vecmath` | 63 | `Vector3f` and friends, used throughout the game logic |
| `org.w3c.dom` (JAXP) | 57 | All XML reading and writing |
| `java.awt` / `javax.swing` | 21 / 5 | Colours, image recolouring, error dialog, settings tool |
| LWJGL (`org.lwjgl`) | 6 | OpenAL sound back end, display mode list |
| `javax.sound.sampled` | 5 | Java Sound back end (the one shipped as default) |
| SDLJava | 1 | Joysticks |
| dom4j, irrKlang | 0 | On the class path of the original, never imported |

Packages with **no** Irrlicht import: `audio/**`, `gamemodes/**`,
`match/characters/actions`, `match/characters/enums`, `match/physics`,
`match/referee/**`, `match/teamai`, `util/language`, `util/math`, and the
classes `match/PhysicsManager`, `match/Commentator` and `match/TeamInfo`.

The central match classes do import the engine: `Match`, `Team`, `Ball`,
`MatchManager`, and in `match/characters` the classes `Character`, `Player`,
`Goalkeeper`, `Referee` and the mesh classes. Rules and scene handling are
mixed there, so those files have to be read for their logic, not ported as
they are. The rest of the engine coupling is in `match/stadium` (scene
building) and `gui`.

## 3. Runtime architecture

### Start-up and main loop

`Main.main` sets up logging and the language pack, loads the native Irrlicht
wrapper and calls `GameEngine.init()` and `GameEngine.mainloop()`
(`Main.java:40-77`). `GameEngine.init` creates the Irrlicht device with
OpenGL, then input, the sound engine with ten sound tracks, the camera, the
match manager and the UI manager, and opens the screen `mainmenu`
(`GameEngine.java:145-312`).

One frame of the loop (`GameEngine.java:353-389`):

1. Read the Irrlicht timer and update the frame time.
2. Poll input.
3. `UIManager.runProgram()`. If the current screen's program is `match`, this
   runs `MatchManager.run()`: physics, match logic, camera, weather
   (`match/MatchManager.java:634-645`).
4. Render: scene, then the 2D interface, with screen fades around them.

Properties that matter for a port:

- **Variable time step.** There is no fixed step, no frame cap and no vsync.
  Time is the Irrlicht millisecond timer converted to `float` seconds
  (`GameEngine.java:358`).
- **No delta time is passed around.** Code reads the absolute frame time and
  subtracts its own stored timestamp (`GameEngine.java:444-450`).
- **Hitches are swallowed.** A frame longer than 0.5 s is added to a gap
  counter and does not advance game time (`GameEngine.java:362-368`).
- **Two clocks.** Match time excludes pauses, interface time does not.
- **Single thread**, apart from the audio back end's own playback threads.

### Global state

`GameEngine` is a static service locator: device, video driver, scene
manager, camera, `UIManager`, `MatchManager`, `Input`, sound engine, sound
tracks, screen size, current game mode (`FriendlyGame`, `Career`, `WorldCup`,
`Training`) and the current career or World Cup. `Settings` holds transient
menu state as static strings and is the single entry point for values written
by the interface (`Settings.java:70-304`). `Training` exists in the enum
only; there is no training mode.

Rendering scale: one game metre is 100 Irrlicht units
(`GameEngine.java:106`).

### Screens and interface

The interface is data-driven. Each screen is an XML file per language,
`data/gui/<lang>/<id>.xml`, containing a background, an optional 3D scene, a
fade, music, a follow-up screen and a list of **groups**
(`gui/loader/GUILoader.java:53-102`).

- A screen shows one group at a time. A group has fly-in and fly-out
  durations; its controls slide in from off-screen positions
  (`gui/Group.java:54-59`, `gui/Control.java:387-447`).
- Control types: `button`, `label`, `image`, `optionbutton`, `imageswitch`,
  `energybar`, `panel`, `keychangebutton` (`gui/loader/GUILoader.java:140-175`).
- Controls and groups carry **actions** triggered by `load`, `click`,
  `focus`, `switch`, `groupopen`, `grouptime` and `keypress`. There are 35
  action types, for example `ActivateGroup`, `OpenScreen`, `SaveSetting`,
  `StartMatchDay`, `EditStadium`, `CorruptReferee`, `SaveCareer`
  (`gui/Action.java:50-89`). Menu flow, purchases and match start are all
  written in these XML files.
- Text can contain variables such as `%career.*%`, `%worldcup.*%`,
  `%match.*%` and `%lang:key%`, resolved by `gui/Variables.java`.
- Focus moves along explicit links between controls; confirm is Space or
  Return, cancel is Escape (`gui/Control.java:327-351`).
- Layout is authored for 1024 × 768 and stretched independently in both axes
  (`gui/UIManager.java:84-85`).
- Fonts are bitmap fonts, one image and one glyph table per language
  (`gui/font/GameFont.java:81-110`).

Menus can show a 3D scene behind them, defined in `data/scenes/<id>.xml`: a
weather, a stadium, camera flights along splines and optionally one of five
hard-coded trophy celebrations (`gui/GUIScene.java:91-233`).

### Input

Keyboard and mouse arrive through Irrlicht, joysticks through SDL, for at
most two users (`input/Input.java`). The game knows seven virtual keys per
user: four directions and three buttons (`input/Input.java:44-52`). The
buttons are pass, shoot and sprint (`input/KeysAssignment.java:119-121`).
Input has a menu mode, which forwards events to the interface, and a game
mode, which keeps a bit mask and the press start time per key so that hold
duration can be read.

### Audio

`SoundEngine` creates buffered one-shot effects and streamed sound tracks
with a queue, fades and volume (`audio/SoundEngine.java:38-73`). Ten tracks
are allocated: 0 music, 1 commentary, 2–8 stadium ambience, 9 weather
(`GameEngine.java:85-96`). Effects are an enum of 29 sounds loaded from Ogg
Vorbis files, some with random numbered variants
(`audio/SoundEffectPool.java:36-72`). Jingles for goals, half-time and
results are picked at random from folders.

The commentator maps match events to sound files named
`<person><variant><event><nn>.ogg` per language. Each event has a priority
from 0 to 2, and a new line only interrupts a running one of lower priority
(`match/Commentator.java:41-94`, `:243-246`).

### Match camera

One implementation, `Camera1`. In open play it looks at the ball's ground
position from 6 m above and 8 m to the side, and follows at a constant
15 m/s (`match/camera/Camera1.java:58-65`). Goal kicks, corners, free kicks
and penalties use a view from behind the ball; goal celebrations move closer
and then track the scorer. Scripted flights use Catmull-Rom splines
(`util/math/HermiteSpline.java`).

### Settings and persistence

- Configuration files are looked up in a per-user directory first, then in
  the game directory, and saved to the per-user directory
  (`util/ConfigFile.java`, `util/IO.java:46-125`).
- Save games are XML: five slots for career, five for World Cup, written
  relative to the working directory (`gamemodes/SaveGames.java:47`).
- The hall of fame is not stored locally. A button opens a web page on the
  original developer's server with a checksum in the URL
  (`util/HallOfFame.java:65-81`).

## 4. Match rules and flow

### Pitch

| Item | Value | Source |
|---|---|---|
| Pitch | 40 × 20 m | `match/stadium/Field.java:126-127` |
| Penalty area | 7 m deep, 11.3 m wide | `Field.java:129-130` |
| Penalty spot | 5.2 m from the goal line | `Field.java:131` |
| Goal mouth for scoring | 4 m wide, 1.8 m high | `match/Match.java:641-642` |
| Outer limit | Invisible walls at `x = ±30`, `z = ±20`, 10 m high | `match/stadium/Stadium.java:461-501` |
| Players | 5 per team: goalkeeper, two defenders, two forwards | `match/Team.java:44`, `:166-181` |

The pitch lines are rule boundaries, not walls: a ball crossing them is out
of play. The invisible walls and any built advertising boards only stop the
ball further out.

### Phases, statuses and the clock

A match has a **phase** (`BeforeGame`, `FirstHalf`, `HalfTime`, `SecondHalf`,
`TimeUpRegularTime`, `TimeUpBeforeOvertime`, `OverTimeFirstHalf`,
`OverTimeHalfTime`, `OverTimeSecondHalf`, `TimeUpOverTime`,
`TimeUpBeforePenaltyShootout`, `PenaltyShootout`, `PenaltyShootoutFinished`)
and a **status** (`RUNNING`, `KICKOFF_TIME`, `KICKOFF_GOAL`, `HALFTIME`,
`FINALWHISTLE`, `THROWIN`, `CORNERKICK`, `GOALKICK`, `GOALEMOTIONS`,
`PENALTYKICK`, `FREEKICK`, `BEFOREPENALTYSHOOTOUT`,
`PENALTYKICK_PENALTYSHOOTOUT`) (`match/Match.java:97-122`).

- The clock shows a 90-minute match and only runs in status `RUNNING`:
  `gameTime += deltaTime * timeFactor` (`Match.java:487-492`). The menu
  offers real durations of one to five minutes, which are time factors 90,
  45, 30, 22.5 and 18.
- Stoppage time is drawn once when the referee is created:
  `(-0.5 + random(4)) * 60` seconds for the first half,
  `(-0.5 + random(6)) * 60` for the second, and smaller values for extra
  time (`match/referee/RefereeAI.java:86-89`).
- If a draw is not allowed, two extra-time halves take the clock to 105:00
  and 120:00, followed by a penalty shoot-out: five kicks each, then sudden
  death. A shoot-out kick has one second to cross the line
  (`Match.java:605-635`). Draws are disallowed only in the career's
  all-stars knock-out rounds and the World Cup knock-out rounds.

### Out of play and restarts

Checked every frame while `RUNNING` (`Match.java:641-767`):

| Condition | Result |
|---|---|
| Ball inside the goal mouth | Goal sequence (below) |
| `|z| > 10` | Throw-in for the team that did not touch the ball last, 0.1 m inside the line |
| `|x| > 20` outside the goal | Goal kick or corner, depending on who touched the ball last |

Restarts are scripted sequences of player actions
(`match/characters/actions/ActionSetFactory.java`). The taker walks to the
ball, waits, and then either the AI kicks or control is handed to the user;
the script ends with an action that returns the match to `RUNNING`.

| Restart | Taker | AI execution |
|---|---|---|
| Kick-off | A forward, with a second forward next to him | Automatic short pass, also for human teams |
| Goal kick | Goalkeeper | After 2 s, upfield with a small random angle, power `0.25 + 0.5·rand` |
| Corner | Forward on that side | After 1 s, into the area, power `0.15 + 0.5·rand` |
| Throw-in | Forward on that side | After 1 s, in a random infield direction, not aimed at a team-mate |
| Free kick | The right forward | Pass to a forward if further than 15 m from goal or with 30 % chance, otherwise a shot at a random point of the goal line |
| Penalty | Random forward | Quality depends on the taker's attack value |

Opponents must stay 5 m away from a free kick
(`RefereeAI.java:74`). No defensive wall is formed. An opponent who stays
inside that distance, or inside the penalty area at a goal kick, for more
than five seconds can be booked for delaying the game
(`RefereeAI.java:606-706`).

Ball speeds by kick type (`data/config/player.xml`):

| Kick | Horizontal m/s | Vertical m/s |
|---|---|---|
| Pass | 8–12 | 1–5 |
| Shot | 10–20, lifted shots × 0.4 | 5, lifted 6, plus 2 × power |
| Goal kick, corner | 8–10 | 3–12 |
| Throw-in | 4–6 | 1–7 |
| Penalty | 5–18 | 1–8 |
| Free kick | 10–20 | 2–8 |

### Goals

When the ball enters the goal mouth, the score is increased at once and the
referee is asked whether the goal counts (`Match.java:641-661`). The
celebration runs for five seconds. Only then, if the referee refused the
goal, the score is decreased again and play restarts with a goal kick
(`Match.java:793-808`). The player therefore learns about a disallowed goal
after celebrating it.

The only match statistic is the list of goals, and the scorer and minute are
never filled in (`Match.java:665-667`).

### Fouls, cards and the referee

Each referee has four values (`match/referee/RefereeInfo.java:49-52`):
`competence`, `strictness`, `loyality` (0–10, from his data file) and
`prejudice` (normally 0, set by bribery). Fifteen referees shipped with the
game.

**The only source of fouls is the slide tackle.** A tackling player who does
not reach the ball knocks down any opponent, or the referee, within 0.5 m,
and reports a possible foul (`match/characters/Player.java:226-253`). There
is no offside, handball, back-pass rule or advantage.

Is the foul given? (`RefereeAI.java:369-449`)

```
points = competence / 10 * 3            (0 to 3)
       + prejudice / 10 * 2 * sign      (-2 to 2, sign by committing team)
       + normalRandom * 6 - 3           (-3 to 3)
       + 0.5                            (added in version 1.1)

points > 2   foul: free kick, or penalty if inside the penalty area
points > 1   referee signals "play on"
otherwise    no reaction
```

`normalRandom` is a bell-shaped distribution over 0.0–1.0 in steps of 0.1,
read from an 82-entry table (`util/math/NormalDistribution.java`). A foul on
the referee himself gives a free kick to the other team only if the ball is
more than 5 m away.

Which card? (`RefereeAI.java:470-543`, `:741-756`)

```
points = 2 if the ball is more than 6 m from the victim, 1 if more than 3 m
       + 2 if tackled from behind (angle under 20°), 1 if from the side (under 80°)
       + strictness / 10 * 2 - 1        (-1 to 1)
       + prejudice term                 (see Known defects)
       + normalRandom * 3 - 1.5         (-1.5 to 1.5)

points < 1.5   no card
points < 2.5   yellow; a second yellow is yellow-red
otherwise      red
```

A team can lose at most two players; after that, further dismissals are
downgraded.

Is the goal given? (`RefereeAI.java:550-582`) An incompetent referee (a
normal-distributed roll from 0 to 10 is at least his competence) refuses
10 % of goals. A prejudiced referee refuses up to 50 % of the goals of the
team he is biased against.

Bribery exists only in career mode: three stages with league-dependent
prices set prejudice to 4, 7 or 10 in the user's favour, and success depends
on the referee's loyalty (`gamemodes/Career.java:1091-1119`).

### Human control

- A human controls one player at a time. Control switches automatically to
  whoever takes the ball. Without the ball, button 2 switches to the outfield
  player nearest to the ball.
- With the ball: button 1 passes, button 2 shoots. Hold time between 0.2 and
  0.8 s is the power (`match/characters/PlayerController.java:176-217`).
- Without the ball: button 1 is a slide tackle, button 3 sprints.
- Passes are aimed at the first team-mate within 30° of the chosen
  direction, and then power is replaced by `distance / 15` with lead on a
  moving target (`match/Team.java:411-431`, `Player.java:332-365`).
- Shot placement comes from the direction keys held at release: none for
  the centre, up or down for the corners, up or down together with forward
  for half-left and half-right, backwards for a lifted shot
  (`match/characters/enums/ShootDirection.java:46-78`).
- At restarts the user turns the aim with left and right and charges the
  kick with button 1.
- The goalkeeper is always computer-controlled.
- Team control is chosen by a string of the form
  `"<TeamAI class>#<AI|Player1|Player2>"`; the class is loaded by reflection
  (`Match.java:255-285`). Only `TeamAI5` exists.

## 5. Ball physics

Only the ball is a physical object. Characters are moved by their own code.

- **Integration** (`match/PhysicsManager.java:108-119`): semi-implicit Euler
  with the frame time as step, `vel += g·dt` and `pos += vel·dt`, with
  `g = (0, −9.81, 0)`. If the step is longer than about 0.1 s the ball is
  skipped for that frame.
- **Bounce** (`util/Collision.java:154-161`, `PhysicsManager.java:133-135`):
  the ball position is mirrored across the surface and the new velocity is
  the reflected direction with the old speed times the surface's bounce
  factor. The whole velocity is scaled, not only the component along the
  surface normal.
- **Bounce factors:** ground 0.7, advertising boards 0.5, goal posts 0.3
  (wooden 0.25), nets 0.1, outer walls 0.1.
- **Nothing else acts on the ball.** There is no rolling friction, air drag
  or spin, and no speed limit. The ball's rotation is visual only.
- **Rest rule** (`PhysicsManager.java:189-200`): a ball lower than 0.1 m
  above its resting height and slower than 0.1 m/s has its height pinned.

Consequences *(inferred)*:

- Because each ground contact removes 30 % of the whole velocity, a kick's
  range is fixed by its launch speeds: roughly
  `2·vh·vv / (g·(1 − 0.7²))`, about `0.4·vh·vv` metres. The weakest pass
  (8 and 1 m/s) travels a little over 3 m, the strongest (12 and 5) about
  24 m.
- A ball rolling on the ground is not rolling at all. Gravity pushes it into
  the ground every frame, so it "bounces" every one or two frames and loses
  30 % of its speed each time. A flat ball stops within about a metre, and
  how fast depends on the frame rate.
- The ball does not collide with players. It is either free, or attached to
  a player.

### Goals as objects

A goal is a set of flat rectangles in the goal-line plane: posts 0.1 m wide,
a bar at 1.9–2.0 m, side, top and back nets
(`match/stadium/goal/AluminumGoal.java:71-128`). The cheapest goal is two
rubbish bins used as posts, with no bar and no net
(`match/stadium/goal/GarbageCansGoal.java:72-88`).

## 6. Players

### Movement

- No acceleration: velocity is the heading times the current speed until the
  target is closer than 0.2 m (`match/characters/Character.java:403-428`).
- Turning is instant. The configured rotation speed of 720°/s is read from
  the settings file and never used.
- Speed: `4 × (0.80 + 0.04 × speed) × (0.6 + 0.4 × energy)`, so 3.2 to
  4.8 m/s at full energy; sprinting multiplies by 1.3
  (`match/characters/PlayerInfo.java:298-315`).
- Players do not collide with each other or with walls.

### Attributes

| Attribute | Effect | Source |
|---|---|---|
| `speed` | Running speed | `PlayerInfo.java:312-315` |
| `attack` | Shot accuracy: sideways error `±2 m × (1 − 0.1 × attack)`. Shot speed: `× (0.75 + 0.05 × attack)`. Penalty quality for the AI | `Player.java:386`, `:440-442` |
| `defense` | Tackle aim error `±2° × (10 − defense)`. Goalkeeper: fastest ball he can catch, `13 × (0.5 + 0.1 × defense)` m/s, and chance to tip high balls over | `Player.java:637-639`, `Goalkeeper.java:130-131` |
| `stamina` | Energy cost of sprinting, tackling and being knocked down | `PlayerInfo.java:250-267` |

Energy starts at 1 and only goes down. It scales speed, attack and defence
by `0.6 + 0.4 × energy`. A half-time recovery is defined and never applied.
Attributes never change between matches.

### Possession

Checked every frame for each player (`Player.java:164-279`):

- Reach is 0.3 m, or 0.6 m for a slow ball (under 2 m/s), and the ball must
  be lower than 1.5 m.
- A ball faster than 11 m/s cannot be controlled and rebounds with
  `−0.4 ×` its velocity plus a random `±3 m/s` per axis.
- A free ball in reach is taken. A ball held by another player can only be
  taken by a slide tackle, and never from a goalkeeper's hands.
- While held, the ball is placed 0.6 m in front of the player every frame
  and copies his velocity. There are no touches; the ball is glued to him.
- After losing the ball a player cannot take it again for 0.3 s.

### Slide tackle

The player turns towards the ball with his aim error, then slides at
`1.2 ×` his running speed, slowing down linearly, for about 0.75 s
*(duration inferred from the animation length)*. If he
reaches the ball (0.5 m) he takes it. If not, everyone within 0.5 m is
knocked down and a foul is reported.

### Action system

Every character executes an **action set**: an ordered list of actions with
a priority (`match/characters/actions/ActionSet.java:34-37`). A set with
higher priority replaces the running one as soon as the current action can
be interrupted; others are queued (`Character.java:506-565`). There are 17
action types, among them `RunToAction`, `PassAction`, `ShootAction`,
`KickAction`, `TackleAction`, `TumbleAction`, `DiveAction`, `WaitAction`,
`EmotionAction`, `CameraAction`, `WaitForRefereeReadyAction`,
`WaitForUserBallKickAction` and `MatchStatusActionReadyAction`. Restarts,
celebrations and the red-card walk-off are built from these.

### Animation and appearance

Two skeletal meshes, one for outfield players and the referee and one for
goalkeepers, with 22 animation stages mapped to key-frame ranges
(`match/characters/enums/AnimationStage.java:35-77`). Kits are produced by
recolouring a template texture by region: skin, shirt, second shirt colour,
shorts, shoes, with patterns plain, horizontal and vertical
(`match/PlayerColors.java`). Players can wear a cap, two hair styles, a
bobble hat and glasses.

## 7. Goalkeeper

The goalkeeper has no logic of his own. He is driven by the team AI, five
times per second, for human teams as well
(`match/teamai/TeamAI5.java:888-1054`). He only ever walks.

Positioning, first matching rule wins:

1. A slow free ball close to him and within 10 m of his goal line: go to it,
   and dive at it if an opponent touched it last.
2. Somebody has the ball: stand 1 m off the line, shifted sideways towards
   the ball by up to 3 m.
3. The ball is moving towards the goal: go to where it will cross.
4. Otherwise: return to his slot.

Dives: at the feet of an opponent dribbling within 2 m, or sideways when a
ball from an opponent will reach the goal in under 0.6 s. A dive starts at
no more than 4 m/s and slows down linearly, so it covers about 2 m at most
*(inferred)*.

Contact while diving (`match/characters/Goalkeeper.java:124-179`): a ball
within 0.5 m and below 1.8 m is caught, even off an attacker's foot, unless
it is faster than his catch limit or higher than 1.5 m, in which case it is
parried.

Distribution: after 1.5 s with the ball in his hands he passes to the first
team-mate who is standing still, upfield and unmarked; otherwise he punts
the ball upfield.

## 8. Team AI

### Structure

`TeamAI5` is the only implementation; versions 1 to 4 were never published.
Every team owns one, human teams too. `step()` runs when more than 0.2 s
have passed since the last call, so decisions are made five times per second
(`match/Team.java:207-225`).

It is a single state machine for the whole team with the operations `None`,
`KickOff`, `Defense`, `Attack`, one per restart type, and a few for
ceremonies (`TeamAI5.java:101-200`). Individual players have no decision
logic. The AI either sends a player to a point at walking or running speed,
or gives him an action set.

### What the AI knows

The positions of players and ball, who has the ball, the ball's position
0.2 s ahead, and a lane test: is any opposing outfield player within about
1 m of a straight line (`Match.java:1164-1179`)? It has no zones, no model
of opponents, no offside line, and does not know the score or the time.

### Decisions

- **Slots.** Each of the five roles has a fixed position per situation
  (kick-off, attack, defence, normal, penalty), with a random offset of up
  to 1 m chosen once per half (`TeamAI5.java:1112-1264`). Players walk to
  their slot. Each non-carrier follows a new order with probability 0.5 per
  tick, which stands in for reaction time (`TeamAI5.java:84`).
- **Shoot.** If the carrier is within 16 m of the goal and the lane to the
  goal centre is free, he shoots, with a random direction (centre 30 %, half
  left and half right 20 % each, corners 10 % each, lifted 10 % in total)
  and power `0.2 + rand/3` (`TeamAI5.java:92`, `:648-664`,
  `ShootDirection.java:114-133`). The goalkeeper's position is ignored.
- **Pass.** A standing carrier always tries, a moving one with probability
  0.2 per tick. The target is a random team-mate whose lane is free; it is
  not evaluated in any way (`TeamAI5.java:88`, `:666-712`).
- **Dribble.** None. The carrier walks to his own attack slot.
- **Win the ball.** One player, the nearest to the ball, runs at it. Within
  2 m of the carrier he slide-tackles with probability 0.2 per tick
  (`TeamAI5.java:775-797`).
- **Cover.** When the opponent has the ball within 15 m of the goal line,
  one defender goes to a point 2 m in front of the goal.
- There is no marking, no interception, no pressing by more than one player
  and no support runs.

### Difficulty

There is no difficulty setting anywhere in the code or the data. The AI
constants are private fields without setters, and the AI never reads team or
player ratings. All teams decide identically; only the players' attributes
make a strong team stronger. The AI gets no bonuses and does not rubber-band.

### A human's team-mates

They use the same AI with shooting, passing, chasing and tackling switched
off (`TeamAI5.java:648`, `:670`, `:778`). They still move to their slots and
one defender still covers the goal. In defence, nobody but the controlled
player goes for the ball.

## 9. Stadium, crowd and weather

### Stadium

A stadium is an XML description: terrain, lawn quality, goal type, stands,
advertising boards, scoreboard, floodlights, attractions and free objects
(`match/stadium/Stadium.java:132-352`). The career stadium is built on a grid
of eight sides (four edges and four corners) with one board block and three
stand tiers per side (`Stadium.java:90-103`). 67 stadium files shipped with
the game.

### Attendance

Attendance is a factor between 0 and 1 (`Match.java:330-361`). The base
value depends on the competition (league 3: 0.3–0.6, league 2: 0.5–0.8,
league 1: 0.7–1.0, all-stars and World Cup: 1). It is then multiplied by
factors for lawn type (0.4 to 1.0), goal type (0.4 bins, 0.7 wood, 1.0
aluminium), weather, lighting when the weather needs it, attractions (0.5
plus 0.1 each) and scoreboard (0.6 without, up to 1.0). Each stand shows
that share of its seats as billboard spectators, coloured after the home
kit; the fan block is fuller.

### Crowd mood

Events (`Goal`, `GoalNotGiven`, `YellowCard`, `RedCard`, `Penalty`,
`Boredom`, `Minute80`, `EndOfMatch`) move a mood value that selects one of
seven ambience loops, in versions for five crowd sizes
(`match/stadium/crowd/CrowdMood.java:35-160`). Large, happy crowds start a
Mexican wave; very excited ones light flares.

### Weather and lawn

Ten weather types: sunshine, sunset, fog, snow and rain by day; moonlight,
fog, snow, rain and thunderstorm by night. A random pick is sunshine 75 % of
the time (`match/MatchManager.java:398-404`). Weather changes the sky,
precipitation, fog, light, ambience sound, attendance (factor 0.4 to 1.0)
and whether floodlights are needed. **It has no effect on the ball or the
players** *(inferred from a usage search)*.

Lawn quality runs from mud to professional turf in four types and changes
the texture, attendance and the cost of lawn care. It has no effect on the
ball either.

## 10. Game modes

### Friendly match

Two teams, each controlled by the AI, player 1 or player 2; stadium,
weather, referee and match length are chosen in the menu.

### Career

- **Structure** (`gamemodes/Career.java:58-173`): three national leagues of
  ten teams and an all-stars league of sixteen (thirteen international teams
  and the top three of league 1). The user always starts in league 3,
  whichever team was picked.
- **Season** (`gamemodes/reports/Season.java:67-98`): a fixed calendar of 30
  slots: 18 league match days (home and away), 10 all-stars days, a winter
  break and the end of the season.
- **All-stars**: four groups of four, home and away, then quarter-finals,
  semi-finals, third place and final.
- **Tables**: 3/1/0 points; ties broken by goal difference, then goals
  scored, then in the user's favour, otherwise by coin flip
  (`gamemodes/reports/MatchDay.java:126-161`).
- **Promotion and relegation**: three up, three down between neighbouring
  leagues (`Season.java:188-248`).
- **There is no ending.** Winning the all-stars final pays a prize and shows
  a celebration; the next season follows.
- **Other results are simulated** (`gamemodes/reports/MatchInfo.java:128-148`):

  ```
  goals = floor(0.3 * (1.4 * ownAttack + 0.5 * ownSpeed
                       - oppDefense - 0.5 * oppStamina))    (team averages, at least 0)
  goals = max(0, goals + offset)    offset from a bell-shaped table, -6 to +6
  ```

  There is no home advantage.

### Economy

- Start: 2,000. The balance cannot go below zero.
- **Income**: a match bonus by league and result (league 3: 500 / 200 / 100
  for win / draw / loss, up to 1,500 / 700 / 400 in the all-stars league);
  at home, advertising income per board and one unit per spectator; season
  prizes for the top three (league 1: 8,000 / 4,000 / 2,400); event money
  (`Career.java:732-769`, `:975-1036`).
- **Spending**: stadium parts, lawn care, and referee bribes. Nothing else.

| Item | Price |
|---|---|
| Goals | wooden 1,000, aluminium 4,000 |
| Advertising boards, per side | 1,600 long side, 800 short side, 400 corner |
| Stand tier 1 / 2 / 3, long side | 2,000 / 4,000 / 8,000 |
| Floodlight mast, stage 1 / 2 / 3 | 500 / 1,500 / 4,000 |
| Scoreboard, stage 1 / 2 / 3 | 500 / 2,500 / 8,000 |
| Attractions | hot-dog stand 1,000, beer bar 2,000, betting office 3,000, high jump 5,000, running track 8,000 |
| Lawn care | 500 to 3,000 by current lawn type |
| Bribe, league 3 to all-stars | stage 1: 100–800, stage 2: 300–2,400, stage 3: 1,000–8,000 |

Only the two goal prices and the start money are in a data file
(`data/config/cost.xml`). All other prices are constants in Java classes.

### Progression

None for the players. The persistent state of a career is the league, the
money and the stadium. Version 1.1 gives the user's team +1 on all
attributes in league 2 and +2 in league 1 and all-stars
(`match/TeamInfo.java:190-207`).

### Career events

Before a match day there is a 20 % chance of a random event
(`gamemodes/events/CareerEventPool.java:92-107`). Events are XML with
conditions (money, league, last result, lawn quality) and actions (give or
take money; modify the team's attributes for the next match). Two English
and three German event files shipped.

### World Cup

32 teams in eight groups of four in a fixed order, a single round robin,
then a knock-out from the round of 16 with third-place match and final
(`gamemodes/WorldCup.java:93-109`, `:458-523`). The user's tied knock-out
matches go to extra time and penalties; simulated ties are decided by a
random extra goal.

### Data model

Shipped upstream: 393 team files, 67 stadiums, 15 referees, 10 weather
types.

- **Team**: id, name, description, group (national, club or special team),
  home stadium, three colour sets (home, away, goalkeeper) and exactly five
  players with name, four attributes, headdress and glasses
  (`match/TeamInfo.java:74-188`).
- **Referee**: id, name, colours, competence, strictness, loyalty.
- **Stadium**: see above; placed objects carry a position in metres and a
  rotation in degrees.
- **Save game**: the whole season including every match day, result and
  table, as XML.

## 11. Known defects

All entries were re-checked against the source lines given. The list is not
exhaustive. Its purpose is to stop these behaviours from being copied as if
they were intended.

**Game modes**

- **Career saves cannot be loaded.** The line that loads the all-stars
  league is commented out, which makes the following null check the body of
  the `if`, so loading always ends in "Season has not all 4 leagues"
  (`gamemodes/reports/Season.java:156-162`).
- **Attribute-changing career events do nothing.** The event sets the
  modifiers, and the "Continue" button then calls `startMatchDay` again,
  which resets them before the match (`gamemodes/Career.java:883-886`,
  `data/gui/en/career.xml:2080`).
- **The lawn never wears.** `lawnWear()` has no caller
  (`match/stadium/Field.java:309`).
- Goal records are written with attribute `timephase` and read as
  `timePhase` (`gamemodes/reports/Goal.java:90`, `:108`).

**Referee and rules**

- Prejudice in the card formula uses integer division, `prejudice / 10`, so
  bribes of stage 1 and 2 (prejudice 4 and 7) do not affect cards at all
  (`match/referee/RefereeAI.java:749`).
- A goalkeeper is sent off for a second yellow although the comment says
  goalkeepers must always stay; the condition lacks parentheses
  (`match/characters/Player.java:703-704`).
- A ball that goes out behind the goal line before any player touched it
  dereferences a null player; the throw-in branch has the check, this one
  does not (`match/Match.java:739-740`).
- The "narrow miss" commentary fires for any high ball because of operator
  precedence (`Match.java:764-766`).
- The crowd's red-card reaction is unreachable: the branch tests
  `YellowCard` twice (`match/stadium/crowd/CrowdMood.java:211`, `:220`).

**Players and AI**

- Slide-tackle reach: a line under the comment "vertical radius" overwrites
  the horizontal reach instead (`Player.java:185-187`).
- Shots placed in the corners (`Left`, `Right`) aim at `z = ±2.4`, outside
  the 4 m goal mouth, so they miss unless the random error brings them back
  *(inferred)*.
- The lane test's extra tolerance at the far end never applies: the helper
  returns its interpolation value through a parameter passed by value
  (`util/MathTools.java:360-396`).
- The goalkeeper of the left-side team does not shift sideways towards the
  ball: the guard multiplies both sides by `side`, which is only correct for
  the right-side team (`match/teamai/TeamAI5.java:990`) *(inferred)*.
- The covering defender is always the same player: both branches select
  `getPlayer(2, -1)` (`TeamAI5.java:804-806`).
- Sent-off players can still receive orders because of operator precedence
  (`TeamAI5.java:639-640`).
- `Character.setVisible` ignores its argument and always hides
  (`match/characters/Character.java:759-762`).

**Engine and interface**

- The thread that updates sound tracks is never started
  (`GameEngine.java:348`), so fades between tracks do not progress
  *(inferred)*.
- Key assignments are saved to the per-user directory and loaded from the
  game directory, so remapping does not survive a restart
  (`input/KeysAssignment.java:68`, `:145`) *(inferred)*.
- `usefadeout` is compared with `==` on strings and never matches
  (`gui/loader/GUILoader.java:78`).
- The 3D sound listener position writes x, y and z to the same index
  (`audio/lwjgl/LWJGLSoundEngine.java:295-297`).

## 12. What this means for Bolzplatz 27

### Keep as a specification

These parts describe what the game *is*, are independent of the old engine,
and have no equivalent to copy from elsewhere.

| Part | Why |
|---|---|
| Five-a-side on a small pitch, no offside | The identity of the game. Make team size and pitch size data, with 5 and 40 × 20 as the defaults |
| Match phases and statuses, scaled clock, stoppage time, extra time, shoot-out | A complete and proven flow; rebuild as an explicit state machine |
| Restart procedures as scripted sequences | Readable and easy to extend; add a wall and aimed AI deliveries |
| Referee with personality: competence, strictness, loyalty, prejudice | The most distinctive idea of the original |
| Career frame: league pyramid, all-stars, stadium building feeding attendance and income | A working loop to build depth onto |
| Crowd mood and commentary events with priorities | Small systems with large effect on atmosphere |
| Comic touches: rubbish-bin goals, the beer bar, fouling the referee | The sense of humour named in the project goals |

### Design anew

These are where "realistic match dynamics, mechanics and game logic" have to
come from. The original offers little to build on.

| Part | Original | Direction |
|---|---|---|
| Time step | Frame time, `float` seconds | Fixed simulation tick, separate from rendering |
| Ball | No friction, drag or spin; whole velocity scaled on bounce | Rolling and sliding friction, drag, restitution on the normal component, spin, per-surface values so that lawn and weather matter |
| Movement | Constant speed, instant turns, no collisions | Acceleration, turn rate, momentum, body contact and shielding |
| Ball control | Glued 0.6 m in front | Touches, first touch quality, loss of control at speed |
| Tackling | Slide tackle only | Standing tackle, slide tackle, interception |
| Fouls | Slide tackle near an opponent | Contact-based detection, advantage rule, handball optional |
| Goalkeeper | Part of the team AI, walks, 0.2 s grid | Own state machine: positioning, reactions by attribute, dives, punches, distribution |
| Team AI | Fixed slots, one chaser, random pass and shot | Roles and formations, marking, pressing, evaluated passes and shots, awareness of score and time |
| Team-mates of a human | Do not defend | Full AI support, with player switching to the best-placed defender |
| Difficulty | None | Levels that change decision quality and reaction time, not attributes |
| Energy | Only drains | Drain and recovery, half-time recovery, visible effect |
| Statistics | List of goals without scorer | Scorers, minutes, shots, possession, cards |
| Progression | None | Player development, transfers and training are Phase 4 topics |

### Drop

Irrlicht, Jirr, LWJGL and SDL glue; the static `GameEngine` locator; the XML
interface system and bitmap fonts; the Swing settings tool; the web-based
hall of fame; launchers and installers.

### Mapping to Godot 4

| Original | Godot 4 |
|---|---|
| Variable-step main loop | `_physics_process` on a fixed tick for simulation, `_process` for presentation |
| `GameEngine` static locator | Scene tree plus a small number of autoloads |
| XML screens, groups, fly-in positions | Scenes of `Control` nodes, themes, tweens or `AnimationPlayer` |
| Language XML and per-language menu files | One interface, translated with `tr()` and translation files |
| Virtual key bit masks | Input actions in the `InputMap`, per device |
| Ten fixed sound tracks | Audio buses and stream players |
| Action sets | State machines and awaited sequences |
| Team, referee and stadium XML | Custom `Resource` types or JSON |
| Save games relative to the working directory | Files under `user://` |
| Texture recolouring for kits | A shader with colour parameters |
| Billboard spectators | `MultiMeshInstance3D` |

### Scope proposed for the vertical slice (Phase 2)

One pitch, two teams of five, placeholder CC0 assets:

1. Fixed-tick ball with friction, drag and correct bounces.
2. Player movement with acceleration and turning; pass, shot, sprint,
   tackle.
3. Kick-off, goal, throw-in, corner and goal kick as a match state machine.
4. A goalkeeper with his own logic.
5. One AI opponent that passes, shoots and defends as a team.
6. Keyboard and gamepad for one or two local players.

Referee, cards, free kicks and penalties follow once this plays well.

### Licence note

All code in this project is under GPL-2.0-or-later, so code translated from
the Java sources fits the project's licence without further steps. When a
Godot script is a translation of a specific Java class, name that class in
the file header, in line with the GPL requirement to mark modified files. Data values
quoted in this document come from the original game data, which is under
CC BY-NC-SA 2.5; new balance values should be chosen for the new simulation
rather than copied in bulk.
