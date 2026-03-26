//
//  Greyscale.fsh
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/25/26.
//

void main() {
    vec4 color = texture2D(u_texture, v_tex_coord);
    vec4 vision = texture2D(u_vision_texture, v_tex_coord);

    float luminance = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));

    if (vision.r > 0.25) {
        gl_FragColor = vec4(vec3(luminance) * 0.6, color.a);
    } else {
        gl_FragColor = vec4(0, 0, 0, color.a);
    }
}
