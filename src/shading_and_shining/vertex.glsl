#version 300 es
// Adopt&Edited from: https://esslab.jp/~ess/teaching/2025/acg/hw/07_template/

in vec4 a_position ;
// in vec4 a_normal ;
in vec3 a_normal ; // Should be `vec3` since `w` is not `1.0`.
in vec2 a_texcoord ; // Should be `vec3` since `w` is not `1.0`.

out vec3 position ;
out vec3 normal ;
out vec2 texcoord ;

uniform float u_time ;

const float M_PI = 3.14159265358979323846 ;  /* pi */

/**
 * Reference: https://terathon.com/blog/transforming-normals.html
 */
vec3 getTransformedNormal(vec3 old_normal, mat3 transform_matrix)
{
    return mat3(
        cross(transform_matrix[1], transform_matrix[2]), // b cross c
        cross(transform_matrix[2], transform_matrix[0]), // c cross a
        cross(transform_matrix[0], transform_matrix[1])  // a cross b
    ) * old_normal ;
}

void main()
{
    const float theta = M_PI / 4.0 ;
    float c = cos(theta) ;
    float s = sin(theta) ;
    mat4 Rx = mat4(
        1.0, 0.0, 0.0, 0.0,
        0.0,   c,   s, 0.0,
        0.0,  -s,   c, 0.0,
        0.0, 0.0, 0.0, 1.0
    ) ;
    float phi = u_time / 4.0 ;
    c = cos(phi) ;
    s = sin(phi) ;
    mat4 Ry = mat4(
          c, 0.0,  -s, 0.0,
        0.0, 1.0, 0.0, 0.0,
          s, 0.0,   c, 0.0,
        0.0, 0.0, 0.0, 1.0
    ) ;
        float psi = M_PI / 16.0 ;
    c = cos(psi) ;
    s = sin(psi) ;
        mat4 Rz = mat4(
          c,   s, 0.0, 0.0,
         -s,   c, 0.0, 0.0,
        0.0, 0.0, 1.0, 0.0,
        0.0, 0.0, 0.0, 1.0
        ) ;
    const float sca = 0.5 ;
    const mat4 S = mat4(
        sca, 0.0, 0.0, 0.0,
        0.0, sca, 0.0, 0.0,
        0.0, 0.0, sca, 0.0,
        0.0, 0.0, 0.0, 1.0
    ) ;
    mat4 H = Ry * Rz * Rx * S ;

    /* Determine position. */
    ;     gl_Position        = H * a_position ;
    vec3  transformed_normal = getTransformedNormal(a_normal, mat3(H)) ; // No moving in this transportation.

    /* Output of texture coordinates and normal. */
    position = gl_Position.xyz ;
    normal   = normalize(transformed_normal) ;
    // texcoord = a_position.xy * 0.5 + 0.5 ; // `0..=1` but not `-1..=1` ...
    // Fine I will also use `0..=1` here.
    texcoord = a_texcoord ;
}