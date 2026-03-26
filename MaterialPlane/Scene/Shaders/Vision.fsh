//
//  Vision.fsh
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/26/26.
//

void main() {
    gl_FragColor = texture2D(u_vision_texture, v_tex_coord);
}
