// SPDX-License-Identifier: GPL-2.0-or-later
// The seats of the stands, each in a paint of its own: INSTANCE_CUSTOM.rgb, as
// it is written. Alpha: how much of the sky the place of the seat sees. A
// shell is thin and seen from both sides.
shader_type spatial;
render_mode cull_disabled;

#define COPIES
#include "stands.gdshaderinc"
