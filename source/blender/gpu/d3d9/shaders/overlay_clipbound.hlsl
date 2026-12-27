/* SPDX-FileCopyrightText: 2026 Blender Authors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later */

/**
 * Inside of the clipping region box, on the far plane (`overlay_clipbound`).
 */

#include "d3d9_common.hlsl"
#define DRW_NO_MODEL
#include "draw_common.hlsl"

float4 view_buf[12];
float4 boundbox[8];
float4 ucolor;

struct VertIn {
  float vertex_id : TEXCOORD15;
};

struct VertOut {
  float4 position : POSITION;
};

VertOut vert(VertIn v)
{
  VertOut o;
  float4 world_pos = float4(boundbox[int(v.vertex_id)].xyz, 1.0);
  float4 clip_pos = drw_mat_mul(
      view_buf, DRW_WINMAT, drw_mat_mul(view_buf, DRW_VIEWMAT, world_pos));
  clip_pos.z = clip_pos.w * (1.0 - 2.4e-7);
  o.position = gpu_position(clip_pos);
  return o;
}

float4 frag() : COLOR0
{
  return ucolor;
}
