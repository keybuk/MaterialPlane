//
//  BrightLight.fsh
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/25/26.
//

void main() {
    vec4 color = texture2D(u_texture, v_tex_coord);
    vec4 vision = texture2D(u_vision_texture, v_tex_coord);

    if (vision.r > 0.75) {
        gl_FragColor = color;
    } else {
        gl_FragColor = vec4(0, 0, 0, color.a);
    }
}
