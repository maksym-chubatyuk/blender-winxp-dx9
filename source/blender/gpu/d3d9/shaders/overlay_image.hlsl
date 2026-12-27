/* SPDX-FileCopyrightText: 2026 Blender Authors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later */

/**
 * Reference and camera background images (`overlay_image`, `overlay_image_depth_bias`).
 */

#include "d3d9_common.hlsl"
#include "draw_common.hlsl"
#include "select_common.hlsl"

#ifdef SELECT
// d3d9-resource-id 11 2
// d3d9-instance select_custom_id 11 8 4 instance u
float4 select_custom_id;
#else
// d3d9-resource-id 11 1
#endif
float4 view_buf[12];
#ifdef DEPTH_BIAS
float4x4 depth_bias_winmat;
#endif

float depth_set;
float is_camera_background;
float img_premultiplied;
float img_alpha_blend;
float4 ucolor;
sampler2D img_tx : register(s0);

struct VertIn {
  float3 pos : TEXCOORD0;
};

struct VertOut {
  float4 position : POSITION;
  float2 uvs : TEXCOORD0;
  SELECT_VARYING
};

VertOut vert(VertIn v)
{
  VertOut o;
  float4 world_pos = float4(drw_point_object_to_world(v.pos), 1.0);
  /* The model matrix of camera backgrounds converts to view space. */
  float4 view_pos = is_camera_background > 0.5 ? world_pos :
                                                 drw_mat_mul(view_buf, DRW_VIEWMAT, world_pos);
#ifdef DEPTH_BIAS
  float4 clip_pos = mul(depth_bias_winmat, view_pos);
#else
  float4 clip_pos = drw_mat_mul(view_buf, DRW_WINMAT, view_pos);
#endif
  if (depth_set > 0.5) {
    /* On the far plane, with an epsilon to avoid precision issues. */
    clip_pos.z = clip_pos.w * (1.0 - 2.4e-7);
  }
  o.position = gpu_position(clip_pos);
  o.uvs = v.pos.xy * 0.5 + 0.5;
#ifdef SELECT
  o.select_data = select_data_get(select_custom_id.x, o.position);
#endif
  return o;
}

float4 frag(VertOut v) : COLOR0
{
  float4 tex_color = tex2D(img_tx, saturate(v.uvs));
  /* Straight alpha. */
  float divisor = (img_premultiplied > 0.5 && tex_color.a > 0.0) ? tex_color.a : 1.0;
  tex_color.rgb /= divisor;

  float4 color = tex_color * ucolor;
  bool blend = img_alpha_blend > 0.5;
  /* Without blending, anything below 5% opacity is discarded. */
  clip(blend ? 1.0 : tex_color.a - 0.05);
  color.a = blend ? color.a : 1.0;
#ifdef SELECT
  return select_output(v.select_data);
#else
  return float4(color.rgb * color.a, color.a);
#endif
}
