/* SPDX-FileCopyrightText: 2026 Blender Authors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later */

/**
 * Round points (`simple_point_vert`, `simple_point_frag` in `gpu_shader_simple.bsl.hh`). Defines:
 * OUTLINE (inner color and outline), VARYING (size and color from the vertices, jagged edges).
 */

#include "d3d9_common.hlsl"

// d3d9-point-sprite
float4x4 ModelViewProjectionMatrix;
#ifndef VARYING
float4 color;
float size;
#endif
#ifdef OUTLINE
float4 outlineColor;
float outlineWidth;
#endif

struct VertIn {
  float3 pos : TEXCOORD0;
#ifdef VARYING
  float4 color : TEXCOORD1;
  float size : TEXCOORD2;
#endif
};

struct VertOut {
  float4 position : POSITION;
  float point_size : PSIZE;
  /* Radii of the outline and of the inside, divided by the point size (sprites replace the texture
   * coordinates). */
  float4 radii : COLOR0;
#ifdef VARYING
  float4 color : COLOR1;
#endif
};

VertOut vert(VertIn v)
{
  VertOut o;
#ifdef VARYING
  float size = v.size;
  o.color = v.color;
#endif
  o.position = gpu_position(mul(ModelViewProjectionMatrix, float4(v.pos, 1.0)));
  o.point_size = size;
  float radius = 0.5 * size;
  float4 radii = float2(radius, radius - 1.0).xyxy;
#ifdef OUTLINE
  radii.zw -= outlineWidth;
#endif
  o.radii = saturate(radii / size);
  return o;
}

float4 frag(VertOut v, float2 point_coord : TEXCOORD0) : COLOR0
{
  float dist = length(point_coord - 0.5);
#ifdef VARYING
  clip(0.5 - dist);
  return blender_srgb_to_framebuffer_space(v.color);
#else
#  ifdef OUTLINE
  float4 c = lerp(color, outlineColor, smoothstep(v.radii.w, v.radii.z, dist));
#  else
  float4 c = color;
#  endif
  float4 frag_color = blender_srgb_to_framebuffer_space(c);
  frag_color.a = c.a * (1.0 - smoothstep(v.radii.y, v.radii.x, dist));
  clip(frag_color.a - 1e-6);
  return frag_color;
#endif
}
