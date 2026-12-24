# Notice

## Origin

Bolzplatz 27 is a fork of **Bolzplatz 2006** (also released as *Slam Soccer
2006* and *Coup de Foot 2006*).

- Original work: Copyright © 2006 by Xenoage Software, www.xenoage.com
- Upstream repository: https://github.com/Xenoage/Bolzplatz2006
- Original credits: [game/doc/en/credits.html](game/doc/en/credits.html)
  (also available in German and French)
- Original licence notice: [game/license.txt](game/license.txt)

Bolzplatz 27 is an independent community project. It is not affiliated with
or endorsed by Xenoage Software.

## Licences

| Part | Licence |
|---|---|
| Program code | GNU GPL, version 2 or later — [LICENSE](LICENSE) |
| Original game data | CC BY-NC-SA 2.5 — [LICENSE-ASSETS.md](LICENSE-ASSETS.md) |
| Third-party libraries | Their own licences — [game/license.txt](game/license.txt) |

Copyright notices in the original files are preserved.

## Changes made in this fork

This section records how this fork differs from the upstream repository, as
required by section 2(a) of the GNU GPL version 2. The complete history is
in the git log.

### 2026-12-24 — Phase 0 legal cleanup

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
- `game/data/images/ads/`

**Removed: website.** `website/` contained the archived PHP site and
user-contributed mod archives without documented licences.

**Removed: irrKlang binding.** `game/lib/jirrklang/irrklang.jar` binds to
irrKlang, which is closed-source and free for non-commercial use only. The
game sources do not use it.

**Removed: bitmap fonts.** `game/data/fonts/` held bitmap atlases rendered
from "Java Jive Regular", a commercial typeface that may not be
redistributed. The original game cannot draw text until a replacement atlas
made from an openly licensed font is added.

**Modified:**

- `game/build.xml` — removed the `StadiumEditor` and `TeamEditor` targets.
- `game/.classpath` — removed the `irrklang.jar` entry.
- `game/data/gui/{de,en,fr}/mainmenu.xml` — removed the screen advertising
  the Gold Edition; the Exit button now quits directly.
- `README.md` — rewritten for Bolzplatz 27.

**Added:** `LICENSE`, `LICENSE-ASSETS.md`, `NOTICE.md`.

All removed material remains available in the upstream repository.
