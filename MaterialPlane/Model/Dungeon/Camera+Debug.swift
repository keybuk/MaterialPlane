//
//  Camera+Debug.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/31/26.
//

#if DEBUG
extension Camera {
    /// Camera debugging overlays, in the order of the debug toolbar.
    enum DebugOptions {
        /// Mark the center of the scene.
        case sceneCenter

        /// Mark the center of the camera.
        case cameraCenter

        /// Outline the bounds of each map.
        case mapBounds

        /// Outline the bounds of each token.
        case tokenBounds
    }
}

extension Set<Camera.DebugOptions> {
    /// Whether the set contains a debugging option.
    /// - Parameter option: Debugging option.
    /// - Returns: `true` if the option is in the set; setting it adds or removes the option.
    subscript(_ option: Camera.DebugOptions) -> Bool {
        get { contains(option) }
        set {
            if newValue {
                insert(option)
            } else {
                remove(option)
            }
        }
    }
}
#endif
