#version 300 es
precision mediump float;
// credit: Ozelot
// "Golden Hammer" Mushroom, or whatever you want to call it.
// (Picture: https://esslab.jp/~ess/images/teaching/acg/myxogastria/Trichia-decipiens.png)

out vec4 colour_out ;
// Center of canvas: position is `(0.5, 0.5)`. Upper-Right is `(1.0, 1.0)`.

uniform vec2  u_resolution ;
uniform vec2  u_mouse ;
uniform float u_time ;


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

struct Mushroom
{
    vec2  root_position ;
    float scale ;
    float rotation ;
    float base_z ; // for calculating shadow
} ;

const int  mushroom_count = 5 ;
const vec4 mushroom_body_colour = vec4(1.0, 0.702, 0.20, 1.0) ;
const vec4 mushroom_foot_colour = vec4(0.294, 0.294, 0.192, 1.0) ;

const int ray_marching_step = 30 ;

const vec4 colour_ecru  = vec4(0.929, 0.894, 0.804, 1.0) ;
const vec4 colour_black = vec4(vec3(0.0), 1.0) ;
const float pi = 3.14159265359 ;

/**
 * Order is the drawing order. Last drawn got most front.
 */
const Mushroom[mushroom_count] mushrooms = Mushroom[mushroom_count](
    Mushroom(vec2(0.0, 0.18), 2.8, 10.0, -0.20), // front left 1st
    Mushroom(vec2(0.99, 0.18), 1.95, -5.0, -0.16), // front right 1st
    Mushroom(vec2(0.3, 0.18), 2.5, -5.0, -0.10), // front left 2nd
    Mushroom(vec2(0.7, 0.18), 2.4, 10.0, -0.06), // front right 2nd
    Mushroom(vec2(0.45, 0.18), 2.65, 12.0, 0.0) // font middle
) ;

float sdfCircle(vec2 center_position, float radius, vec2 input_position)
{
    return distance(input_position, center_position) - radius ;
}

float sdfRectangle(vec2 center_position, float width, float height, vec2 input_position)
{
    vec2 input_refer_center_position = input_position - center_position ;
    vec2 quadrant_area = vec2(width, height) * 0.5 ;
    vec2 coord_folded_to_quadrant = abs(input_refer_center_position) - quadrant_area ;

    float distance_if_outside = length(max(coord_folded_to_quadrant, 0.0)) ;
    float distance_inside = min(max(coord_folded_to_quadrant.x, coord_folded_to_quadrant.y), 0.0) ;

    return distance_if_outside + distance_inside ;
}

/**
 * Shape A or B.
 */
float sdfUnion(float sdf_a, float sdf_b)
{
    return min(sdf_a, sdf_b) ;
}

/**
 * Shape A and B.
 */
float sdfIntersect(float sdf_a, float sdf_b)
{
    return max(sdf_a, sdf_b) ;
}

/**
 * Shape Source - Target.
 */
float sdfSubtract(float sdf_source, float sdf_target)
{
    return max(sdf_source, -sdf_target) ;
}

float getAntiAliasedMaskFromSDF(float sdf_value)
{
    float aa_factor = max(fwidth(sdf_value), 0.000001) ;
    return 1.0 - smoothstep(-aa_factor * 0.5, aa_factor * 0.5, sdf_value) ;
}

/**
 * Get SDF result of the shape of golden hammer mushroom.
 * @param root_position The vec2 position of the root of the mushroom.
 */
float sdfGoldenHammerTemplate(vec2 root_position, vec2 input_position)
{
    vec2 head_root = root_position ;
    head_root.y += 0.106;
    float head = sdfCircle(head_root, 0.05, input_position) ;

    vec2 neck_root = root_position ;
    neck_root.y += 0.056;
    float rect_width = 0.12 ; float rect_height = 0.06 ;
    float rect_of_neck = sdfRectangle(neck_root, rect_width, rect_height, input_position) ;
    float circle_x_offset = rect_width / 2.0 + 0.01 ;
    float circle_size = 0.064 ;
    float left_sub_circle_of_neck = sdfCircle(
        vec2(neck_root.x - circle_x_offset, neck_root.y - rect_height / 2.0),
        circle_size, input_position
    ) ;
    float right_sub_circle_of_neck = sdfCircle(
        vec2(neck_root.x + circle_x_offset, neck_root.y - rect_height / 2.0),
        circle_size, input_position
    ) ;
    float neck = sdfSubtract(sdfSubtract(rect_of_neck, left_sub_circle_of_neck), right_sub_circle_of_neck) ;

    vec2 belly_root = root_position ;
    belly_root.y += 0.01975;
    float belly_width = 0.013 ; float belly_height = 0.01375 ;
    float belly = sdfRectangle(belly_root, belly_width, belly_height, input_position) ;

    vec2 foot_root = root_position ;
    foot_root.y += 0.01;
    float foot = sdfCircle(foot_root, belly_width / 2.0, input_position) ;

    // Union the parts all together.
    float result = sdfUnion(sdfUnion(sdfUnion(head, neck), belly), foot) ;
    return result ;
}

float sdfGoldenHammerScaled(vec2 root_position, float scale, mat2 rotate_matrix, vec2 input_position)
{
    vec2 local_position = (input_position - root_position) / scale * rotate_matrix;

    return sdfGoldenHammerTemplate(vec2(0.0), local_position) * scale;
}

vec4 paintLayer(vec4 colour_below, vec4 colour_above, float coverage)
{
    return mix(colour_below, colour_above, coverage) ;
}

vec4 paintSDF(vec4 colour_below, vec4 colour_above, float sdf_value)
{
    return paintLayer(colour_below, colour_above, getAntiAliasedMaskFromSDF(sdf_value)) ;
}

// For ground.

vec4 getGroundMaterial(vec2 position)
{
    float bigger_noise  = snoise(position * 15.0) ;
    float smaller_noise = snoise(position * 200.0) ;
    float weight_factor = 0.12 ;
    float noise         = mix(smaller_noise, bigger_noise, weight_factor) ;

    return mix(
        vec4(0.333, 0.278, 0.220, 1.0), vec4(0.157, 0.157, 0.180, 1.0),
        noise * 0.5 + 0.5 // noise is around `-1..1`.
    ) ;
}

// For golden hammer.

/**
 * Emulate the Z value by SDF value. The smaller the SDF, the fronter the z.
 *
 * Counting distance from a circle with given radius.
 */
float getSimpleZFromSDF(float sdf_value, float bounding_circle_radius)
{
    float distance_from_edge = clamp(-sdf_value, 0.0, bounding_circle_radius) ;
    float z2 = distance_from_edge * (2.0 * bounding_circle_radius - distance_from_edge) ; 

    return sqrt(max(0.0, z2)) ;
}

/**
 * Normalised.
 */
vec3 getNormalFromZ(float z)
{
    // `* u_resolution.y` since `position` is divided by `u_resolution.y`.
    float slope_x = dFdx(z) * u_resolution.y ;
    float slope_y = dFdy(z) * u_resolution.y ;

    // normal vec is `vec3(1.0, 0.0, slope_x) cross vec3(0.0, 1.0, slope_y)`, simplified.
    return normalize(vec3(-slope_x, -slope_y, 1.0)) ;
}

/**
 * For ray marching.
 */
bool isInsideMushroom(int mushroom_index, vec3 test_position)
{
    // Get data from mushroom.
    Mushroom mushroom = mushrooms[mushroom_index] ;
    vec2  root_position = mushroom.root_position;
    float scale         = mushroom.scale ;
    float rotation      = mushroom.rotation ;

    float rad_angle       = -radians(rotation) ;
    mat2  rotation_matrix = mat2(cos(rad_angle), sin(rad_angle), -sin(rad_angle), cos(rad_angle)) ;
    float mushroom_sdf    = sdfGoldenHammerScaled(root_position, scale, rotation_matrix, test_position.xy) ;
    float simple_z_radius = scale * 0.05 ;

    return mushroom_sdf < 0.0
        && abs(test_position.z - mushroom.base_z) < getSimpleZFromSDF(mushroom_sdf, simple_z_radius);
}

/**
 * Returns `1.0` if outside, `0.0` if inside.
 */
float getLightVisibility(
    vec3 mushroom_surface_position, vec3 light_position,
    int mushroom_index
)
{
    for (int i = 1 ; i < ray_marching_step ; i++) // `i = 0` is meaningless here, somehow
    {
        float progress        = float(i) / float(ray_marching_step) ;
        vec3  sample_position = mix(light_position, mushroom_surface_position, progress) ;

        for (int j = 0 ; j < mushroom_count ; j++)
        {
            // Do not sample on itself.
            if (j == mushroom_index) { continue ; }
            // Check if inside.
            if (isInsideMushroom(j, sample_position)) { return 0.0 ; }
        }
    }

    return 1.0 ; // Check passed, visible.
}

/**
 * Local position uses mushroom's root as origin.
 */
vec4 getGolderHammerMaterial(
    vec2 local_input_position, vec2 mouse_position,
    float sdf_value,
    int mushroom_index
)
{
    // Get data from mushroom.
    Mushroom mushroom = mushrooms[mushroom_index] ;
    float scale = mushroom.scale ;
    float base_z = mushroom.base_z ;

    // This is for the whole mushroom.
    vec4 cross_faded_colour = mix(
        mushroom_foot_colour, mushroom_body_colour,
        // Offset added for move the colour cross fade starting&ending.
        (local_input_position.y + 0.008) / (0.106 + 0.05)
    ) ;

    // This for the spot on the mushroom.
    /** Produce `5..=15`. */
    float spot_density  = 5.0 * sin(local_input_position.y) + 10.0 ; // Only add y but it works ?
    float spot_darkness = 0.5 ; // Bigger, darker the spot.
    vec4  faded_with_spot_colour = mix(
        cross_faded_colour, mushroom_foot_colour,
        smoothstep(0.4, 0.8, clamp(snoise(gl_FragCoord.xy / spot_density), 0.0, 1.0)) * spot_darkness
        // Must clamp otherwise mushroom becomes sun.
        // You can try it by yourself.
        // snoise(gl_FragCoord.xy / 10.0)
    ) ;

    // // Light and shadow.
    // // Common variables.
    float height_z       = getSimpleZFromSDF(sdf_value, scale * 0.05) ;
    vec3  light_position = vec3(mouse_position, 0.4) ;
    // Make bump reflection by editing the height data a little.
    float bump_freq  = 140.0 ;
    float bump_amp   = 0.0007 * scale ;
    float bump_noise = snoise(local_input_position * bump_freq) ;
    float bumped_z   = height_z + bump_noise * bump_amp ;
    // Then calculate normal.
    vec3  normal             = getNormalFromZ(bumped_z) ;
    vec3  mushroom_surface   = vec3(gl_FragCoord.xy / u_resolution.y, base_z + height_z) ;
    vec3  direction_to_light = normalize(light_position - mushroom_surface) ;
    // // For shadow
    float light_visibility = 
        sdf_value > 0.0 
            ? 1.0 
            : getLightVisibility(mushroom_surface, light_position, mushroom_index) ;
    // // Diffuse and ambient.
    // Diffuse.
    float diffuse             = max(0.0, dot(normal, direction_to_light)) ;
    float ambient             = 0.6 ;
    float material_brightness = mix(ambient, 1.0, diffuse * light_visibility) ;
    // // For highlight spot.
    vec3  direction_from_light = -direction_to_light ;
    vec3  reflected            = reflect(direction_from_light, normal) ;
    vec3  direction_to_view    = vec3(0.0, 0.0, 1.0) ;
    float reflection_align     = max(0.0, dot(reflected, direction_to_view)) ;
    float highlight_shineness  = 40.0 ;
    float specular             = (diffuse > 0.0 ? pow(reflection_align, highlight_shineness) : 0.0)
        * light_visibility ;
    vec4  specular_colour      = vec4(1.0, 1.0, 0.98, 1.0) ;
    float specular_strength    = 0.8 ;
    
    // // Combined colour.
    vec3 no_alpha_final_colour = faded_with_spot_colour.rgb * material_brightness
        + specular_colour.rgb * specular * specular_strength ;

    return vec4(no_alpha_final_colour, 1.0);

    // // DEBUG
    // // For specular
    // return vec4(vec3(specular), 1.0) ;
    // // For shadow
    // return vec4(vec3(light_visibility), 1.0) ;
}

vec4 paintGoldenHammer(
    vec4 colour_below,
    int mushroom_index,
    vec2 input_position, vec2 mouse_position
)
{
    // Get data from mushroom.
    Mushroom mushroom = mushrooms[mushroom_index] ;
    vec2  root_position = mushroom.root_position;
    float scale         = mushroom.scale ;
    float rotation      = mushroom.rotation ;

    float rad_angle       = -radians(rotation) ;
    mat2  rotation_matrix = mat2(cos(rad_angle), sin(rad_angle), -sin(rad_angle), cos(rad_angle)) ;
    vec2  local_position  = (input_position - root_position) / scale * rotation_matrix ;
    float mushroom_sdf    = sdfGoldenHammerScaled(root_position, scale, rotation_matrix, input_position) ;

    return paintSDF(
        colour_below,
        getGolderHammerMaterial(
            local_position, mouse_position,
            mushroom_sdf,
            mushroom_index
        ),
        mushroom_sdf
    ) ;
}

void main()
{
    // Defining/Redefining variables.
    vec2  resolution     = u_resolution ;
    vec2  mouse_position = u_mouse / u_resolution.y ; // Normalised to same metric as `position`.
    float time           = u_time ;
    vec2  position = gl_FragCoord.xy / u_resolution.y ;
    vec4  colour = vec4(1.0) ;

    // // Background.
    // Diagonal cross-fade colour.
    vec4 background = mix(colour_ecru, colour_black, (position.x + position.y) * 0.5) ;
    colour = background ; // First-time assignment. Then paint layer.
    // Ground.
    colour = paintLayer(
        colour, getGroundMaterial(position),
        step(position.y, 0.35 + snoise(vec2(position.x * 140.0, 0.0)) * 0.005)
    ) ; // ground height


    // Mushrooms' composition.
    for (int i = 0 ; i < mushroom_count ; i++)
    {
        colour = paintGoldenHammer(
            colour,
            i,
            position, mouse_position
        ) ;
    }

    colour_out = colour ;
}