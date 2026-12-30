// SPDX-License-Identifier: GPL-2.0-or-later
// Things made in Blender that stand here more than once: cars, benches. Each
// copy has its own paint, the root of it in its custom data.
shader_type spatial;
render_mode ambient_light_disabled;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode fog_disabled;
#endif

#define COPIES
#include "baked_body.gdshaderinc"
