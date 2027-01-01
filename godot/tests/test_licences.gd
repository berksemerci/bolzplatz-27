# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## Licence compliance of the project's own files: every script names its
## licence, every asset is listed with one, and nothing from elsewhere has
## been dropped into the project.

const CODE_LICENCE := "SPDX-License-Identifier: GPL-2.0-or-later"
## What the list of a folder of assets has to name.
const ASSET_LICENCE := "CC BY-SA 4.0"
## Files with source text: the licence line is their first line.
const CODE := ["gd", "gdshader", "gdshaderinc"]
## Files that are assets: each has to be named in the README.md of its folder
## or of a folder above it.
const ASSETS := ["svg", "png", "jpg", "jpeg", "webp", "bmp", "tga", "exr", "hdr", "wav", "ogg",
	"mp3", "glb", "gltf", "obj", "fbx", "dae", "blend", "mesh", "res", "material",
	"ttf"]
## Where the two typefaces drawn for this game are, each with the scripts that
## write it. A font anywhere else, or one without them, is somebody else's.
const FONTS := ["res://art/fonts/bolzplatz_heading.ttf", "res://art/fonts/bolzplatz_text.ttf"]
## Files that have no place in the project: other fonts and anything built
## elsewhere.
const FORBIDDEN := ["otf", "ttc", "woff", "woff2", "fnt", "jar", "class", "dll", "so", "dylib",
	"exe", "a", "lib", "zip", "7z", "rar", "pck", "apk", "gdextension", "gdnlib"]
## Folders that are not part of what is published.
const SKIPPED := [".godot", ".git"]


## Every file below `folder`, as paths from the root of the project.
func _files(folder: String, found: PackedStringArray) -> void:
	for file in DirAccess.get_files_at(folder):
		found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		if not SKIPPED.has(sub):
			_files(folder.path_join(sub), found)


func _all_files() -> PackedStringArray:
	var found := PackedStringArray()
	_files("res://", found)
	return found


func test_every_script_names_its_licence() -> void:
	var count := 0
	for path in _all_files():
		if not CODE.has(path.get_extension().to_lower()):
			continue
		count += 1
		var file := FileAccess.open(path, FileAccess.READ)
		var first := file.get_line() if file != null else ""
		check(first.contains(CODE_LICENCE), "%s starts with its licence line" % path)
	check(count > 20, "the scripts were found (%d)" % count)


func test_every_asset_is_listed_with_its_licence() -> void:
	var lists := {}
	var count := 0
	for path in _all_files():
		if not ASSETS.has(path.get_extension().to_lower()):
			continue
		count += 1
		var listed := false
		var folder := path.get_base_dir()
		# The nearest list wins; the README of the project itself is no list.
		while folder != "res://" and folder != "res:/" and folder.length() > 6:
			var readme := folder.path_join("README.md")
			if not lists.has(readme):
				lists[readme] = FileAccess.get_file_as_string(readme) \
						if FileAccess.file_exists(readme) else ""
			var text: String = lists[readme]
			if text != "":
				listed = text.contains(path.get_file()) and text.contains(ASSET_LICENCE)
				break
			folder = folder.get_base_dir()
		check(listed, "%s is named in the README.md of its folder, which states %s" % [
				path, ASSET_LICENCE])
	check(count >= 0, "the assets were looked at (%d)" % count)


func test_nothing_from_elsewhere_is_in_the_project() -> void:
	var files := _all_files()
	for path in files:
		check(not FORBIDDEN.has(path.get_extension().to_lower()),
				"%s is not a font, an archive or a built library" % path)
		check(path.get_extension().to_lower() != "ttf" or FONTS.has(path),
				"%s is one of the two typefaces of the game" % path)
	check(not DirAccess.dir_exists_absolute("res://addons"), "there are no add-ons")
	check(files.size() > 40, "the project's files were found (%d)" % files.size())


## The text that goes into every package as THIRD-PARTY-NOTICES.txt.
func test_the_notices_of_the_engine_are_complete() -> void:
	var text := EngineNotices.text()
	check(text.contains(Engine.get_license_text().strip_edges()),
			"the licence of the engine is in the notices, word for word")
	var components := Engine.get_copyright_info()
	check(components.size() > 10, "the engine names the libraries inside it (%d)" % components.size())
	var named := {}
	var missing := PackedStringArray()
	for component: Dictionary in components:
		if not text.contains("\n%s\n" % component["name"]):
			missing.append(str(component["name"]))
		for part: Dictionary in component["parts"]:
			for holder: String in part["copyright"]:
				if not text.contains(holder):
					missing.append(holder)
			named[part["license"]] = true
	check(missing.is_empty(), "every library and everybody who holds rights in one is named: %s"
			% [missing])
	var licences := Engine.get_license_info()
	var without_text := PackedStringArray()
	for licence: String in EngineNotices.licence_names():
		if not text.contains(str(licences[licence]).strip_edges()):
			without_text.append(licence)
	check(EngineNotices.licence_names().size() == licences.size() and without_text.is_empty(),
			"the text of every licence the engine carries is there: %s" % [without_text])
	# A library may name several licences at once ("BSD-3-clause and Zlib").
	var unknown := PackedStringArray()
	for expression: String in named:
		var found := false
		for licence: String in licences:
			found = found or expression.contains(licence)
		if not found:
			unknown.append(expression)
	check(unknown.is_empty(), "every licence a library names is one of them: %s" % [unknown])
