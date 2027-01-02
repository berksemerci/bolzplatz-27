# Changelog

What changed in each version of Bolzplatz 27. The newest version is at the
top. The notes of a release on GitHub are the section of its version.

## 0.1.0 — not released yet

The first version of the new game: six-a-side street football in a cage,
written from scratch on Godot 4. Nothing of the 2006 game is in it, neither
code nor data.

### The match

- A match simulation of its own in fixed steps of a sixtieth of a second:
  ball physics with spin, bounces and a fence that plays along, players with
  momentum, stamina and ten ratings, passes, shots with aim and power,
  tackles, slides, a goalkeeper who dives, catches, parries and throws.
- Rules and a referee: kick-off, kick-ins, corners, goal kicks, free kicks
  with a wall, penalties, advantage, two halves, and for a match that somebody
  has to win extra time and a penalty shoot-out.
- Slides, trips, pushes and pulled shirts are fouls. How hard they were and
  what they spoiled decides on a yellow or a red card, which a referee on the
  pitch shows. Whoever sees a red one walks off, and a team with three players
  sent off forfeits the match.
- Headers, and corners that come in high.
- Rain and snow. A season begins and ends in fine weather, with rain and snow
  in between, by day and at night. The ball skids on wet turf, sticks in wet
  earth and runs slowly through snow, and the players find less hold.
- Movements of the players for everything they do: running, braking and
  turning, shots, passes, headers, challenges, falls to every side, getting
  up, dives to the ball, joy and disappointment.
- Players built like people, in shirts and shorts that fall like cloth, and
  each with a face of his own: no two look alike.
- Six in a team, a goalkeeper and five in front of him, and three formations to
  pick from before a match: 2-1-2, 3-2 and 2-3.
- A computer opponent that plays as a team, at five levels, and plays both
  teams if nobody takes part.
- Up to four people on one machine, together or against each other, on the
  keyboard or on gamepads, and a match against somebody on another machine in
  the same network or at an address. A match comes out the same on Windows,
  Linux and macOS, which the tests check.
- Every key and button of a match can be changed.

### Around the match

- Thirty-two invented teams with nine players each, their own kits, ratings and
  formations.
- A season of four divisions and a cup, with a calendar, tables, scorers and
  quick results for the matches nobody plays, and a cup of its own for four,
  eight or sixteen teams.
- A career: one team over as many seasons as you like, from the Third
  Division up, with newcomers, swaps with other teams, and a target for every
  season.
- Players who age. They get better up to 28, hold until 32 and then lose pace,
  strength and spring while their skill still grows. Their hair turns grey from
  30 on. Everybody plays his last season at 35, and a youngster of 18 from the
  club's own youth has his place. Those of a good season learn faster than those
  of a poor one. The better a division, the older the players in it.
- A ground of your own in the career. It begins as an empty lot with rubbish
  bins for goals on bare earth. Matches bring in money, more for those who
  win, and money builds it up in sixty small steps: goals and nets, surface,
  lines, boards and fence, benches, stands of up to three tiers on every side
  and in every corner, floodlights and a scoreboard.
- A good name brings a kiosk and advertisers to that ground, and a bad one
  takes them away again. They cannot be bought.
- With floodlights the matches at home are played in the evening and at night
  as well.
- A team editor for names, kits, players and their ratings, with a budget
  that keeps a team of one's own as good as the best team of the game.
- Thirty-four grounds, one for every team and two for everybody, and an editor
  to build others.
- A main menu, a quick match, a pause menu, the result with its figures,
  settings for display, sound and controls, and the credits with all
  licences. All of it works with the keyboard, a gamepad or the mouse alone.
- Menus in front of a live scene: the grounds of the game with the players who
  are about to play there, in the colours of your team during a career.
- Everything people save is written so that a good copy is there at every
  moment. A file that cannot be read is named and kept.

### Look and sound

- Players, pitch, cage and thirteen kinds of places around it, from a harbour
  to a rooftop, by day, in the evening and at night under floodlights. All of
  it is modelled in Blender, by scripts that are part of the source.
- Spectators who sit, stand, cheer and greet the teams, and before a match in
  a career the way into the ground, through the tunnel with both teams.
- A scoreboard at the ground that shows how the match stands.
- Every sound is made in code as well: ball, players, whistle, the people
  around the pitch, the town.
- A logo and an icon, and two typefaces drawn for the game.

### Packages

- Windows, Linux and macOS, built by a workflow from the source.
