//
//  Camera+Debug.swift
//  MaterialPlane
//
//  Created by Scott James Remnant on 3/31/26.
//

#if DEBUG
extension Camera {
    enum DebugOptions {
        case sceneCenter
        case cameraCenter
        case mapBounds
        case tokenBounds
        case visionSpike
        case metalRenderer
    }
}

extension Set<Camera.DebugOptions> {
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
