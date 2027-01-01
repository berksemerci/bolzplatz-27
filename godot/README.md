# Bolzplatz 27 — Godot project

This folder holds the new game. It is a [Godot 4](https://godotengine.org/)
project written from scratch for Bolzplatz 27; it contains no code and no data
from the 2006 game.

> **Status:** complete for a first release, version 0.1.0. Six-a-side matches
> in a cage against the computer, with up to four people on one machine, or
> over the network; a season, a cup, a career in which a ground is built up
> from an empty lot, and editors for teams and grounds. The sound is made in
> code, the look in code and by Blender scripts.

This page says how the game works and how it is built. To learn how to play
it, read [the manual](../docs/playing.md).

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
| `--ground=ID` | With `--match` or `--demo`: the ground the match is played at, by its id, such as `old-harbour` (the default is the home team's; see [Grounds](#grounds)) |
| `--time=T` | With `--match` or `--demo`: the time of day, `day`, `evening`, or `night` under floodlights (the default is the time that is usual at the ground) |
| `--weather=W` | With `--match` or `--demo`: `rain` or `snow` instead of fine weather |
| `--level=N` | With `--match` or `--demo`: how well the computer plays, from `0` (beginner) to `4` (expert); `2` is normal and the default |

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
- F2 lets a second player join or leave (the away team), but not in a match of
  a season, a cup or a career. He joins only if there are keys or a gamepad
  for him.
- F1 shows or hides the list of controls. The list shows the keys and buttons
  of the people who play as they are bound at that moment.
- R starts a new match, but only in one started with `--match` or `--demo`.
  Elsewhere the pause menu or the result has a button for it, unless the
  match counts for something.
- When the match is over, the button that chooses in the menus leads on to
  the result. For a second after the final whistle, and again after the
  result has come up, it does nothing, so that nobody who is still kicking
  leaves by mistake; whoever goes on hammering it or holds it down has to
  let go of it for a moment first. A click on a button always counts.

Keys are bound by their position on the keyboard, so other layouts work the
same way; the game names a key by what is printed on it on your keyboard.

**Gamepads.** The first gamepad that is plugged in belongs to player 1, the
second to player 2, the third and fourth to players 3 and 4, who have no
keys (see [Multiplayer](#multiplayer) for who plays where). Players 1 and 2
can use their keys and their gamepad side by side. Gamepads can be plugged
in and pulled out while the game runs: a gamepad that comes back goes to the
player who had it. When somebody who has nothing else to play with loses his
gamepad in the middle of a match at one machine, the pause menu opens. The
table names the buttons as a gamepad in the Xbox
style does. The game uses the names of the gamepad it finds (Cross and
Circle, or the letters where a Nintendo gamepad has them), and where it
cannot tell, it names a button by where it is: bottom button, right
shoulder.

**Changing them.** None of this is fixed. For each of the four players the
game knows which of the two sets of keys and which gamepad he has, what
every action is bound to, and how far a stick has to be pushed before it
counts; it also knows whether gamepads may rumble. A key can only be used
once on the keyboard and a button once per player: one that is taken is
refused, or the two actions swap. F1, F2, R and Escape, and Start on a
gamepad, are kept for the game itself.

All of it is saved in `controls.json` in the game's user data and read when
the game starts. If the file is missing, damaged or from another version of
the game, the controls above apply. The "Controls" tab says when a file cannot
be read, and the next change keeps it under another name (see
[Saved files](#saved-files)).

A gamepad rumbles briefly at a goal, at a foul, and when the player you
control is brought down.

**The screen for it** is the "Controls" tab of the settings, in the main menu
and in the pause menu. Choose a player at the top; the tab then shows what he
plays with and, for every action, its keys on the left and its buttons on the
gamepad on the right.

- "Plays with" opens a list for the keyboard (none, the first or the second
  set of keys) and one for the gamepad (none, automatic, or one of those that
  are plugged in, by name). A set of keys or a gamepad that another player
  holds says so; choosing it takes it from him.
- Choosing a key or a button asks for the new one: press it, or push a stick
  or pull a trigger. Escape, Start on any gamepad or a click gives up. If
  another action has it already, the game says which and offers to swap the
  two or to leave everything as it is.
- Below the actions are the dead zone of the player's stick, "Defaults for
  this player", the switch for the rumble of all gamepads, and "Defaults for
  everything", which asks once more.

The tab follows what happens while it is open: a gamepad that is plugged in
or pulled out shows at once. The buttons of a gamepad that is not there are
pale and cannot be changed until it is.

In the menus a gamepad moves with the D-pad or the left stick, chooses with A
and goes back with B, whichever player holds it and whatever those buttons
are bound to in a match.

"Controls" in the pause menu lists the keys and buttons of the people who
play that match, up to four, as they are bound at that moment. In a network
match those are the people at this machine.

## What is in a match

- Ball physics of its own: gravity, air drag, spin and curve, bouncing,
  sliding and rolling on grass, goal frame, nets and fence.
- Players with limited acceleration and turning, sprint and stamina, who tire
  over a match.
- Fine weather, rain and snow. On a wet floor the ball skids and runs further,
  wet earth turns to mud and holds it, and snow slows it down and takes the
  bounce out of it. The players need longer to start, to stop and to turn. See
  [the weather of a season](#the-weather-of-a-season).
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
- A half does not end while a penalty waits to be taken or a shot is on its
  way to the goal, but as soon as that is decided, and three seconds after a
  shot at the latest. The clock stands at 45 or 90 while it waits.
- A restart waits ten seconds for the person whose turn it is; then the
  computer takes it for him. The screen counts the last five down.
- Sound made in code: the ball, the players, the referee's whistle, the
  people around the cage and the town behind it.
- For a match that somebody has to win: extra time of two short halves, and
  if that is level too, a penalty shoot-out. Five penalties each, taken in
  turn at the same goal by the outfield players from the best shot down and
  then the goalkeeper, until one team cannot be caught; after five each, the
  first pair of which only one goes in decides it.
- Six in a team, in one of three formations, see [Formations](#formations).
- A team AI for both teams and for the team-mates of a human player. It
  keeps the ball and passes it, shoots when a corner of the goal is open,
  and defends with one player on the ball and a second one between ball and
  goal.
- A look of its own: figures that run, kick, slide, dive, fall and cheer, a
  cage with turf, goals and a chain-link fence, thirteen kinds of places
  around it, three times of day, rain and snow. See
  [How it looks](#how-it-looks).

Not in yet: handball, substitutions, and music. There is no offside, as in the original.

## Formations

Two defenders and two forwards stand in front of every goalkeeper. What the
fifth man does is what tells the three formations apart:

| Formation | The fifth man | How it plays |
|---|---|---|
| 2-1-2 | a midfielder | He goes along with the ball further than the others and wins it most often. The usual one. |
| 3-2 | a third defender | He stands behind the other two without the ball and steps up with it. The team has the ball longer, but only two in front to pass it to. |
| 2-3 | a third forward | Always somebody free up front, and room behind for the other team. |

Every formation has two small tables in `sim/formation.gd`: where the six stand
while they have the ball and where while the others do, as if it lay on the
centre spot. All places move along with the ball, and two more tables are for
a kick-off. The team AI works the same with all of them: one man goes to the
ball, one gets between it and the goal, and the others hold their places.

They are not quite level with each other. The report plays each against each
other, 103 matches a pairing, between teams that are equally good. Goals per
match by which the first one won, with the standard error:

| | Won | Drawn | Lost | Goals per match | Difference |
|---|---|---|---|---|---|
| 2-1-2 – 3-2 | 57 % | 18 % | 24 % | 1.69 : 1.16 | +0.53 ± 0.14 |
| 2-1-2 – 2-3 | 48 % | 24 % | 28 % | 1.63 : 1.33 | +0.30 ± 0.14 |
| 3-2 – 2-3 | 39 % | 27 % | 34 % | 1.50 : 1.23 | +0.27 ± 0.16 |

So 2-1-2 is the safest choice when the computer leads the team, by about as
much as a rating that is 0.05 to 0.1 higher is worth. How that is for somebody
who plays himself has not been measured.

Each of the thirty-two teams has a formation it usually plays. You pick yours
before a quick match, when you set up your own team, and before every match of
a season, a cup or a career; over the network each side picks its own. Nine are
in a squad, and one of them at least is at home where the fifth man of another
formation plays, so a change of formation is a change of that man: see
[Teams](#teams).

`tools/formation_report.gd` plays these matches and prints what came of them:

```
godot --headless --path . --script res://tools/formation_report.gd -- 24
```

## Balance

Attack and defence are tuned on matches the computer plays against itself.
Over 240 matches of two halves of two and a half minutes each, between teams
that are as good as each other to within 0.05, a match has on average:

| | Per match |
|---|---|
| Goals | 3.1 |
| Shots | 20, of which 15 % are goals |
| Passes | 195 |
| Fouls | 5.7 |
| Yellow cards | 1.4 |
| Red cards | 0.12, one in nine matches |

Of 300 penalties 71 % are scored.

`tools/balance_report.gd` plays such matches and prints these figures and
more:

```
godot --headless --path . --script res://tools/balance_report.gd -- 24
```

The arguments are the number of matches, the seconds per half and the number
of penalties to try; all three can be left out. `--weather=rain` or
`--weather=snow` plays them in that weather, and `--ground=ID` at a ground.

Weather changes how a match is played more than how it ends. Over forty-eight
matches on grass there are:

| Per match | Fine | Rain | Snow |
|---|---|---|---|
| Goals | 3.3 | 3.2 | 3.5 |
| Shots | 20 | 19 | 20 |
| Fouls | 6.0 | 5.2 | 5.3 |

Neither end of the pitch is the better one to play towards. Whatever is left
to chance on the pitch is rolled the way a team plays, so a match with the
teams at the other ends is the same match turned by half a circle.
`tests/test_symmetry.gd` plays both and compares them tick by tick.

These figures describe the computer against itself at its normal level.
[Difficulty](#difficulty) has the other levels.

### What the ratings are worth

Each of the ten ratings of a player changes what its name says. Five are those
of his body and five those of his skill, and the years treat the two
differently, see [Career](#career). The body:

- **Pace** is his top speed, and the quicker of two men wins a duel a little
  more often.
- **Acceleration** is how fast he gets there, which decides who is first at a
  loose ball.
- **Stamina** is how long he can sprint, and how much running costs him over
  the match: as he tires, he no longer recovers all his speed. After a match
  he is still as fast as 86 % of what he was with a stamina of 0.3, and as
  98 % with one of 0.9.
- **Strength** is how well he holds the other off in a duel and shoulder to
  shoulder, how hard a shove it takes to bring him down, how much of his speed
  he keeps when he is fouled or slid at, and a little of how hard he shoots.
- **Jumping** is how high a ball he can head, and who of two gets his head to
  it first. A goalkeeper who jumps well gets his hands to higher shots.

The skill:

- **Technique** (`control` in the files) is how hard a ball he can bring down,
  and how well he shields it in a duel.
- **Passing** is how exactly and how firmly he passes.
- **Finishing** (`shooting` in the files) is how close to where he aims a shot
  goes, and how hard it is.
- **Heading** is how exactly and how hard he heads, at the goal and to a
  team-mate.
- **Handling** is how soon a goalkeeper reacts, how seldom a shot slips past
  his hands and how hard a shot he can hold.

What that comes to was measured in matches between two teams that are alike,
all ratings at 0.6, except that one of them has one rating of all its players
at 0.3 or at 0.9. The table has the goals that team wins or loses by per
match and what the rating does to its play, over 120 matches each for the
seven ratings there were first and 60 for strength, jumping and heading, which
came later:

| Rating | At 0.3 | At 0.9 | Shows in | At 0.3 | At 0.9 |
|---|---|---|---|---|---|
| Pace | −0.44 | +0.13 | Shots | 8.0 | 11.3 |
| Acceleration | −0.12 | +0.33 | Shots | 9.5 | 10.3 |
| Technique | −0.19 | +0.04 | Duels won | 48 % | 52 % |
| Passing | −0.34 | +0.18 | Passes that arrive | 87 % | 90 % |
| Finishing | −0.09 | +0.52 | Shots that go in | 11 % | 19 % |
| Stamina | −0.23 | +0.13 | Shots | 8.1 | 10.2 |
| Handling | −0.23 | +0.45 | Shots saved | 59 % | 78 % |
| Strength | −0.47 | +0.10 | Shots | 8.6 | 10.8 |
| Jumping | −0.02 | +0.40 | Shots | 10.3 | 11.8 |
| Heading | −0.30 | +0.25 | Shots | 10.2 | 10.8 |

The goals are only known to within about 0.15 either way (the standard error;
0.2 in the last three rows), so the order of the ratings in this table means
little; that each of them helps is plain from both columns. The table is from
the time when five were in a team and not six. What a rating does to a player
has not changed since, but the figures of a match have a little.

All together they are meant to tell a good team from a poor one without
settling the match beforehand. A team rated 0.2 above another was to beat it in
65 to 75 % of their matches: over 120 of them it won 68 %, drew 25 % and lost
7 %, with 2.1 goals to 0.7. Two neighbours in the ranking are as good as level.
[Quick results](#quick-results) has the same for other gaps.

`tools/ratings_report.gd` plays such matches and prints these figures and
more; `tests/test_ratings.gd` puts each rating to the test in the situation it
is made for:

```
godot --headless --path . --script res://tools/ratings_report.gd -- 120
```

## Difficulty

The team AI plays at one of five levels: beginner, easy, normal, hard and
expert. A level changes how a team decides and how quickly it reacts, with
the ball and without it. The players stay the same: nobody runs faster or
shoots harder at a higher level. Normal is the team the figures under
"Balance" were measured with.

| | Beginner | Easy | Normal | Hard | Expert |
|---|---|---|---|---|---|
| Seconds on the ball before a pass or a shot | 0.6 | 0.45 | 0.3 | 0.3 | 0.2 |
| Pace with the ball during those seconds | 70 % | 80 % | full | full | full |
| Gets rid of the ball once an opponent is within | 4.0 m | 3.6 m | 3.0 m | 2.6 m | 2.0 m |
| A pass has to miss an opponent by | 1.0 m | 1.1 m | 1.2 m | 1.2 m, and 0.1 m more for every metre it has travelled | 1.2 m, and 0.3 m more for every metre |
| Shoots on sight from inside | 11 m | 10.5 m | 10 m | 10 m | 10 m |
| Aims inside the post by | 1.0 m | 0.8 m | 0.6 m | 0.6 m | 0.6 m |
| Seconds before anybody goes for a lost ball | 0.2 | 0.15 | 0 | 0 | 0 |
| Stands off a man who runs with the ball by | 0.8 m | 0.7 m | 0.4 m | 0.4 m | 0.4 m |
| A second defender gets between ball and goal | no | 5 m from the ball | 5 m | 4 m | 2.5 m |
| The others mark the men who could be passed to | no | no | no | no | yes |
| Seconds the goalkeeper needs to react to a shot | 0.42 | 0.37 | 0.30 | 0.26 | 0.18 |

A beginner team gives its opponent time on the ball and leaves the way to
its goal open. An expert team is not hurried into a pass, plays no pass an
opponent has time to step into, and marks the men the ball could go to.

What makes a team better was measured and not assumed, and one thing came
out the other way round than expected: a team that passes sooner when an
opponent comes near is the weaker one, because such a pass goes to whoever
is free and not to whoever is well placed. So the higher levels keep the
ball longer and pass less often. A low level takes longer to decide what to
do with the ball and dwells on it meanwhile; if it ran on at full pace,
taking longer would make it the better team.

Every level has played every other one in eighty matches of two halves of
two and a half minutes, half of them as either team. Goals per match of the
level in the row, minus those of the level in the column:

| | Beginner | Easy | Normal | Hard | Expert |
|---|---|---|---|---|---|
| **Beginner** | | −1.18 | −2.01 | −3.95 | −4.72 |
| **Easy** | +1.18 | | −1.16 | −2.80 | −2.74 |
| **Normal** | +2.01 | +1.16 | | −0.85 | −2.14 |
| **Hard** | +3.95 | +2.80 | +0.85 | | −0.90 |
| **Expert** | +4.72 | +2.74 | +2.14 | +0.90 | |

The same matches for the higher level of each pairing, with the standard
error of the difference:

| Pairing | Won | Drawn | Lost | Goals per match | Difference | Shots per match |
|---|---|---|---|---|---|---|
| Easy – Beginner | 56 | 14 | 10 | 2.20 : 1.02 | +1.18 ± 0.19 | 13.0 : 6.0 |
| Normal – Beginner | 64 | 11 | 5 | 2.70 : 0.69 | +2.01 ± 0.18 | 17.3 : 4.8 |
| Hard – Beginner | 77 | 2 | 1 | 4.21 : 0.26 | +3.95 ± 0.24 | 24.4 : 2.4 |
| Expert – Beginner | 80 | 0 | 0 | 4.90 : 0.17 | +4.72 ± 0.24 | 26.9 : 2.9 |
| Normal – Easy | 49 | 18 | 13 | 2.17 : 1.01 | +1.16 ± 0.20 | 12.4 : 7.3 |
| Hard – Easy | 75 | 5 | 0 | 3.20 : 0.40 | +2.80 ± 0.16 | 18.1 : 4.4 |
| Expert – Easy | 71 | 7 | 2 | 3.09 : 0.35 | +2.74 ± 0.20 | 19.8 : 4.2 |
| Hard – Normal | 48 | 21 | 11 | 1.79 : 0.94 | +0.85 ± 0.16 | 12.3 : 7.1 |
| Expert – Normal | 68 | 11 | 1 | 2.59 : 0.45 | +2.14 ± 0.17 | 15.4 : 6.6 |
| Expert – Hard | 49 | 19 | 12 | 1.64 : 0.74 | +0.90 ± 0.16 | 13.9 : 8.7 |

And how each level played, per match, over its matches against the four
others:

| | Beginner | Easy | Normal | Hard | Expert |
|---|---|---|---|---|---|
| Goals scored | 0.5 | 1.0 | 1.6 | 2.5 | 3.1 |
| Goals conceded | 3.5 | 2.4 | 1.5 | 0.8 | 0.4 |
| Shots | 4 | 7 | 11 | 16 | 19 |
| Passes | 77 | 82 | 97 | 87 | 78 |
| Passes that arrive | 82 % | 87 % | 90 % | 93 % | 96 % |
| Share of the ball | 41 % | 44 % | 49 % | 55 % | 61 % |
| Kick-ins given away | 2.7 | 2.7 | 2.1 | 2.3 | 2.8 |

`tools/difficulty_report.gd` plays these matches and prints the tables:

```
godot --headless --path . --script res://tools/difficulty_report.gd -- 80
```

The arguments are the number of matches per pairing and the seconds per
half; both can be left out, and forty matches are the default. Eight hundred
matches take the better part of an hour. With a third argument such as `2/4`
only every fourth pairing is played, starting with the second, so that four
processes side by side share the work.

A team is put at a level with `sim.brains[team].set_level(TeamBrain.Level.HARD)`.
The same AI moves the team-mates of a human player, at the level of his team.
`tests/test_difficulty.gd` stages what the levels do differently.

Nobody could test here how the levels feel to a human player: the figures
only say how the levels do against each other.

## Fouls and cards

A slide tackle is the usual way to commit a foul, and a clumsy challenge on
his feet the other one.

- A slide that reaches the ball first is fair, even if the opponent then
  stumbles over it. A slide that reaches the man first, or goes through him
  from behind, brings him down and is a possible foul.
- Whoever is beaten in a challenge sometimes gets the man: from the front or
  the side he **trips** him, from behind he **pushes** an opponent he runs
  into or **holds** the shirt of one who gets away. It happens more often at
  speed and from behind, and less in his own penalty area or on a yellow card.
- `sim/foul.gd` describes a foul: how fast the two met, from which side, how
  far away the ball was, whether the ball was played as well, and what it has
  spoiled.
- Whether it is given depends on the referee. He has three values: how much
  he sees (`competence`), how quickly he shows a card (`strictness`) and
  whether he leans towards a team (`bias`). An average referee misses about
  one foul in six.
- If the fouled player had already played the ball and his team still has it,
  the referee plays **advantage**. If the other team wins the ball within two
  seconds, he gives the free kick after all.
- Cards are shown when play next stops, for two reasons. One is how hard the
  foul was: the harder, the later and the more from behind, the likelier a
  yellow and then a red card. The other is what it has spoiled: a **clear
  chance** (near the goal with nobody but the goalkeeper in the way) is a red
  card, or a yellow one if there is a penalty for it and he went for the ball;
  a **promising attack** is a yellow card. A second yellow card is a red one.
- A player who is sent off walks off through the gate and watches from behind
  the fence, and his team plays on with one player less.
- A team that has three of its six players sent off **forfeits the match**.
  It is over at once and lost by 3 : 0. If the other team had scored more
  than three goals, those stand; the goals of the team that forfeits do not
  count.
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
that says how it is put together. Making all of them takes about half a second
of one processor core. That happens on a thread of its own while the menu
opens, and they come out the same on every run.

- **Ball:** three kicks from a pass to a shot, chosen by how fast the ball
  leaves the foot; a bounce on the turf; the ring of post and crossbar; the
  rattle of the fence; the net; the goalkeeper's gloves catching and parrying.
- **Players:** a challenge for the ball, the scrape of a slide tackle, a
  player going down.
- **Referee:** a pea whistle. One short blast for a foul, for a ball that is
  out and before a kick-off, a free kick or a penalty; a long one for a goal
  and for a penalty given; two for half-time and three for full time.
- **Surroundings:** traffic far away and wind, each a loop without a seam,
  and birds now and then. In the rain the birds keep quiet, and a third loop is
  the rain itself; under snow the streets and the wind are duller. The few
  dozen people around the cage murmur, louder as the ball comes near a goal;
  they cheer a goal, go "ooh" at a near miss or a great save, and applaud.
- **Interface:** move, confirm and back.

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

The game comes with thirty-two teams from the same invented town, from the
Harbour Herons, rated 73, down to the weakest of the lowest division, rated 37.
The teams, their colours and
their players are made up for this game; none stands for a real club or a
real person. Each has a formation and a squad of nine: six who play and three
on the bench. A player has a position and ten ratings from 0 to 1: pace,
acceleration, stamina, strength and jumping, and control, passing, shooting,
heading and, for goalkeepers, handling. The match is played with the ratings of
the six who start. A file from before there were strength, jumping and heading
is read as it is: each of the three is made up from the ratings the player has,
so that he is as good as he was. A file from the time of five in a team gets a
midfielder who is as good as the others are on average.

A team is a small JSON file. Teams that people make themselves are kept in
the `teams` folder of the game's user data, one file for each team, and are
found when the game starts; one that has the id of a team of the game takes
its place. The game names a new file after the id of its team, but a file may
have any name: the team is saved to the file it came from, and deleted with
it. If two files have the same id, both teams are there. The file that is
named after the id keeps it, or else the first one by name, and the other team
goes by the id with a number after it. A file whose team cannot play is left
alone, and "Teams" names it and says what is wrong.

If two teams wear shirts that look alike, the away team changes into its
second kit, and each goalkeeper gets a shirt nobody else on the pitch wears.

**Making a team.** "Teams" in the main menu lists all teams, one's own
first, each with its kit and its rating. A team of the game can be looked at
and copied, but not changed or deleted. A team of one's own can be changed
and deleted, and the game asks before it deletes one. A new team starts with
a name, two kits and a squad drawn at random, or as a copy of any other team.

The editor has three tabs. "Team" has the name, the three letters for the
scoreboard (suggested from the name until they are set by hand) and the ground
the team is at home at. "Kits" has shirt, shorts and socks of both kits, from a
palette of thirty-two colours or mixed from hue, saturation and brightness. The
kits are drawn as they are chosen, and a warning says when the two shirts look
so much alike that there would be no kit to change into. "Squad" has the nine
players and the formation the team usually plays. The first six start, in the
order goalkeeper, two defenders, the fifth man of the formation, two forwards: a
player has the position of his place, and two players change places with the
arrows beside them, or with X on a gamepad. Each player has a screen
of his own for his name, his number (no number twice), the position of a
substitute, his look (five complexions, eight hair styles and his own face or
one of sixty others, shown on the figure of the match) and his ten ratings.
"Random" draws a name, a player or the whole squad; the names are put together
from the same invented parts as those of the game's teams.

Nothing is saved before "Save" is pressed, and leaving with changes asks
first. A team with something wrong (no name, a name another team has, fewer
than three letters, a player without a name, more points than the budget
allows) cannot be saved, and what is wrong is written in red next to it. A
saved team can be chosen for a quick match at once.

Names are typed on the keyboard. On a gamepad, A on a line of text opens a
keyboard on the screen, and X draws a name at random.

**The budget.** Ratings are not free. A player costs his rating, in points from
0 to 100, in the position that suits him best: a forward with the hands of a
goalkeeper costs what the goalkeeper costs. The six who start may cost 444
points together and the three on the bench 215, and a single rating goes from
20 to 95. That is a little more than the best team of the game costs (its six
cost 439 points and its bench 209), so a team that spends everything has a
rating of 74, a point above the Harbour Herons; the teams of the game go from
37 to 73. A new team starts at about 64 and has points left to give. The rule
is in `data/team_budget.gd`.

"No limit on ratings" lifts the budget for a team, and its ratings then go
from 1 to 99. Such a team is marked (`unlimited` in its file) and plays quick
matches only: seasons and cups leave it out (`TeamBudget.keeps_to(team)` says
whether a team may take part). A file that breaks the budget without the mark
is read as if it had it.

A team of one's own that has the id of a team of the game takes its place.
The editor never makes one (a copy gets an id of its own), but a file put
into the folder by hand can be one. It is listed with one's own teams as a
stand-in and can be changed like any of them; when it is deleted, the team of
the game is there again.

## Grounds

A match is played at a ground. A ground is how the place looks and nothing
more: the pitch, the goals and the fence have the same size everywhere,
because they are part of the simulation, so a match plays the same wherever
it is played. What a ground has of its own is

- the pitch: artificial turf, a meadow, a hard court, asphalt or red ash, in
  two colours and a pattern (stripes across or along, checks, or the areas
  in the second colour), how worn it is, and the colour of its lines;
- the cage: the colours of the goal frames, the fence posts, the wire and
  the boards;
- what stands around it: one of thirteen kinds of surroundings (blocks of
  flats, terraced houses, a park, a harbour, a canal, a works yard, a tram
  depot, a schoolyard, allotment gardens, an underpass, a rooftop, a market
  square, an empty lot between houses), what the houses are built of, a colour
  of paint, a landmark on the skyline (chimneys, a gas holder, a windmill, a
  crane, a water tower, a clock tower, or none), the kind of trees, how many
  trees, cars and benches there are, and whether the cage has floodlight
  masts;
- the time of day it is usually played at, and a number the details are
  drawn from: the same number makes the same place on every machine.

Nothing at a ground carries lettering, and none stands for a real place.

Each of the thirty-two teams has a home ground, and no two share one: the
Harbour Herons play on a painted court on the quay, the Allotment Moles on a
meadow between garden huts, the Rooftop Pigeons on top of a tall house. The
home grounds were made the way the teams were, as a table in
`data/ground_database.gd` with a line or two for each: a kind of
surroundings, a surface and colours that fit the name and the shirts of the
team. Each was then looked at in the match camera by day, in the evening
and at night, and the table changed until it held up. The grounds of the
lower half are lots between the houses, told apart by their surfaces, colours
and what stands on them: the teams of the Second Division have the better ones,
those of the Third play on worn earth, ash and asphalt. Two more grounds
belong to nobody. One is The Empty Lot, on which a career begins, the other
The Cage. It is the place the game always had, and a
match is played there when a team names no ground or one that is gone, so a
match always has a ground.

Grounds that people build themselves, in the ground editor, are small JSON
files in the `grounds` folder of the game's user data and are found when
the game starts. What is said above about the names of the files of teams, and
about two of them with the same id, goes for grounds too. A file that cannot
be read as a ground is passed over, and "Grounds" names it. The grounds of
the game cannot be changed or deleted, and a file with the id of one of them
is passed over as well; they can be copied, and the copy changed.

`GroundData.FIELDS` lists what a ground is made of. Files, checks and the
editor all go by that list, so a property that is added there is saved, checked
and offered in the editor without more work. The views take a `GroundData`:
`PitchView` for the pitch and the cage, `MatchLighting` for the time of day,
and `StadiumView` for the surroundings. Those it leaves to two small scripts
for each kind in `match/scenery/`: `harbour_scenery.gd` says how high the
ground lies and which models to put up (`ground_scenery.gd` is what all of them
have in common), and `harbour_models.gd` where the trees, cars and benches go
of which a ground can have more or fewer, and what else differs from one ground
to the next.

By day a frame takes between 39 and 71 draw calls at the grounds of the game,
and from 370 000 to 620 000 triangles, shadows included but without the
players; at night, when nothing around the pitch casts shadows, it is less. The
most a ground can have, with everything turned up in the editor, is 420 000
triangles of surroundings, which `tests/test_views.gd` checks for every kind of
place.

## Competitions

`competition/` holds leagues, cups and a season made of both. They are plain
classes that keep the fixtures and the results; the screens that show them
are described in [Playing a season and a cup](#playing-a-season-and-a-cup).

- **League.** Any even number of teams from four up. Everybody plays
  everybody twice, once at home and once away; the fixtures are made with
  the circle method, and nobody is at home or away three times in a row. A
  win is three points, a draw one. The table is ordered by points, then by
  goal difference, then by goals scored, then by the matches between the
  teams that are still level, and at last by name.
- **Cup.** A knockout for 4, 8, 16 or 32 teams with one match per tie. The whole
  tree is drawn at random before the first round. A tie cannot end level:
  on the pitch it goes to extra time and then to penalties, and a quick
  result that is level goes straight to a shoot-out of five penalties each
  and then one each until one team is ahead.
- **Season.** The thirty-two teams play in four divisions of eight, sorted by
  how good they are: the Champions Division, the First, the Second and the
  Third Division. Each is a league of fourteen rounds, and the five rounds of
  the Town Cup, in which all thirty-two play, lie between them, so a season
  has nineteen matchdays. At the end the last two of every division change
  places with the first two of the one below, and the next season starts with
  a history of the ones before: the champions of every division, the cup
  winners, who went up and down, and where your own team finished.

One team of a season can be your own. Its matches are played on the pitch;
all other matches of a matchday get a quick result. A league, a cup and a
season can be written to JSON and read again at any point, also in the
middle of a matchday. They name teams by their id, and a team that has been
deleted in the meantime is replaced by a stand-in, so that the season can be
played to its end.

### Quick results

A match of two halves of two and a half minutes takes the simulation several
seconds, too long for the fifteen other matches of a matchday. `QuickMatch`
makes a result from the ratings of the two teams instead, drawn so that it
looks like one the simulation would have given them:

- Each team gets fifteen chances, each a goal with the same probability. On
  average a team scores `1.28 * exp(2.54 * lead - 0.93 * lead * lead)` goals,
  where `lead` is its rating minus the rating of its opponent.
- Every goal has a minute and a scorer from the six who play: nine times out of
  ten a forward, now and then the midfielder, and of two forwards the better
  shot a little more often.
- Shots, passes, fouls, cards, the share of the ball and how often each of the
  six wins it are drawn around what the simulation gives two teams that far
  apart.
- Being at home helps as little as it does in the simulation: not at all.
- In a shoot-out every penalty is scored three times out of four, about as
  often as one in a match.

The constants were fitted to 840 real matches the computer played against
itself: 120 for each of seven gaps in rating, between the teams of the game
and, for the two widest gaps, copies of them with all ratings moved apart.
The table has what the simulation gave, with the stronger team first, and
what `QuickMatch` makes of the same pairs. "Spread" is the standard deviation
of the goal difference.

| Gap in rating | | Goals | Won | Drawn | Lost | Spread |
|---|---|---|---|---|---|---|
| 0.00 | real | 1.29 : 1.21 | 39 % | 28 % | 33 % | 1.52 |
| | quick | 1.30 : 1.26 | 37 % | 27 % | 35 % | 1.54 |
| 0.05 | real | 1.50 : 1.17 | 45 % | 25 % | 30 % | 1.53 |
| | quick | 1.44 : 1.12 | 45 % | 27 % | 29 % | 1.53 |
| 0.10 | real | 1.73 : 0.98 | 57 % | 24 % | 19 % | 1.49 |
| | quick | 1.63 : 0.98 | 53 % | 25 % | 22 % | 1.53 |
| 0.15 | real | 1.67 : 0.93 | 52 % | 27 % | 22 % | 1.46 |
| | quick | 1.85 : 0.84 | 62 % | 22 % | 16 % | 1.56 |
| 0.20 | real | 2.06 : 0.68 | 68 % | 25 % | 7 % | 1.56 |
| | quick | 2.06 : 0.74 | 70 % | 19 % | 11 % | 1.58 |
| 0.30 | real | 2.54 : 0.63 | 87 % | 8 % | 5 % | 1.57 |
| | quick | 2.51 : 0.55 | 82 % | 12 % | 5 % | 1.62 |
| 0.40 | real | 3.08 : 0.34 | 96 % | 4 % | 0 % | 1.47 |
| | quick | 3.05 : 0.40 | 91 % | 7 % | 2 % | 1.69 |

The teams of the game are rated from 0.37 to 0.73: in the first season two
teams of one division are at most 0.12 apart, the best and the worst of the
cup 0.36. The mean of 120 matches is only known to within about 0.15 goals, and
a share of them to within about 4 points, one time in three it is further off.
The quick results differ from the real ones by at most 0.25 goals and 9 points
in any row, and the rows lie on either side.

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

## Playing a season and a cup

"Season" in the main menu sets up a season with a team of your own: one of
the thirty-two teams, how long a half lasts and how well the computer plays.
The teams are shown by division, and yours starts in the one it is good enough
for. If
a season is saved, it offers to continue it or to start a new one in its
place. From there the season is played from one screen with five sheets, whose
names stand beside that of your team:

- **Overview.** Your team at its ground, and below it whom you play next,
  where, when, in what weather and how good the two teams are, with the
  buttons to play it and the formation you play it in. Beside that the top of
  the table and your place in it.
- **Matchday.** The results of the matchday that was played last and the
  fixtures of the next one.
- **League.** The table of your division, with your team and the places that
  go up and down marked (the other divisions are a press or two away), and the
  news of the last matchday.
- **Cup.** The Town Cup as a tree, with the way of your team through it.
- **Calendar.** The nineteen matchdays of the season and how yours went.

### The weather of a season

Every season goes from summer to winter and back. The fourteen rounds of the
leagues have their weather from one table in `competition/season.gd`:

| Rounds | Weather |
|---|---|
| 1 to 4 | Fine |
| 5 to 7 | Rain |
| 8 and 9 | Snow |
| 10 | Rain |
| 11 to 14 | Fine |

A day of the cup has the weather of the round that comes next. Each of these
spells has matches by day and late ones, in the evening or at night; what is by
day in one season is late in the next. A ground without floodlights is played
at by day only. All of this follows from the matchday and the number of the
season, so nothing about it is saved. The overview says what the next match
will be like, the calendar when it rains and snows. Matches outside a season
have fine weather.

### From one matchday to the next

Your match of a matchday is played on the pitch, or it gets a quick result
like every other match. The pause menu of such a match has no restart, and
giving the match up counts as a 0:3 defeat, or as the score stands if that is
worse; the button says so and asks once more. Once the final whistle has gone
there is nothing left to give up, and the button leads on to the result. On a
matchday without a match of yours, one button plays the others. When another
screen has come up, a press or a click counts only after 0.4 seconds, so that
a double click does not play two matchdays.
After the last matchday a screen names the champions, the cup winner, who
goes up and down and where your team finished, lists the seasons before, and
leads to the next one.

The season is saved after every matchday, with the length of a half and the
level of the computer, in `season.json` in the game's user data, next to
`settings.cfg`. There is one saved season, and its file holds the thirty-two
teams as they were when it began: changing or deleting a team of your own
does nothing to a season that is under way. A match on the pitch is not saved:
if the game is closed during one, the season stands where it stood before. If
the season cannot be saved, the hub says so until it can. If the file cannot
be read, the screen says so before a new season begins, and the file is kept
as `season.damaged.json`. A season from before there were four divisions cannot
go on either; the screen says that, and the file is kept in the same way.

"Cup" in the main menu sets up a cup on its own: 4, 8, 16 or 32 teams, picked or
drawn at random, with a team of your own among them or without. It is played
from its tree. With a team of your own you play its tie of each round, on
the pitch or as a quick result, and the rest of the round follows by itself.
Without one, or once yours is out, you pick any tie of the round and play it
as either team, watch the computer play both, give it a quick result, or let
the whole round play at once. A cup on its own is not saved; it lasts until
the game is closed, and its screens say so.

The screens of a season do not know where the season is kept. They show a
`SeasonSession` (`ui/season_session.gd`): the season, the length of a half,
the level of the computer, `on_changed`, which is called whenever the season
has changed and may return what went wrong with saving it, and `on_over`,
which is called at the end of a season and returns the one that follows.
`session.open()` shows the hub. Only the screen behind "Season" knows
`SeasonStore` (`competition/season_store.gd`), which reads and writes the
file, so whoever else owns a season can hand it to the same screens. A cup on
its own is a `CupSession` (`ui/cup_session.gd`).

## Career

`career/` holds a career: one team of your own over many seasons, in a town
whose players grow, grow old, stop and are followed by others. It is rules
and data; the screens for it are in `ui/`, see
[Playing a career](#playing-a-career).

A career plays season after season with copies of the thirty-two teams, so the
teams of the game and the ones you made stay as they are. When it starts, every
player is given an age that goes with his division: from 18 to 21 in the Third,
to 25 in the Second, to 29 in the First and to 35 in the Champions Division. In
the lower three, up to three players of a squad are older than that, a
different number in every team. His ratings follow: the young are not as good
yet, the old have less of a body and more skill, and the squad as a whole is as
good as before. The age belongs to the career and not to the team file: outside
a career no time passes. Whichever team you pick begins in the Third Division:
its players keep their names, faces, positions and who is better than whom, but
all their ratings are moved until the team is as good as the seven others there
are on average, about 0.40. Between matches you decide which six start, where,
and in which formation; a match counts for the six who start it, and goals are
counted for the player and not for his name.

After the last matchday the summer comes in steps, and each can be left to
the career:

- **Summary.** Before a season your team is given a target from where it is
  rated among the eight of its division: finish in the top two, in the top
  half or stay up. Below the Champions Division the first of these is to win
  promotion, and in the Third the last is to stay off the bottom. It is rated
  by the best six it has, whoever is lined up. Now it hears whether it met
  it.
- **Development.** Everybody is a year older. Up to the age of 28 a player gets
  better in everything, the younger the faster: the first summer brings three
  points out of a hundred, the last ones one, and all of them together about
  twenty. From 28 to 32 his body holds and his skill still grows. After 32 the
  body gives way: pace, acceleration, stamina, strength and jumping lose four
  points in the summer in which he turns 33, five in the next one and six in
  the one after, while his skill still grows a little. So he is at his best at
  32. Goalkeepers age like everybody else.
- **How the season went** decides how fast somebody learns, by one number from
  0.7 to 1.4 with 1 for an ordinary season (`career/season_form.gd`). A part
  is the place of his team in the table. The larger part is his own: a forward's
  goals, the goals a goalkeeper's team let in, and those and the balls he won
  for a defender, each compared with the others of his kind in the division.
  Who never played learns 40 % as fast as who always did, and has nothing of
  a good season. What the body loses does not depend on it. The screens call it
  a good or a poor season.
- **Retirements.** The season at 35 is everybody's last, and it is announced
  when it starts. Then he stops, and a youngster of 18 from the club's own
  youth has his place and his number, plays the same position and is not as
  good yet. So a squad stays at eight.
- **The other teams** renew themselves so that every division keeps its ages.
  Whoever has grown too old for his division goes to a team of the next one if
  he is of the usual age there, if the team is not too old already, and if it has
  somebody younger to give for him. Of the others up to three stay, a different
  number every summer, and up to three of a team leave the town and are
  followed by youngsters of 18. Nobody is ever taken from your own team: its
  players only leave when they stop or when you let them go.
- **Newcomers.** Two more youngsters from the neighbourhood would like to join
  your team each summer. They are 18, rated about 0.20 below what they can
  become, and each is good at one thing already. You choose whom to take and in
  whose place, or nobody. Left to the career, one is taken for somebody of the
  same kind of position who is not among the best and is worth less. Worth is
  the rating and the age: every year under 28 adds 0.012, every year over it
  takes 0.006, and every year past 32 takes 0.03.
- **Swaps.** One or two teams offer one of their players for one of yours:
  the same kind of position (goalkeeper, defender or forward), at least
  three years apart, and worth the same to them to within 0.02, so it is
  youth for experience. You may also ask for one player a summer in
  exchange for one of yours, and get him if yours is worth at least as much
  in the whole points the screens show. No money changes hands.
- **Money.** Every match pays: a win 170 coins in the Champions Division, 130
  in the First, 95 in the Second and 70 in the Third, a draw 90, 70, 52 and 40,
  a defeat 50, 40, 28 and 20; 5 more for each goal up
  to the fifth, 10 for a clean sheet, and 15 for every win from the third in
  a row on. A match you give up pays nothing. A season ends with a prize for
  the place in the table and for the cup. The figures are in
  `career/earnings.gd`.
- **The ground.** Money is only spent on the ground, and what is built stays.
  Your team starts on an empty lot, with two rubbish bins for a goal, rutted
  earth, lines scraped with a heel and nothing around it. The goals are built
  up in nine steps from old planks to galvanised steel with strong nets, the
  surface in six, the lines in three, the boards in three, and on solid
  boards a fence in three: 24 steps for 8,610 coins (`career/home_ground.gd`).
  A better ground plays truer, for both teams alike, and makes nobody
  stronger.
- **Those who watch.** Benches come in three steps, and then a stand of up to
  three tiers on each side. A corner stand joins the two stands beside it: it
  needs both and can be no higher than either. A stand takes the place of the
  benches that were there. All of that is 27 steps for 25,300 coins, and
  makes room for 1,732 people instead of the dozen who come to an empty lot.
  They pay at the gate. The kiosk and the advertising boards are not for sale:
  they come with a good reputation and go with a bad one
  (`career/reputation.gd`). Once there is a stand in the north-west corner,
  the kiosk is behind it and vendors with trays stand in front of the stands.
- **Light.** Floodlights come one at a time, up to four, one in each corner;
  then all four get strong lamps and at last those of a stadium. Two are
  enough to play at home in the evening too, and four to play at night. Until
  then every match at home is by day (see
  [the weather of a season](#the-weather-of-a-season)). A
  scoreboard is a chalkboard at first, then has numbers to flip, then lamps.
  Those are the last 9 of the 60 steps, for 4,640 of 38,550 coins, and like
  everything else at the ground they bring more people.

How good the youngsters who come to a team can become depends on its division,
and a little on how good the team is within the town. A team that goes up is
at first weaker than its new neighbours and then draws better youngsters; one
that goes down draws worse ones. That keeps the divisions apart and still lets
teams change places. Measured over fifty seasons of quick results in twenty
careers in which all thirty-two teams manage themselves, the ratings of the
teams as a season starts:

| Season | Mean | Spread | Lowest | Highest | Champions | First | Second | Third |
|---|---|---|---|---|---|---|---|---|
| 1 | 0.525 | 0.107 | 0.372 | 0.729 | 0.670 | 0.567 | 0.466 | 0.398 |
| 10 | 0.516 | 0.115 | 0.318 | 0.745 | 0.662 | 0.559 | 0.456 | 0.387 |
| 20 | 0.515 | 0.109 | 0.329 | 0.726 | 0.652 | 0.555 | 0.466 | 0.386 |
| 30 | 0.516 | 0.112 | 0.312 | 0.727 | 0.656 | 0.557 | 0.460 | 0.388 |
| 50 | 0.517 | 0.109 | 0.316 | 0.730 | 0.653 | 0.556 | 0.468 | 0.391 |

"Spread" is the standard deviation, and the last four columns are the means of
the divisions. In no season of any career was a team rated below 0.22 or above
0.84, and the best and the worst were between 0.289 and 0.536 apart. In the
fifty seasons of a career 10.4 different teams win the Champions Division (7 to
14), the most successful 14.9 times (10 to 22), and 23.9 of the thirty-two play
in it (21 to 27). A team that comes up goes straight down again in 37 % of the
cases. The team that rises most gains 0.24 within ten seasons, the one that
falls most loses 0.29. Ratings ten seasons apart go together with r = 0.75,
those of the first and the fiftieth season with r = 0.45. The six who start
are 24.4 years old on average and the bench 22.2. Of each team 0.16 players
stop in a summer; 0.95 youngsters come, and 0.62 players from another team. The
best player of all careers was rated 0.94.

The ages in the divisions stay what they are at the start. The share of the
players who are of the usual ages as a season starts, their mean age, and how
many of the teams have none, one, two, three or more who are older:

| Division | Season | Usual | Mean | None | One | Two | Three | More |
|---|---|---|---|---|---|---|---|---|
| Champions, 18 to 35 | 1 | 100 % | 26.4 | | | | | |
| | 2 | 100 % | 27.1 | | | | | |
| | 6 | 100 % | 27.5 | | | | | |
| | 11 | 100 % | 27.5 | | | | | |
| | 21 | 100 % | 27.3 | | | | | |
| First, 18 to 29 | 1 | 81 % | 25.1 | 19 % | 24 % | 28 % | 29 % | 0 % |
| | 2 | 91 % | 24.1 | 45 % | 32 % | 19 % | 4 % | 0 % |
| | 6 | 93 % | 24.4 | 60 % | 24 % | 13 % | 4 % | 0 % |
| | 11 | 93 % | 24.4 | 55 % | 31 % | 12 % | 3 % | 0 % |
| | 21 | 92 % | 24.5 | 47 % | 33 % | 18 % | 3 % | 0 % |
| Second, 18 to 25 | 1 | 82 % | 22.7 | 17 % | 28 % | 28 % | 27 % | 0 % |
| | 2 | 87 % | 22.2 | 32 % | 31 % | 24 % | 12 % | 1 % |
| | 6 | 89 % | 22.2 | 39 % | 34 % | 19 % | 7 % | 1 % |
| | 11 | 89 % | 22.2 | 38 % | 35 % | 18 % | 10 % | 0 % |
| | 21 | 86 % | 22.3 | 26 % | 33 % | 29 % | 11 % | 1 % |
| Third, 18 to 21 | 1 | 83 % | 20.6 | 26 % | 21 % | 26 % | 26 % | 0 % |
| | 2 | 79 % | 20.9 | 14 % | 28 % | 30 % | 19 % | 9 % |
| | 6 | 78 % | 20.8 | 10 % | 26 % | 34 % | 23 % | 8 % |
| | 11 | 78 % | 20.6 | 11 % | 21 % | 38 % | 26 % | 4 % |
| | 21 | 79 % | 20.6 | 19 % | 22 % | 21 % | 31 % | 8 % |

What becomes of a forward who is rated 0.42 at 18, always plays and has
nothing but ordinary seasons (1), good ones (1.2) or poor ones (0.8), or who
never plays; and in the ordinary ones, his body and his skill:

| Age | 18 | 20 | 22 | 24 | 26 | 28 | 30 | 32 | 33 | 34 | 35 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Ordinary seasons | 0.42 | 0.48 | 0.53 | 0.57 | 0.60 | 0.62 | 0.63 | 0.64 | 0.63 | 0.61 | 0.58 |
| Good seasons | 0.42 | 0.49 | 0.55 | 0.60 | 0.64 | 0.66 | 0.67 | 0.68 | 0.67 | 0.65 | 0.62 |
| Poor seasons | 0.42 | 0.47 | 0.51 | 0.54 | 0.56 | 0.58 | 0.59 | 0.60 | 0.58 | 0.56 | 0.53 |
| Always on the bench | 0.42 | 0.44 | 0.46 | 0.48 | 0.49 | 0.50 | 0.51 | 0.51 | 0.49 | 0.47 | 0.44 |
| His body | 0.39 | 0.45 | 0.50 | 0.54 | 0.58 | 0.60 | 0.60 | 0.60 | 0.56 | 0.51 | 0.45 |
| His skill | 0.43 | 0.48 | 0.53 | 0.58 | 0.61 | 0.63 | 0.65 | 0.67 | 0.68 | 0.68 | 0.69 |

So a career of nothing but good seasons is worth 0.04 at 32, one of poor ones
costs 0.04. Most seasons are ordinary: one in ten is below 0.8 and one in ten
above 1.2, and the same player seldom has all of one kind.

How far a team of your own climbs depends on how well you play. The report can
let a team play its matches as if all its ratings were higher than they are,
while its youngsters, its best six every summer and one swap a summer are
those anybody gets. Over twenty seasons, in 24 careers each:

| Plays better by | Second | First | Champions | Seasons there | Relegated |
|---|---|---|---|---|---|
| 0.15 (wins 62 % against equals) | season 2 | season 3 | season 5, all | 77 % | 3 % |
| 0.07 | season 2 | season 3 | season 7, all | 59 % | 8 % |
| 0.00 | season 4 | season 7, 96 % | season 12, 67 % | 19 % | 16 % |

The seasons are those in which the division is reached for the first time, in
the middle of the careers that reach it, with how many of them do. "Relegated"
is the share of seasons that end with going down.

`tools/career_report.gd` plays such careers and prints these figures and
more. It takes about six minutes:

```
godot --headless --path . --script res://tools/career_report.gd -- 50 20
```

With `--own` one team is somebody's own, `--better=0.15` makes it play better
than it is, and `--swaps` lets it ask for a swap every summer.

How fast the ground is built up depends on that as well. In 24 careers each, in
which every coin is spent at once on whatever costs least next:

| Plays better by | Steps built after season 1 | 2 | 4 | 6 | 8 | Ground complete in season | Longest wait |
|---|---|---|---|---|---|---|---|
| 0.40 (wins nearly always) | 19 | 31 | 56 | 60 | 60 | 5 | 2 matches |
| 0.15 | 15 | 24 | 45 | 60 | 60 | 6 | 3 matches |
| 0.07 | 13 | 20 | 39 | 55 | 60 | 6 to 8 | 4 matches |
| 0.00 | 11 | 17 | 30 | 46 | 59 | 7 to 10 | 4 matches |
| -0.10 | 9 | 14 | 22 | 31 | 44 | 9 to 13 | 6 matches |

"Longest wait" is the most matches in a row after which nothing at all could be
built, in the middle of the careers. Those who watch bring in 7 % of the income
of a first season and 80 to 90 % once there are stands; the kiosk and the
advertisers bring a third of all income to a team that wins, and hardly
anything in its first seasons to one that loses. Whoever builds the stands
before anything else is not done sooner. `tools/ground_report.gd` plays such
careers in a few seconds:

```
godot --headless --path . --script res://tools/ground_report.gd -- 16 24 --better=0.15
```

A career can be written to JSON and read again at any point, also in the
middle of a matchday or of a summer. `CareerStore` keeps careers by name in
the `careers` folder of the game's user data, and passes over a file it cannot
read, which it never writes over. If two files hold a career of the same name,
a copy for example, the one with the shorter file name goes by it and the
other one by the name with a number after it. The length of a half and the
level of the computer are kept with the career; a file from before they were
is read with the usual ones. A career from before there were four divisions
cannot go on; its file is left alone, and the screen says how many there are.

A player is drawn as old as he is: `PlayerData.age` always follows
`CareerPlayer.age`, and from 30 on his hair turns grey. Nobody in a career looks
like anybody else. Whoever comes in a summer gets a face none of the others has
(`PlayerFace.tell_apart`), and those who are there keep theirs for as long as
the career lasts. A career from before there were faces is given them when it is
loaded.

## Playing a career

"Career" in the main menu lists the careers that are saved, the one played
last first, each with its team, its season and when it was saved, and beside
the list where the chosen one stands. A career is continued, deleted (the
game asks first) or begun: a name, one of thirty-two teams, how long a half
lasts and how well the computer plays. The last two can be changed at any
time. The teams are shown without divisions and ratings, as all of them start
equal, and the screen says that every career starts in the Third Division.

The teams you made take part as they do in a season, and the weakest teams of
the game make room for them. A team without a limit on its ratings is left
out, and the screen says so. If such a team stands in for one of the game,
the team of the game plays in its place. If you made more than thirty-two, the
weakest of them are left out, here and in a season, and both screens name
them.

A career is played from the same screen as a season, with the target of the
season below the table, its money at the end of the line with the names of the
sheets, and three sheets more:

- **Squad.** The six who start and the three on the bench: position, age,
  rating, matches and goals of the season and of the career, and how each
  changed last summer. Two players change places with the arrows beside them,
  or with X on a gamepad; only a goalkeeper gets into the goal. "Best six"
  lines up the strongest for the formation that is picked above them, and a
  line below it says how much better they are than the six who are lined up. A
  small pitch shows who plays where, and
  Enter on a player opens a page about him with all ten ratings, those of
  the body apart from those of the skill, and what each gained or lost.
- **Club.** The target and how it stands, what the team has won since the
  career began, and three lists: the top scorers of all seasons, the players
  with the most matches, and the seasons one by one. The length of a half and
  the level of the computer are changed here, from the next match on.
- **Ground.** The money, what the last match brought in, and a line for every
  part of the ground to pick how far it is to be built up, several parts and
  several steps at once if you like. A picture shows the ground as it would
  be. "Build" pays for all of it, and the next home match is played on it.
  The corner stands have a page of their own, where their shape, angular or
  round, is picked first: it holds for all four and stays. The lights and the
  scoreboard have one too, where the picture turns to night to show what the
  lamps are worth.

After the last matchday the summer follows, one step after another: the end of
the season with whether the target was met; how everybody developed, with what
each rating gained or lost and what kind of season he had; who stops, in your
team and in the others, and who has his place; the newcomers; and the offers of
other teams. A newcomer stands beside the player whose place he would take, and
an offered player beside the one the other team wants, rating by rating. From
the last step you can also ask a team for one of its players. "Go on" finishes
a step. What is still open then the career decides, and the newcomers' step
says beforehand what that will be; it can also be told to take nobody else.
"Finish the summer" does everything that is left at once and starts the next
season. As long as there is something left to decide, it says first what the
career will do and asks whether to go on.

The career is saved after every matchday, every change of the line-up, every
step and every decision, each career in a file of its own. The game can be
closed at any point and goes on there, also in the middle of the summer. As
in a season, a match on the pitch is not saved before it is over.

To the hub a career is a `CareerSession` (`ui/career_session.gd`), a
`SeasonSession` that adds sheets of its own (each a `HubSheet`), names the
target, and leads from the end of a season into the `SummerScreen`, which
shows one `SummerPage` for each step.

## Interface

Around the match there is a main menu, a screen to set up a quick match (the
two teams, who plays, how good the computer is, how long a half lasts and
whether somebody has to win) with a screen on which up to four people pick
their sides, the screens on which two machines host, join and agree on a
network match (see [Multiplayer](#multiplayer) for both), the screens of a
season, of a cup on its own (see
[Playing a season and a cup](#playing-a-season-and-a-cup)) and of a career
(see [Playing a career](#playing-a-career)), a pause menu in the match
(Escape, or Start on a gamepad), the result with its figures, the settings,
and the credits with the licences. Every screen can be used with the keyboard
alone, with a gamepad alone or with the mouse.

"Teams" in the main menu leads to the list of teams and the team editor (see
"Teams" above). What they are built from is there for other screens too:
`QuestionScreen` asks before something that cannot be undone, `TextField`
is a line of text that a gamepad can write as well (it opens the
`KeyboardScreen`), and `PadRepeat` makes a direction held on a gamepad
count again and again.

The quick match also asks where and when: at the home team's ground, at any
other or at one that is drawn, and at the time of day that is usual there,
by day, in the evening or at night. "Grounds" in the main menu lists the
grounds and opens the ground editor (`ui/ground_editor.gd`) on a new ground,
on one of the player's own or on a copy of one of the game's. The editor has
a line for every property of a ground and shows the place beside them as the
match draws it, from a camera that circles slowly, at any time of day;
"Random" makes another place in one press.

**Behind the menus** there is a live scene: a ground of the game, as the match
draws it, with players on it. The main menu shows somebody running at one of
the grounds, another one each time the game is started, the quick match the two
captains where they will meet, and the overview of a season or a career the
six who start, at home. A screen says what it would like to see with a
`StageShot` (`ui/stage_shot.gd`) in `scene_behind()`; the `MenuStage`
(`ui/menu_stage.gd`), of which `UiHost` has one for the whole run, builds it and
keeps what is there already. `UiBackdrop` draws the picture and lays a shade
over it: dark on one side or below, where the screen writes, or out of focus
and dark all over on the pages full of tables and lists. During a match there
is no scene. "Live scene behind the menus" in the settings turns it into a
picture that stands still, for machines that have enough to do.

The screens are built in code and live in `ui/`. They all look the way
`ui/ui_theme.gd` says: it holds the few colours of the game by name and
builds the theme (buttons, labels, panels, sliders, tabs and so on) from
them. The `UiHost` singleton lays that theme over the engine's own at the
start, so a control made anywhere in the game has it without asking. One
colour, the accent, is kept for what has the focus; in a season, a career and a
cup it comes from the shirts of the person's team. The two typefaces were drawn
for the game and are in [`art/fonts/`](art/fonts/README.md); a letter they do not
have comes from the font built into the engine. The logo and the icon are SVG
files in `art/`.

To add an entry to the main menu, add one line to `entries` in
`ui/main_menu.gd`: the text of the button, either the path of the scene it
leads to or a method to call, and a line that says what is behind it. The
smaller words along the bottom are `small_entries`.

```gdscript
var entries: Array[Array] = [
	["Career", Ui.CAREER, "From an empty lot to a full ground, as far as you get"],
	["Quick match", Ui.QUICK_MATCH, "Any two teams on any ground, for up to four people"],
	...
```

A new screen extends `UiScreen`, which gives it the scene behind it, the heading,
the row of buttons at the bottom, the way back with Escape or B, and the
focus. The small print beside the buttons is an ordinary sentence such as
"Enter or A: choose   ·   Escape or B: back"; `HintLine` draws it as keys, those
of the keyboard or of the gamepad, whichever was used last. A page that needs
more room than the window has is drawn a little smaller, so nothing is cut off
with the interface at its largest. `Ui.go(scene)` changes to another screen and
`Ui.play_match(setup)` starts a match and comes back with its result.

The settings are kept in `settings.cfg` in the game's user data by
`Ui.settings` (`ui/game_settings.gd`). Whoever needs a new setting declares
it there, and `SettingsScreen.set_tab("Sound", fill)` fills a tab of the
settings screen with lines for it. The "Display" tab holds full screen,
v-sync, the frame rate limit, the size of the interface and the live scene
behind the menus; the "Sound" tab
a volume for everything and one for each kind of sound. The "Controls" tab
(`ui/controls_tab.gd`) is filled in the same way, but what it shows and
changes is kept by the controls (`Ui.controls`, the game's `ControlScheme`)
and saved in `controls.json`, not in `settings.cfg`. See "Controls" above
for what is on it.

The interface asks for its sounds by name: `Ui.play(&"move")` is called
wherever one belongs, and `ui/ui_host.gd` plays the sound of the bank that
goes with it.

## Saved files

Everything the game keeps for somebody (the settings, the controls, teams,
grounds, the season and the careers) is written by `SavedFile`
(`data/saved_file.gd`). A file is first written as a draft beside the old one
(`season.json.new`) and read back. Then the old file steps aside
(`season.json.replaced`), the draft takes its place, and the old one is
deleted. If another program holds one of them, it is tried again for a moment.
Whenever the game ends in the middle of this, a whole copy is there, and
reading finds it. What a power failure does to a file that the system has not
put on the disk yet is out of the game's hands.

A file that is there but cannot be read is not written over. It is kept
beside the new one, as `season.damaged.json`, or with a number if there is one
already. `SavedFolder` (`data/saved_folder.gd`) looks after the folders of
teams and grounds: which file each of them came from, and which files were
left out and why.

## Multiplayer

### At one machine

Up to four people can play a match at one machine, in any split over the two
teams: two against two, three against one, two, three or four together
against the computer. On the quick-match screen "Who plays" still offers one
player, two players (one a team) and nobody. "Pick sides" opens a screen
with a line for each of the four players of the controls, on which each of
them takes the home team, the away team or does not play; "Who plays" then
stands on "Sides" and says the split, and the choice is kept for the next
visit. A player needs something to play with: players 1 and 2 have their
keys, players 3 and 4 need a gamepad (see "Controls"). A line without a
device cannot be chosen, and a player whose gamepad is pulled out is left
out of the match that is set up.

In the match every person has a colour of his own: yellow, cyan, pink and
white for players 1 to 4. A colour that looks like one of the two shirts of
that match, or like the colour of somebody else, gives way to a spare one
(`match/person_colours.gd`). The ring under the player he steers has that
colour and so has his panel with the stamina and power bars, which stands on
the side of his team. When two people share a team, the number of each
person also floats over his player. The list of controls (F1) shows the keys
and buttons of everybody who plays. A gamepad rumbles for its own person: at
a goal and at a foul for everybody who plays, and when a player is brought
down only for the person who steers him.

**Who steers whom.** Every person steers one outfield player of his team at
a time and no two people ever steer the same player. The goalkeeper stays
with the computer, and so does every outfield player nobody steers: the team
AI plays them as it always did, and leaves an opponent on the ball or a
loose ball to the person who can get there first, when one can.

- Whoever sits down gets the first player nobody steers in this order: left
  forward, right forward, the fifth man of the formation, right defender, left
  defender. If his team is
  about to take a restart and nobody steers its taker, he gets the taker.
- A pass to a player a team-mate steers stays with that team-mate: both keep
  their players.
- A pass to a player nobody steers goes to the person who passed, as it does
  with one person in a team.
- A player nobody steers who gets the ball, who takes a restart, or who is
  passed to by the goalkeeper or by another player of the computer, goes to
  the person whose own player is nearest to him. A person who has no player
  at that moment comes first; of two who are equally near, the one with the
  lower seat.
- The switch key gives a person the player who can reach the ball first
  among those nobody steers. It never takes a team-mate's player: when
  nobody else is free it does nothing.
- While his own team has the ball, the pass button of a person without it
  asks his player for a kick and does not switch, as with one person in a
  team; the switch key always switches.
- A restart is taken by the person who steers its taker, or by the one the
  taker went to by the rule above. If he does not take it within ten
  seconds, the computer does.
- When a player is sent off, his person gets the player who can reach the
  ball first among those nobody steers. If there is none, he sits out until
  a team-mate leaves the match and takes that team-mate's player.
- F2 still lets the first person of the away team join or leave during the
  match. He plays with the controls of player 2, or with the first set
  nobody holds; if all four are taken, F2 does nothing. If that set has
  neither keys nor a gamepad that is plugged in, he stays out and the screen
  says why.

In the code a team has four seats. Seat 0 is the person there has always
been: `MatchSim.set_human(team, enabled)`, `human_team` and `human_player`
mean what they meant, and a match with one person a team plays tick for tick
as before (`tests/test_multiplayer.gd` holds fingerprints of such matches
recorded before the change). The other seats are reached with
`set_person(team, seat, enabled)`, `has_person`, `person_player`, `seat_of`
and `switch_player(team, seat)`. `MatchSetup.controls` still names the first
person of each team; `more_controls` names the others, and `people(team)`
and `set_people(team, prefixes)` read and write both.

What nobody has tried: all of this was tested with scripts that press the
keys, and looked at in pictures of matches of four. No gamepad was attached
and no four people sat in front of it, so how the rules feel, whether the
colours are told apart in the heat of a match and whether the rumble reaches
the right hands is still to be found out.

### Over the network

Two machines can play one match, against each other or together against the
computer. "Network match" in the main menu leads there. It needs two
machines that can reach each other: both in the same network, or the host
with its port forwarded to it. There is no server, no account and no
matchmaking, nothing is sent to anybody but the other machine, and nobody is
asked for a name.

**To host and to join.** One person hosts: he leaves the port as it is
(27270, UDP) or types another one and chooses "Host a match". The next
screen shows the port and the addresses of his machine in his network, and
waits. The other person types one of those addresses and the port and
chooses "Join a match"; the game remembers both for the next time
(`network/address` and `network/port` in the settings). Somebody outside the
host's network needs the address of the host's router instead, and that
router has to forward the port to the host's machine. The first time a
machine hosts, its firewall may ask whether the game may accept connections;
without a yes nobody gets through.

Then both see the match that is being agreed. The host picks the two teams,
the ground, which of them he plays, whether the other side plays against him
or with him, how well the computer plays if they play together, how long a
half is and whether somebody has to win; the other side sees every change.
The screen also says how long a packet takes there and back and after how
many milliseconds a key takes effect. When both have chosen "Ready" the
match starts on both machines; if the host changes something, both are asked
again. One person plays at each machine, with the controls of player 1. When
they share a team the host has its first seat, and the rules of "Who steers
whom" above hold as they do at one machine. Teams and grounds somebody made
himself can be played: the host sends the six who play of each team, their
formation and the looks of the ground.

**How it works.** Both machines run the same simulation and send each other
only what their people hold down: three bytes for each person and tick. A
tick is played when the commands of both machines for it are there. To have
them there in time, what is pressed now is sent for a tick a little ahead:
half the time a packet takes there and back, which the screen before the
match measures, and two ticks on top, at least two ticks and at most
fifteen. That delay is fixed for the match and is the same for everything a
person does, his own player included: nothing is guessed ahead and taken
back. Every packet repeats the commands the other side has not confirmed
yet, so a lost packet costs nothing. If the commands of the other side are
late the match waits for them, and says "Waiting for the other side" after
three quarters of a second.

What that delay comes to was measured with `tools/net_duel.gd`, with both
copies of the game on one machine and the line made slower on purpose:

| Line | A packet there and back | A key takes effect after | Frames waited |
|---|---|---|---|
| Both copies on one machine | 1 frame, 17 ms | 3 ticks, 50 ms | 1 to 6 of 4000 to 6500 |
| 33 ms each way | 5 frames, 83 ms | 5 ticks, 83 ms | 4 to 6 of 4700 to 5100 |
| 100 ms each way | 13 frames, 217 ms | 9 ticks, 150 ms | 8 to 13 of 4600 to 5900 |

These are figures and not impressions: nobody has played it yet. What they
let expect is this. At 30 ms each way a key answers a twelfth of a second
late, about what a television without a game mode adds: the run should feel
a little heavier, and passes and shots, which are charged and let go, hardly
different. At 100 ms each way it is about a seventh of a second: turns, tackles
and the change of player come visibly late, and a tackle has to be asked for
earlier. The match itself stays smooth in both cases, because it waits for
almost no frame.

**Pause, leaving and what can go wrong.** Escape, or Start on a gamepad,
opens the pause menu at the machine where it is pressed, and the match
stands still on both until neither holds it; the other side reads "The other
side has paused the match." A network match cannot be started again, nobody
joins or leaves a team on the way, and its result does not count for a
competition. Whoever leaves ends the match for both. There is no way back
into a match that broke off. What can go wrong is said in plain words:

- "Nobody answers at that address and port." after ten seconds without an
  answer, and for a name no machine has.
- "Refused: the host is already playing with somebody else." for a second
  machine that joins the same host.
- "The other side runs another version of the game." if the two do not have
  the same version (`config/version` in `project.godot`) and the same
  `NetSession.PROTOCOL`.
- "The connection could not be opened. The port may be in use."
- "The other side has left the match." and, after ten seconds without a
  word from it, "The other side cannot be reached any more."
- "The other side sent something this game cannot use."
- "The two sides no longer agree on the match, so it cannot go on."

The last one is what keeps two machines from playing two different matches
without knowing. Twice a second and at the final whistle each machine sends
a checksum of its whole match (`net/net_checksum.gd`); if the two differ for
the same tick, the match stops on both.

**The other side is not trusted.** Every packet is checked for its length
and for the sense of every field before anything is done with it, and
dropped if it does not pass. The match the host proposes arrives as text of
at most 12000 bytes and is taken apart field by field (`NetOffer.from_bytes`)
and checked with `TeamData.problem()`; one that cannot be played, or has a
name with line breaks or the like in it, ends the session. Nothing that
arrives is run, loaded as a resource or written to a file. No more than 200
packets are read in one frame, and a side that goes on sending more is cut
off. A side that sends nothing of use is given up after ten seconds, and a
restart it does not take is taken by the computer after ten, so nothing it
sends or keeps back holds the match for ever. A pause does, for as long as
the other side wants it: whoever is tired of waiting opens the pause menu and
leaves. The tests feed a session cut, flipped and random packets at every
stage.

**In the code.** Everything is in `net/`, as plain classes where it does not
have to be a screen. `NetSession` is one end of the session: it greets the
other side, carries the agreement, hands out the commands of each tick and
compares the checksums. `NetOffer` is the match two machines agree on,
`NetPlay` the simulation of one machine driven by its session, `NetChecksum`
the fingerprint of a match. A session talks over a `NetTransport`:
`EnetTransport` is the real one (the ENet that comes with the engine),
`MemoryTransport` joins two sessions inside one program and `LaggyTransport`
makes any of them a bad line that delays, reorders, repeats and loses
packets. The screens are `NetMenuScreen` (host or join), `NetLobbyScreen`
(the match being agreed) and `NetMatchScene`, the match scene with the
session in place of the clock, with `NetMatchLayer` for the pause and the
messages. `HumanInput.read()` packs what a person holds down into a number
and `apply_state()` steers with one, so that a match at one machine and a
network match read the keys the same way.

`tests/test_net.gd` plays whole matches between two sessions without a
network, over a line that delays, reorders, repeats and drops, and compares
both ends tick for tick with one simulation fed the same commands;
`tests/test_net_screens.gd` goes through the screens. `tools/net_duel.gd`
tries the real thing: it hosts a match on 127.0.0.1, starts a second copy of
the game that joins, lets a script press the keys in both, and compares what
the two say at the end. It takes two processes and a minute or two, so it is
not one of the tests:

```
godot --headless --path . --script res://tools/net_duel.gd -- --seconds=25
```

It prints a line of figures for each copy (score, ticks, checksum, the delay
and how many frames were waited) and ends with 0 if both played the same
match. `--lag=6` holds every packet back for six frames each way, and with
`--winner` a match that is level goes on into extra time and penalties.

**Limits, and what nobody has tried.**

- Two machines have to work out the same match to the last bit, whatever
  their system. Plain arithmetic is the same everywhere, but sine, exponential
  and their like come from the operating system and are not, so the
  simulation works those out itself (`sim/same_math.gd`). The tests compare
  whole matches with recorded ones on Windows, on Linux and on a Mac with an
  Apple processor, and get the same on all three. Nobody has yet played a
  network match between two of them. Should they part ways all the same, the
  checksums notice within half a second and the match stops with the message
  above.
- Nobody has played it over a real network, at two machines, or with people
  at the keys: the figures above come from one machine and a script. Whether
  a firewall or a router lets the port through was not tried either, nor an
  address with colons (IPv6).
- One person plays at each machine. The session and `NetPlay` take up to
  four at each, and the tests play three at two machines, but the screens do
  not offer it.
- There is no reconnecting, no watching, and no second match without
  hosting and joining again: the result screen does not offer "Play again"
  after a network match.
- The host's choices are the whole agreement: there is no chat and nothing
  to say but "Ready".

## Layout

| Path | Contents |
|---|---|
| `sim/` | The match simulation: ball, pitch, players, rules, referee, team AI. Plain classes without nodes |
| `audio/` | The sounds, each made in code, and the volume of the audio buses |
| `data/` | Teams, players, grounds, what is decided before a match and what is left of it afterwards, and how files are saved |
| `game/` | What outlives a scene: the teams, the grounds and the match to play next |
| `competition/` | Leagues, cups, a season of both, and quick results for matches nobody plays |
| `career/` | One team over many seasons: ages, development, newcomers, swaps, targets, and saved careers |
| `ui/` | The interface around the match: theme, menus, quick match and the sides of up to four people, season, cup, teams, grounds, pause, result, settings, credits |
| `art/` | The logo and the icon, as SVG, the typefaces, the textures and the models |
| `match/` | The match scene: drawing, camera, heads-up display, reading the controls, the colours of the people who play |
| `match/scenery/` | What stands around a ground: one script for each kind of surroundings, and the landmarks |
| `match/shaders/` | Shaders for the turf, wire, ground, scenery and soft shadows |
| `input/` | The controls: devices, keys and buttons of each player, their defaults, and saving them |
| `net/` | A match of two machines: the session, what the two agree on, the ways to the other machine, and its screens and match scene |
| `tests/` | Headless tests and their runner |
| `tools/` | Scripts for development, such as the balance report and the network duel |

## How it is built

- **Simulation and display are separate.** Everything under `sim/` is plain
  `RefCounted` code that knows nothing about nodes, rendering or input
  devices. The scene under `match/` reads its state and draws it.
- **Fixed steps.** The simulation advances 60 times per second, whatever the
  frame rate. The display interpolates between two steps.
- **Reproducible.** A match takes a seed and uses only its own random number
  generator. The same seed and the same commands give the same match, which
  the tests and the network match rely on, on every system: the few functions
  that operating systems work out differently are made of plain arithmetic in
  `sim/same_math.gd`.
- **Units and axes.** Metres, seconds, kilograms. `x` runs along the pitch
  (goal lines at ±20), `z` across it (touchlines at ±10), `y` is up.
- **Art is made by scripts.** Meshes and textures come from code, in the game
  or in Blender; see the next section.

## How it looks

Players, stands, balls and every place around the pitch were made in Blender
and come from files, with materials and baked light. Only a few simple shapes
are put together in the game: the chain-link of the cage, the masts of its
floodlights and the strip of ground it stands on, by `MeshBuilder`.

- **Figures** (`player_mesh.gd`, `player_view.gd`). Each player is three
  meshes, body, head and hair, on one skeleton. They are sculpted by the
  scripts in [`blender/players`](../blender/players), which let shirt and
  shorts fall onto the body as cloth, and lie in
  `art/models/players`. Kit, skin and hair colours and the number on the
  shirt come from the shaders `match/shaders/player*.gdshader`. A pose is
  made of thirteen bones (`player_pose.gd`); more of them sit in the joints,
  turn half as far and keep them round. There are no recorded animations:
  every frame the view works out a pose from what the player in the simulation
  is doing. Legs are placed by where the feet have to be, so a foot on the
  ground stays where it is while the body moves over it and rolls off over its
  toes. How many steps he takes, how long a foot is on the ground and how far
  the knee gives way are tables of what is measured on people who walk, run and
  sprint. No joint turns further or faster than a human one: a pose that is
  wanted is followed at the speed of a trunk, an arm or a knee. Shoulders come
  up with the arms. He leans into turns and against his speed when he brakes,
  stands on one leg more than on the other, and keeps his eyes on the ball.
  `tests/test_moves.gd` holds him to all that.
- **Faces** (`player_face.gd`, `face_maker.gd`). No two players have the same
  face. There is one head in the files, and with it fifty shapes that bend it:
  a longer nose, a wider jaw, deeper eyes (`blender/players/traits.py`).
  `PlayerFace` works out from a player's look and age how strong each trait of
  his is, together with the colour of skin, hair and eyes, brows, freckles and
  beard. The same look always gives the same face. `FaceMaker` bends the head
  and the hair to it, on several threads at once and in some thousandths of a
  second a head. `PlayerFace.difference` says how far apart two faces are, and
  `PlayerFace.tell_apart` gives new ones to players who look too much alike.
  With the years come lines, and from thirty on hair, brows and beard turn
  grey.
- **Movements** (`player_moves.gd`). Everything that is not running is a
  handful of key poses written down as angles, with a smooth curve through
  them: shot, pass, header, challenge, push, pull, slide, three ways to fall
  and to get up again, dive, throw, celebrations, disappointment, and what the
  referee shows. Events of the match start them (`match_scene.gd`); slides,
  dives and falls follow the timers of the simulation. A player falls the way
  he was knocked, a goalkeeper's hands go for the ball itself, and a kick on
  the run takes the leg that is in the air.
  `tools/show_players.gd --what=film_kick,film_fall,…` takes pictures of a
  movement step by step.
- **Referee** (`referee_view.gd`). He decides nothing, that is up to the
  simulation. He follows the ball along the far touchline, whistles, points,
  lets play go on, and comes onto the pitch to show a card, which the camera
  watches from closer by. `walk_off.gd` is the way out of whoever saw a red
  one.
- **Pitch and cage** (`pitch_view.gd`). The turf is one plane; its stripes,
  wear and lines are drawn by a shader from the dimensions in `Pitch`, so
  lines stay sharp at any distance. Goals and fence are built from the same
  dimensions as their colliders. Nets and chain-link are flat panels with a
  grid drawn by a shader. The fence on the camera's side is cut down to its
  kerb.
- **Surroundings** (`stadium_view.gd` and `scenery/`). Thirteen kinds of
  places, from the harbour to the rooftop, and the landmarks that can stand on
  their skyline. Each has a folder of scripts in [`blender/`](../blender) that
  models it, computes its light and writes what lies in the folder of the same
  name in `art/models`; the README there says how. All of them build on the
  kit, the materials and the trees of [`blender/harbour`](../blender/harbour).

  `baked_place.gd` puts such a place up: a few large meshes with a light map
  for the day, the evening and the night, copies of trees, cars, benches, grass
  and flowers, and water, under which everything it reflects stands a second
  time upside down. The sun and its shadows are computed in the game, so that
  players and surroundings are lit alike; at night the lamps of a place are
  baked, and nothing around the pitch casts shadows. Rain and snow know from
  the light of the day what lies under a roof. Nothing tall stands between the
  camera and the pitch.
- **Stands** (`stands_view.gd`). Benches, a stand with one to three tiers on
  each side and in each corner, a kiosk and advertising boards at an empty lot
  that is built up.
  The parts are modelled by the scripts in [`blender/stands`](../blender/stands)
  and lie in `art/models/stands`; where they go says `data/seating.gd`, which
  `plan.py` repeats. One shader draws all their materials, so that a stand is
  one mesh, one more for its seats, and one surface for glass and the shade on
  the ground. During a match the upper tier of the south stand is hidden: the
  camera looks over what is left. A corner is put together from two arms and a
  wedge, which is there twice, angular and round. Where it goes on in the look
  of the stand beside it, that one has no end. The teams come in through the
  corner in the north-west; the kiosk and its yard are behind it. A complete
  ground has about 307 000 triangles in at most 37 draw calls.
- **Floodlights** (`floodlights_view.gd`). The masts at the corners of a lot:
  old telegraph poles, then galvanised ones, then lattice masts, made by the
  scripts in [`blender/lights`](../blender/lights). All of them are one mesh in
  the materials of the stands. The glow around the lamps is a second mesh of
  sheets that turn to the camera; their light is made by `match_lighting.gd`.
- **Light** (`match_lighting.gd`). One sun, or at night the floodlights, is
  the only light that casts shadows. At an empty lot every mast is a light of
  its own, and each throws a shadow at night, but not in the
  Compatibility renderer that Godot falls back to on old graphics cards, where
  the moon does it for them. Ball and players also have a soft spot
  on the ground under them, which shows how high the ball is.
- **Weather** (`weather_view.gd`, `match/shaders/weather.gdshaderinc`). How wet
  it is and how much snow lies are two numbers that every shader of the pitch,
  the stands and the surroundings can read; a third says how much of the light
  comes from the clouded sky. `WeatherView` sets them for a match and sets them
  back when it ends, so there is one of each material, and menus and previews
  stay dry. Rain makes floors dark and glossy and stands in their hollows; it
  makes shirts and hair darker, and skin shine. Snow
  lies on what faces the sky, and on the pitch it is trodden down and swept off
  the lines. What falls is moved by its shader around the camera, without any
  particles to keep track of, and leaves out what is under a roof. The skies with
  clouds come from `tools/paint_clouds.gd`. In snow the ball is orange.
- **Camera** (`camera_rig.gd`). From the side, as on television. It follows
  the ball with a delay, looks a little ahead of it, and draws back when the
  ball is fast or high.
- **Coming in** (`match_entrance.gd`, `ground_tour.gd`). At a lot, and at
  every ground built on one, a match begins outside: the camera comes over
  the garages, passes the kiosk, falls in behind the two teams and goes out
  onto the pitch with them, through the tunnel under the north-west corner or,
  as long as there is none, along the path and through a gate in the fence.
  After that it stops at what is new at the ground. It takes 13 seconds, and
  any key goes straight to the match. Matches over the network begin without
  it.

A frame of the match takes about 60 draw calls and, depending on the ground,
70 000 to 140 000 triangles.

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

GitHub runs the same commands on Linux, Windows and macOS for every pull
request and every push to `master`, and then starts the game for ten seconds
without a window. See
[`.github/workflows/tests.yml`](../.github/workflows/tests.yml).

## Licence

The code is licensed under the GNU General Public License, version 2 or (at
your option) any later version — see [LICENSE](../LICENSE). Every source file
states this in its first line.

Everything else that was made for the game is licensed under CC BY-SA 4.0 —
see [LICENSE-ASSETS.md](../LICENSE-ASSETS.md). Folders of assets list their
files in a `README.md`.

`tests/test_licences.gd` checks both, and that no fonts but the two of the
game, no archives, built libraries or add-ons have found their way into the
project.
