#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Puts what has to go along with every copy of the game into a folder: a
# README.txt, and under licences/ the licences of the program and of the
# artwork, the notices about its origin, and the notices of the engine.
#
#   packaging/add-notices.sh FOLDER VERSION COMMIT NOTICES
#
# FOLDER   where to put the files; it is created if it is not there
# VERSION  the version of the game, as in godot/project.godot
# COMMIT   the commit the game was built from
# NOTICES  the file godot/tools/write_notices.gd wrote
#
# docs/building.md says how the packages are made.
set -euo pipefail

if [[ $# -ne 4 ]]; then
  echo "Usage: $0 FOLDER VERSION COMMIT NOTICES" >&2
  exit 2
fi

folder="$1"
version="$2"
commit="$3"
notices="$4"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ ! "${version}" =~ ^[0-9A-Za-z][0-9A-Za-z._+-]*$ ]]; then
  echo "Not a version: ${version}" >&2
  exit 1
fi
if [[ ! "${commit}" =~ ^[0-9a-f]{7,64}$ ]]; then
  echo "Not a commit: ${commit}" >&2
  exit 1
fi
if [[ ! -s "${notices}" ]]; then
  echo "The notices of the engine are missing or empty: ${notices}" >&2
  exit 1
fi

mkdir -p "${folder}/licences"
sed -e "s/@VERSION@/${version}/g" -e "s/@COMMIT@/${commit}/g" \
  "${root}/packaging/README.txt" > "${folder}/README.txt"
if grep -q '@[A-Z]*@' "${folder}/README.txt"; then
  echo "README.txt still has a gap that was not filled." >&2
  exit 1
fi
cp "${root}/LICENSE" "${folder}/licences/LICENSE.txt"
cp "${root}/LICENSE-ASSETS.md" "${root}/NOTICE.md" "${root}/CREDITS.md" "${folder}/licences/"
cp "${notices}" "${folder}/licences/THIRD-PARTY-NOTICES.txt"
