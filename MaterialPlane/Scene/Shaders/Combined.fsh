//
//  Combined.fsh
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/26/26.
//

void main() {
    vec4 color = texture2D(u_texture, v_tex_coord);
    vec4 vision = texture2D(u_vision_texture, v_tex_coord);
    vec4 fog = texture2D(u_fog_texture, v_tex_coord);

    vec4 mix = max(fog * 0.25, vision);

    gl_FragColor = vec4(vec3(mix), color.a);
}
