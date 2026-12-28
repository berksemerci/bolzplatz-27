// SPDX-License-Identifier: GPL-2.0-or-later
// Buildings, boats and cargo made in Blender, with their light baked. See
// baked.gdshaderinc for what is in their meshes.
shader_type spatial;
render_mode ambient_light_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode fog_disabled;
#endif

#include "baked_body.gdshaderinc"
