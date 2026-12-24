# Notice

## Origin

Bolzplatz 27 is a fork of **Bolzplatz 2006** (also released as *Slam Soccer
2006* and *Coup de Foot 2006*).

- Original work: Copyright © 2006 by Xenoage Software, www.xenoage.com
- Upstream repository: https://github.com/Xenoage/Bolzplatz2006
- Original credits: [CREDITS.md](CREDITS.md)
- Original licence notice: [game/license.txt](game/license.txt)

Bolzplatz 27 is an independent community project. It is not affiliated with
or endorsed by Xenoage Software.

## Licences

| Part | Licence |
|---|---|
| Program code | GNU GPL, version 2 or later — [LICENSE](LICENSE) |
| Third-party libraries | Their own licences — [game/license.txt](game/license.txt) |

The original game data (models, images, sounds, music, texts) is licensed
under Creative Commons Attribution-NonCommercial-ShareAlike 2.5. It is not
included in this repository; it remains available upstream.

Copyright notices in the original files are preserved.

## Changes made in this fork

This section records how this fork differs from the upstream repository, as
required by section 2(a) of the GNU GPL version 2. The complete history is
in the git log.

### 2026-12-24 — Gold Edition, website, irrKlang, fonts

**Removed: Gold Edition.** The Gold Edition add-on is not part of
Bolzplatz 27. Upstream, its source headers state that it was released under
the GPL in 2021, while `game/license-gold.txt` still forbade redistribution.

- `game/src/com/xenoage/bp2k6/tools/teameditor/`
- `game/src/com/xenoage/bp2k6/tools/stadiumeditor/`
- `game/src/com/xenoage/bp2k6/tools/languagecreator/`
- `game/src/com/xenoage/bp2k6/tools/gamefontcreator/`
- `game/license-gold.txt`, `game/gold.jardesc`, `game/tools/`
- `game/StadiumEditor.launch`, `game/TeamEditor.launch`,
  `game/stadioneditor.bat`, `game/stadiumeditor-jre.bat`,
  `game/teameditor.bat`, `game/teameditor.sh`
- `game/starter/exe/stadioneditor/`, `game/starter/exe/teameditor/`
- `downloads/` (Gold Edition installers and archives)
- the Gold Edition Inno Setup scripts and Linux setup folder under
  `tools/setup/`
- `game/data/images/ads/` and the main-menu screen that advertised the Gold
  Edition

**Removed: website.** `website/` contained the archived PHP site and
user-contributed mod archives without documented licences.

**Removed: irrKlang binding.** `game/lib/jirrklang/irrklang.jar` binds to
irrKlang, which is closed-source and free for non-commercial use only. The
game sources do not use it.

**Removed: bitmap fonts.** `game/data/fonts/` held bitmap atlases rendered
from "Java Jive Regular", a commercial typeface that may not be
redistributed.

**Modified:**

- `game/build.xml` — removed the `StadiumEditor` and `TeamEditor` targets.
- `game/.classpath` — removed the `irrklang.jar` entry.
- `README.md` — rewritten for Bolzplatz 27.

**Added:** `LICENSE`, `NOTICE.md`.

### 2026-12-24 — Original game data

Bolzplatz 27 will use newly created content only, so the original assets are
no longer kept in this fork.

**Removed:**

- `game/data/` — models, textures, images, sounds, music, commentary, teams,
  stadiums, GUI definitions, language files and configuration
- `game/doc/`, `game/anleitung.html` — the manual and credits pages
- the launcher icons under `game/starter/exe/`
- `LICENSE-ASSETS.md` — the licence notice for the removed data

Besides the non-commercial licence, this data carried further concerns: the
team rosters, club names and crests are parodies of real players and clubs,
and several images contain lettering in the Java Jive typeface.

**Added:** `CREDITS.md`, a transcription of the original credits page.

**Consequences:** the original game can no longer be built or run from this
fork. The Java sources stay as a reference for game rules and AI.

All removed material remains available in the upstream repository.
