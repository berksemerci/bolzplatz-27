#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Prints the notes of a release: the section of CHANGELOG.md for one version,
# and a few lines about the packages.
#
#   packaging/release-notes.sh VERSION
#
# The section starts at the heading "## VERSION" (anything may follow the
# version on that line) and ends before the next heading of that level.
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 VERSION" >&2
  exit 2
fi

version="$1"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

section="$(awk -v version="${version}" '
  /^## / { inside = ($2 == version); next }
  inside { print }
' "${root}/CHANGELOG.md")"

if [[ -z "${section//[[:space:]]/}" ]]; then
  echo "CHANGELOG.md has no section \"## ${version}\", or it is empty." >&2
  exit 1
fi

# Without the empty lines at its start and end.
printf '%s\n' "${section}" | sed -e '/./,$!d' | sed -e ':a' -e '/^\n*$/{$d;N;ba' -e '}'

cat <<NOTES

## The packages

| File | For |
|---|---|
| \`bolzplatz-27-${version}-windows.zip\` | Windows, x86_64 |
| \`bolzplatz-27-${version}-linux.tar.gz\` | Linux, x86_64 |
| \`bolzplatz-27-${version}-macos.zip\` | macOS, Intel and Apple silicon |
| \`bolzplatz-27-${version}-web.zip\` | A web server: the game in the browser |

Nothing is signed with a certificate, so Windows and macOS ask before they
start the game the first time. \`README.txt\` in each package says what to do,
and [docs/building.md](https://github.com/berksemerci/bolzplatz-27/blob/v${version}/docs/building.md)
has the details. \`SHA256SUMS.txt\` holds the checksums of the four files.

The source code of this version is attached below. The game is free software
under the GNU GPL, version 2 or later; its artwork is under CC BY-SA 4.0.
NOTES
