#version 300 es
// Adopt&Edited from: https://esslab.jp/~ess/teaching/2025/acg/hw/07_template/

precision mediump float ;

in vec3 position ;
in vec2 texcoord ;
in vec3 normal ;
out vec4 colour_out ;

const vec4 surface_colour = vec4(0.871, 0.792, 0.996, 1.0) ;
const vec4 spot_colour    = vec4(0.898, 0.671, 0.745, 1.0) ;

const vec3  directional_light_position = vec3(1.0, -0.2, -1.0) ;
const vec4  directional_light_colour   = vec4(0.914, 0.933, 0.953, 1.0) ;
const float directional_light_strength = 0.4 ;

const vec3  point_light_position     = vec3(-1.0, 0.8, -0.5) ;
const vec4  point_light_colour       = vec4(0.992, 0.937, 0.949, 1.0) ;
const float point_light_strength     = 0.4 ;
const float point_light_max_distance = 2.0 ;

const float ambient_light_strength     = 0.2 ;

// #region: For included code
/**
 * Adopt from https://github.com/stegu/webgl-noise
 */

//
// Description : Array and textureless GLSL 2D simplex noise function.
//      Author : Ian McEwan, Ashima Arts.
//  Maintainer : stegu
//     Lastmod : 20110822 (ijm)
//     License : Copyright (C) 2011 Ashima Arts. All rights reserved.
//               Distributed under the MIT License. See LICENSE file.
//               https://github.com/ashima/webgl-noise
//               https://github.com/stegu/webgl-noise
// 

vec3 mod289(vec3 x) {
    return x - floor(x * (1.0 / 289.0)) * 289.0;
}

vec2 mod289(vec2 x) {
    return x - floor(x * (1.0 / 289.0)) * 289.0;
}

vec3 permute(vec3 x) {
    return mod289(((x*34.0)+10.0)*x);
}

float snoise(vec2 v)
{
    const vec4 C = vec4(0.211324865405187,  // (3.0-sqrt(3.0))/6.0
                      0.366025403784439,  // 0.5*(sqrt(3.0)-1.0)
                     -0.577350269189626,  // -1.0 + 2.0 * C.x
                      0.024390243902439); // 1.0 / 41.0
    // First corner
    vec2 i  = floor(v + dot(v, C.yy) );
    vec2 x0 = v -   i + dot(i, C.xx);

    // Other corners
    vec2 i1;
    //i1.x = step( x0.y, x0.x ); // x0.x > x0.y ? 1.0 : 0.0
    //i1.y = 1.0 - i1.x;
    i1 = (x0.x > x0.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    // x0 = x0 - 0.0 + 0.0 * C.xx ;
    // x1 = x0 - i1 + 1.0 * C.xx ;
    // x2 = x0 - 1.0 + 2.0 * C.xx ;
    vec4 x12 = x0.xyxy + C.xxzz;
    x12.xy -= i1;

    // Permutations
    i = mod289(i); // Avoid truncation effects in permutation
    vec3 p = permute( permute( i.y + vec3(0.0, i1.y, 1.0 ))
            + i.x + vec3(0.0, i1.x, 1.0 ));

    vec3 m = max(0.5 - vec3(dot(x0,x0), dot(x12.xy,x12.xy), dot(x12.zw,x12.zw)), 0.0);
    m = m*m ;
    m = m*m ;

    // Gradients: 41 points uniformly over a line, mapped onto a diamond.
    // The ring size 17*17 = 289 is close to a multiple of 41 (41*7 = 287)

    vec3 x = 2.0 * fract(p * C.www) - 1.0;
    vec3 h = abs(x) - 0.5;
    vec3 ox = floor(x + 0.5);
    vec3 a0 = x - ox;

    // Normalise gradients implicitly by scaling m
    // Approximation of: m *= inversesqrt( a0*a0 + h*h );
    m *= 1.79284291400159 - 0.85373472095314 * ( a0*a0 + h*h );

    // Compute final noise value at P
    vec3 g;
    g.x  = a0.x  * x0.x  + h.x  * x0.y;
    g.yz = a0.yz * x12.xz + h.yz * x12.yw;
    return 130.0 * dot(m, g);
}
// #endregion

vec4 getMaterial(vec3 position, vec2 texcoord, vec3 normal)
{
    vec4 material_colour = surface_colour ;
    // This for the spot on the cube. Adopt from the mushroom one.
    float spot_darkness = 0.8 ; // Bigger, darker the spot.
    
    material_colour = mix(
        material_colour, spot_colour,
        smoothstep(0.4, 0.8, snoise(texcoord.xy * 5.0 + 12.0)) * spot_darkness
    ) ;

    return material_colour ;
}

vec4 getLightedMaterial(vec3 position, vec2 texcoord, vec3 normal)
{
    normal = normalize(normal) ; // In case of the interpolation. But this is a cube. Anyway...

    vec4 albedo = getMaterial(position, texcoord, normal) ;

    // Ambient.
    vec3 ambient_light = vec3(ambient_light_strength) ;

    // Directional.
    vec3  direction_to_directional_light = normalize(directional_light_position) ;
    float directional_diffuse            = max(0.0, dot(normal, direction_to_directional_light)) ;
    vec3  directional_light              =
        directional_light_colour.rgb * directional_light_strength * directional_diffuse ;

    // Point.
    vec3  direction_to_point_light = normalize(point_light_position - position) ;
    float distance_to_point_light  = length(point_light_position - position) ;
    float point_diffuse            = max(0.0, dot(normal, direction_to_point_light)) ;
    float attenuation              = pow(
        max(1.0 - pow(distance_to_point_light / point_light_max_distance, 4.0), 0.0), 2.0
    ) ;
    vec3  point_light              =
        point_light_colour.rgb * point_light_strength * point_diffuse * attenuation ;

    // Total.
    vec3 total_light = ambient_light + directional_light + point_light ;

    return vec4(albedo.rgb * total_light, albedo.a) ;
}

void main()
{
    colour_out = getLightedMaterial(position, texcoord, normal) ;
}