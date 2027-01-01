# SPDX-License-Identifier: GPL-2.0-or-later
class_name ParkScenery
extends GroundScenery
## An old town park: lawns and winding paths of gravel all around the cage, a
## pond behind the far side with a bridge, a boat house and a bandstand on its
## other bank, a round garden with a sundial, flower beds, old trees with
## benches around them and lamps along the paths. Beyond the trees and the
## railings stand the houses of the town. All of that was made in Blender;
## ParkModels puts it up and paints it.

const APRON := Color(0.68, 0.63, 0.52)


func build(view: StadiumView) -> void:
	put_up(view, ParkModels.new(), APRON)
