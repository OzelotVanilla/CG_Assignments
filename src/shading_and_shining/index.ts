/**
 * Adopt part of the content from https://esslab.jp/~ess/teaching/2025/acg/hw/07_template/
 */

import { createProgram } from "../../lib/gl"


function init()
{
    const canvas__ref = document.getElementById("gl_canvas") as HTMLCanvasElement | null
    if (canvas__ref == null)
    {
        throw EvalError(`No canvas with id \`gl_canvas\` found.`)
    }
    const gl = canvas__ref.getContext("webgl2")
    if (gl == null)
    {
        throw Error(`WebGL2 not supported.`)
    }

    const vertex__src_text = document.getElementById("vertex_shader")!.textContent!.trim()
    const fragment__src_text = document.getElementById("fragment_shader")!.textContent!.trim()

    const program = createProgram(gl, vertex__src_text, fragment__src_text)
    gl.useProgram(program)

    setupShader(gl, program)
}

function setupShader(gl: WebGL2RenderingContext, program: WebGLProgram)
{
    // Clear screen
    gl.clearColor(0, 0, 0, 1) // black
    gl.clear(gl.COLOR_BUFFER_BIT)

    var vertexPosBuffer = gl.createBuffer()
    gl.bindBuffer(gl.ARRAY_BUFFER, vertexPosBuffer)
    const vertices = [
        // Front face
        -1.0, -1.0, 1.0,
        1.0, -1.0, 1.0,
        1.0, 1.0, 1.0,
        -1.0, 1.0, 1.0,

        // Back face
        -1.0, -1.0, -1.0,
        -1.0, 1.0, -1.0,
        1.0, 1.0, -1.0,
        1.0, -1.0, -1.0,

        // Top face
        -1.0, 1.0, -1.0,
        -1.0, 1.0, 1.0,
        1.0, 1.0, 1.0,
        1.0, 1.0, -1.0,

        // Bottom face
        -1.0, -1.0, -1.0,
        1.0, -1.0, -1.0,
        1.0, -1.0, 1.0,
        -1.0, -1.0, 1.0,

        // Right face
        1.0, -1.0, -1.0,
        1.0, 1.0, -1.0,
        1.0, 1.0, 1.0,
        1.0, -1.0, 1.0,

        // Left face
        -1.0, -1.0, -1.0,
        -1.0, -1.0, 1.0,
        -1.0, 1.0, 1.0,
        -1.0, 1.0, -1.0,
    ]
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(vertices), gl.STATIC_DRAW)
    const vertices_item_size = 3 

    var normalPosBuffer = gl.createBuffer()
    gl.bindBuffer(gl.ARRAY_BUFFER, normalPosBuffer)
    const normals = [
        // Front face
        0.0, 0.0, 1.0,
        0.0, 0.0, 1.0,
        0.0, 0.0, 1.0,
        0.0, 0.0, 1.0,

        // Back face
        0.0, 0.0, -1.0,
        0.0, 0.0, -1.0,
        0.0, 0.0, -1.0,
        0.0, 0.0, -1.0,

        // Top face
        0.0, 1.0, 0.0,
        0.0, 1.0, 0.0,
        0.0, 1.0, 0.0,
        0.0, 1.0, 0.0,

        // Bottom face
        0.0, -1.0, 0.0,
        0.0, -1.0, 0.0,
        0.0, -1.0, 0.0,
        0.0, -1.0, 0.0,

        // Right face
        1.0, 0.0, 0.0,
        1.0, 0.0, 0.0,
        1.0, 0.0, 0.0,
        1.0, 0.0, 0.0,

        // Left face
        -1.0, 0.0, 0.0,
        -1.0, 0.0, 0.0,
        -1.0, 0.0, 0.0,
        -1.0, 0.0, 0.0,
    ]
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(normals), gl.STATIC_DRAW)
    const normal_item_size = 3

    const indexBuffer = gl.createBuffer()
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, indexBuffer)
    // This array defines each face as two triangles, using the
    // indices into the vertex array to specify each triangle"s
    // position.
    const indices = [
        0, 1, 2, 0, 2, 3,    // front
        4, 5, 6, 4, 6, 7,    // back
        8, 9, 10, 8, 10, 11,   // top
        12, 13, 14, 12, 14, 15,   // bottom
        16, 17, 18, 16, 18, 19,   // right
        20, 21, 22, 20, 22, 23,   // left
    ]
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(indices), gl.STATIC_DRAW)

    const texture_coord_buffer = gl.createBuffer()
    gl.bindBuffer(gl.ARRAY_BUFFER, texture_coord_buffer)
    gl.bufferData(
        gl.ARRAY_BUFFER,
        new Float32Array(Array.from({ length: 6 }, () => ([
            // Because this is UV, so `0..=1` is used, not `-1..=1`.
            0, 0,
            1, 0,
            1, 1,
            0, 1,
        ])).flat()),
        gl.STATIC_DRAW
    )

    // Get the vertex attribute
    const vertex_shader_attr_pos__a_position = gl.getAttribLocation(program, "a_position")
    const vertex_shader_attr_pos__a_normal = gl.getAttribLocation(program, "a_normal")
    const vertex_shader_attr_pos__a_texcoord = gl.getAttribLocation(program, "a_texcoord")

    // Remember to add and use u_time uniform in your shaders
    var u_time_loc = gl.getUniformLocation(program, "u_time")

    gl.enable(gl.DEPTH_TEST)

    function render(ms_since_page_loaded: number)
    {
        // Clean before draw.
        gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT)

        // Convert to seconds and send to shader
        gl.uniform1f(u_time_loc, ms_since_page_loaded * 0.001)

        // Draw scene here using uniform float u_time to animate
        // Below is an example using the relevant code from the WebGL skeleton
        gl.useProgram(program)

        // Vertices
        gl.bindBuffer(gl.ARRAY_BUFFER, vertexPosBuffer)
        gl.enableVertexAttribArray(vertex_shader_attr_pos__a_position)
        gl.vertexAttribPointer(vertex_shader_attr_pos__a_position, vertices_item_size, gl.FLOAT, false, 0, 0)

        // Normals
        gl.bindBuffer(gl.ARRAY_BUFFER, normalPosBuffer)
        gl.enableVertexAttribArray(vertex_shader_attr_pos__a_normal)
        gl.vertexAttribPointer(vertex_shader_attr_pos__a_normal, normal_item_size, gl.FLOAT, false, 0, 0)

        // Indices
        gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, indexBuffer)

        // Texture coord
        gl.bindBuffer(gl.ARRAY_BUFFER, texture_coord_buffer)
        gl.enableVertexAttribArray(vertex_shader_attr_pos__a_texcoord)
        gl.vertexAttribPointer(vertex_shader_attr_pos__a_texcoord, 2, gl.FLOAT, false, 0, 0)

        // Draw
        gl.drawElements(gl.TRIANGLES, 36, gl.UNSIGNED_SHORT, 0)

        // Request animation again
        requestAnimationFrame(render)
    }

    requestAnimationFrame(render)
}

init()