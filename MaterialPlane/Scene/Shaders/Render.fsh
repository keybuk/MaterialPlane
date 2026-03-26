//
//  Render.fsh
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/26/26.
//

void main() {
    vec4 color = texture2D(u_texture, v_tex_coord);
    vec4 vision = texture2D(u_vision_texture, v_tex_coord);
    vec4 fog = texture2D(u_fog_texture, v_tex_coord);

    if (vision.r > 0.75) {
        gl_FragColor = color;
    } else if (vision.r > 0.25) {
        float luminance = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));

        gl_FragColor = vec4(vec3(luminance) * 0.6, color.a);
    } else if (fog.r > 0.25) {
        float w = 1.0 / u_texture_size.x;
        float h = 1.0 / u_texture_size.y;

        vec4 n[9];
        n[0] = texture2D(u_texture, v_tex_coord + vec2(-w, h));
        n[1] = texture2D(u_texture, v_tex_coord + vec2(0.0, h));
        n[2] = texture2D(u_texture, v_tex_coord + vec2(w, h));
        n[3] = texture2D(u_texture, v_tex_coord + vec2(-w, 0.0));
        n[4] = texture2D(u_texture, v_tex_coord); // Center
        n[5] = texture2D(u_texture, v_tex_coord + vec2(w, 0.0));
        n[6] = texture2D(u_texture, v_tex_coord + vec2(-w, -h));
        n[7] = texture2D(u_texture, v_tex_coord + vec2(0.0, -h));
        n[8] = texture2D(u_texture, v_tex_coord + vec2(w, -h));

        // Convert to grayscale for edge detection
        vec3 col = vec3(0.2126, 0.7152, 0.0722);
        float s[9];
        for(int i=0; i<9; i++) s[i] = dot(n[i].rgb * 0.5, col);

        // Sobel kernels
        // x: -1 0 1, -2 0 2, -1 0 1
        // y: -1 -2 -1, 0 0 0, 1 2 1
        float sobelX = s[2] + 2.0*s[5] + s[8] - (s[0] + 2.0*s[3] + s[6]);
        float sobelY = s[0] + 2.0*s[1] + s[2] - (s[6] + 2.0*s[7] + s[8]);
        float sobel = sqrt(sobelX * sobelX + sobelY * sobelY) * 0.6;

        gl_FragColor = vec4(sobel, sobel, sobel, color.a); // Output edge map
    } else {
        gl_FragColor = vec4(0, 0, 0, color.a);
    }
}
