# Building Bolzplatz 27

The game is exported from the Godot project in `godot/` with Godot 4.8.
`godot/export_presets.cfg` holds one preset for each platform:

| Preset | Platform | What the export writes |
|---|---|---|
| `Windows Desktop` | Windows, x86_64 | `build/windows/Bolzplatz27.exe` and `Bolzplatz27.pck` |
| `Linux` | Linux, x86_64 | `build/linux/Bolzplatz27.x86_64` and `Bolzplatz27.pck` |
| `macOS` | macOS, Intel and Apple silicon | `build/macos/Bolzplatz27.zip`, which holds `Bolzplatz 27.app` |
| `Web` | Browsers | `build/web/index.html` and the files it loads |

All four leave out the tests and tools (`tests/*`, `tools/*`). The `.pck`
file holds the game and has to stay next to the program.

## On your own machine

You need:

- **Godot 4.8**, the standard build, as for running the game.
- **The export templates of Godot 4.8.** In the editor, *Editor > Manage
  Export Templates...* downloads and installs them. By hand, download
  `Godot_v4.8-stable_export_templates.tpz` (1.3 GB) from the
  [Godot 4.8 release](https://github.com/godotengine/godot/releases/tag/4.8-stable).
  It is a zip archive. Put the files of its `templates` folder into:

  | System | Folder |
  |---|---|
  | Windows | `%APPDATA%\Godot\export_templates\4.8.stable\` |
  | Linux | `~/.local/share/godot/export_templates/4.8.stable/` |
  | macOS | `~/Library/Application Support/Godot/export_templates/4.8.stable/` |

  A preset needs one file only: `windows_release_x86_64.exe`,
  `linux_release.x86_64`, `macos.zip` or `web_nothreads_release.zip`.

Any of the three systems can export for all four platforms. In the
repository root, create the folder and name the preset:

```
mkdir -p build/linux
godot --headless --path godot --export-release "Linux"
```

and likewise:

```
mkdir -p build/windows build/macos build/web
godot --headless --path godot --export-release "Windows Desktop"
godot --headless --path godot --export-release "macOS"
godot --headless --path godot --export-release "Web"
```

- Godot does not create the folder. Without it the export fails.
- `build/` is ignored by git.
- To export somewhere else, add a path after the name of the preset. It is
  absolute or relative to `godot/`, and it ends with the file name, for
  example `/tmp/game/Bolzplatz27.x86_64`. For macOS the file name ends with
  `.zip`; a `.dmg` can only be made on a Mac. Do not export into `godot/`:
  Godot would take the build for a part of the project.
- In the editor the same presets are under *Project > Export...*.

To try the Web build, serve the folder with any web server and open it in a
browser, for example:

```
python3 -m http.server --directory build/web
```

and then `http://localhost:8000`.

## What the workflow builds

[`.github/workflows/build.yml`](../.github/workflows/build.yml) exports all
four platforms on every pull request, on every push to `master`, and when it
is started by hand (*Actions > Build > Run workflow*). Each platform is a job
on a Linux runner. It downloads Godot and the export templates, checks both
against the SHA-512 sums of the Godot release, exports with the commands
above and checks that the files are there. The Linux build is also started
without a window for ten seconds of a match and must not log an error.

Each job uploads one file. They are listed under *Artifacts* at the bottom of
the summary page of a run, for 14 days, and can be downloaded by anyone who
is signed in to GitHub:

| Artifact | Contents |
|---|---|
| `bolzplatz-27-<version>-windows.zip` | `Bolzplatz27.exe` and `Bolzplatz27.pck` |
| `bolzplatz-27-<version>-linux.tar.gz` | A folder with `Bolzplatz27.x86_64` and `Bolzplatz27.pck` |
| `bolzplatz-27-<version>-macos.zip` | `Bolzplatz 27.app` |
| `bolzplatz-27-<version>-web.zip` | `index.html` and the files it loads, ready to unpack on a web server |

`<version>` is `config/version` in `godot/project.godot`. The same number is
written into the Windows program and the macOS application.

A new version of Godot needs `GODOT_VERSION` and the checksums changed in
`build.yml` and in `tests.yml`.

## Known limits

- **These are test builds, not releases.** Nothing is signed with a
  certificate, and the workflow publishes nothing.
- **Windows.** The program is not signed. Windows SmartScreen stops a
  downloaded copy with "Windows protected your PC"; *More info > Run anyway*
  starts it.
- **macOS.** The application carries an ad-hoc signature. Godot makes it
  itself, without a certificate; a Mac with Apple silicon starts no program
  that has no signature at all. It is not signed by a registered developer
  and not notarised, so Gatekeeper refuses to open a downloaded copy. Open it
  once with *System Settings > Privacy & Security > Open Anyway*; on older
  versions of macOS, right-click the application and choose *Open*. In a
  terminal, `xattr -dr com.apple.quarantine "Bolzplatz 27.app"` has the same
  effect.
- **Web.** The build does not use threads, so it runs on a plain static host
  that sends no cross-origin isolation headers. It needs a browser with
  WebAssembly and WebGL 2, and it has to come from a web server: opening
  `index.html` from the disk does not work. On the Web Godot draws with its
  Compatibility renderer instead of the Forward+ renderer of the desktop
  builds, so the picture can differ.
- **Only the Linux build is started by the workflow.** The Windows, macOS and
  Web builds are checked for their files, not run.
- **Processors.** The Windows and Linux builds are for x86_64 only.
