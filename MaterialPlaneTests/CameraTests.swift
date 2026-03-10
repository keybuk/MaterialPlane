//
//  CameraTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Testing
@testable import MaterialPlane

struct CameraEquatableTests {
    @Test
    func `two default cameras are equal`() {
        #expect(Camera() == Camera())
    }

    @Test
    func `cameras with differing position are not equal`() {
        let camera = Camera(position: CGPoint(x: 1, y: 0))
        #expect(Camera() != camera)
    }

    @Test
    func `cameras with differing scale are not equal`() {
        let camera = Camera(scale: .square(1))
        #expect(Camera() != camera)
    }

    @Test
    func `cameras with differing zRotation are not equal`() {
        let camera = Camera(zRotation: .pi / 4)
        #expect(Camera() != camera)
    }

    @Test
    func `cameras with same position, scale, zRotation but differing pendingPosition are equal`() {
        var camera = Camera()
        camera.pendingPosition = CGPoint(x: 5, y: 5)
        #expect(Camera() == camera)
    }

    @Test
    func `cameras with same position, scale, zRotation but differing fittedScale and fittedPosition are equal`() {
        var camera = Camera()
        camera.fittedScale = .square(2)
        camera.fittedPosition = CGPoint(x: 10, y: 10)
        #expect(Camera() == camera)
    }

    @Test
    func `cameras with same position, scale, zRotation but differing selectedScale and selectedPosition are equal`() {
        var camera = Camera()
        camera.selectedScale = .square(2)
        camera.selectedPosition = CGPoint(x: 10, y: 10)
        #expect(Camera() == camera)
    }

    @Test
    func `cameras with same position, scale, zRotation but differing actualSizeScale are equal`() {
        var camera = Camera()
        camera.actualSizeScale = .square(2)
        #expect(Camera() == camera)
    }
}

struct CameraHashableTests {
    @Test
    func `two equal cameras produce the same hash`() {
        let camera1 = Camera(
            position: CGPoint(x: 5, y: 10),
            scale: .square(1),
            zRotation: .pi / 4,
        )

        let camera2 = Camera(
            position: CGPoint(x: 5, y: 10),
            scale: .square(1),
            zRotation: .pi / 4,
        )

        #expect(camera1.hashValue == camera2.hashValue)
    }

    @Test
    func `cameras with same position, scale, zRotation but differing pending values produce the same hash`() {
        let camera1 = Camera(scale: .square(1))

        var camera2 = Camera(scale: .square(1))
        camera2.pendingScale = .square(2)
        camera2.pendingPosition = CGPoint(x: 5, y: 5)

        #expect(camera1.hashValue == camera2.hashValue)
    }

    @Test
    func `equal cameras deduplicate in a Set`() {
        let camera1 = Camera(
            position: CGPoint(x: 5, y: 10),
            scale: .square(1),
        )

        var camera2 = Camera(
            position: CGPoint(x: 5, y: 10),
            scale: .square(1),
        )
        camera2.fittedScale = .square(3)

        let set: Set<Camera> = [camera1, camera2]
        #expect(set.count == 1)
    }
}

struct CameraIsActualSizeTests {
    @Test
    func `isActualSize is false when scale is zero`() {
        let camera = Camera()
        #expect(camera.isActualSize == false)
    }

    @Test
    func `isActualSize is true when scale equals default actualSizeScale`() {
        let camera = Camera(scale: .square(1))
        #expect(camera.isActualSize == true)
    }

    @Test
    func `isActualSize is true when scale equals actualSizeScale`() {
        var camera = Camera()
        camera.actualSizeScale = .square(2)
        camera.scale = camera.actualSizeScale
        #expect(camera.isActualSize == true)
    }

    @Test
    func `isActualSize is true within floating point tolerance`() {
        var camera = Camera()
        camera.actualSizeScale = .square(2)
        camera.scale = CGSize(width: 2 + 1e-9, height: 2 + 1e-9)
        #expect(camera.isActualSize == true)
    }

    @Test
    func `isActualSize is false beyond tolerance`() {
        var camera = Camera()
        camera.actualSizeScale = .square(2)
        camera.scale = CGSize(width: 2.1, height: 2.1)
        #expect(camera.isActualSize == false)
    }

    @Test
    func `isActualSize setter sets pendingScale to actualSizeScale`() {
        var camera = Camera()
        camera.actualSizeScale = .square(2)
        camera.isActualSize = true
        #expect(camera.pendingScale == camera.actualSizeScale)
    }

    @Test
    func `isActualSize getter returns true after setter`() {
        var camera = Camera()
        camera.actualSizeScale = .square(2)
        camera.isActualSize = true
        #expect(camera.isActualSize == true)
    }

    @Test
    func `isActualSize getter uses pendingScale when set`() {
        var camera = Camera(scale: .square(1))
        camera.actualSizeScale = .square(2)
        camera.pendingScale = camera.actualSizeScale
        #expect(camera.isActualSize == true)
    }
}

struct CameraIsFittedTests {
    @Test
    func `isFitted is true when scale and position are zero`() {
        let camera = Camera()
        #expect(camera.isFitted == true)
    }

    @Test
    func `isFitted is true when scale and position match fitted values`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 10, y: 20)
        camera.fittedScale = .square(2)
        camera.position = camera.fittedPosition
        camera.scale = camera.fittedScale
        #expect(camera.isFitted == true)
    }

    @Test
    func `isFitted is false when scale does not match fitted scale`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 10, y: 20)
        camera.fittedScale = .square(2)
        camera.position = camera.fittedPosition
        camera.scale = .square(1)
        #expect(camera.isFitted == false)
    }

    @Test
    func `isFitted is false when position does not match fitted position`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 10, y: 20)
        camera.fittedScale = .square(2)
        camera.position = CGPoint(x: 20, y: 10)
        camera.scale = camera.fittedScale
        #expect(camera.isFitted == false)
    }

    @Test
    func `isFitted is true within tolerance`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 10, y: 20)
        camera.fittedScale = .square(2)
        camera.position = CGPoint(x: 10 + 1e-9, y: 20 + 1e-9)
        camera.scale = CGSize(width: 2 + 1e-9, height: 2 + 1e-9)
        #expect(camera.isFitted == true)
    }

    @Test
    func `isFitted setter sets pendingScale and pendingPosition to fitted values`() {
        var camera = Camera()
        camera.fittedScale = .square(3)
        camera.fittedPosition = CGPoint(x: 5, y: 10)
        camera.isFitted = true
        #expect(camera.pendingScale == camera.fittedScale)
        #expect(camera.pendingPosition == camera.fittedPosition)
    }

    @Test
    func `isFitted getter returns true after setter`() {
        var camera = Camera()
        camera.fittedScale = .square(3)
        camera.fittedPosition = CGPoint(x: 5, y: 10)
        camera.isFitted = true
        #expect(camera.isFitted == true)
    }

    @Test
    func `isFitted getter uses pending values when set`() {
        var camera = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        camera.fittedScale = .square(3)
        camera.fittedPosition = CGPoint(x: 5, y: 10)
        camera.pendingScale = camera.fittedScale
        camera.pendingPosition = camera.fittedPosition
        #expect(camera.isFitted == true)
    }
}

struct CameraIsSelectedTests {
    @Test
    func `isSelected is true when scale and position are zero`() {
        let camera = Camera()
        #expect(camera.isSelected == true)
    }

    @Test
    func `isSelected is true when scale and position match selected values`() {
        var camera = Camera()
        camera.selectedPosition = CGPoint(x: 10, y: 20)
        camera.selectedScale = .square(2)
        camera.position = camera.selectedPosition
        camera.scale = camera.selectedScale
        #expect(camera.isSelected == true)
    }

    @Test
    func `isSelected is false when scale does not match selected scale`() {
        var camera = Camera()
        camera.selectedPosition = CGPoint(x: 10, y: 20)
        camera.selectedScale = .square(2)
        camera.position = camera.selectedPosition
        camera.scale = .square(1)
        #expect(camera.isSelected == false)
    }

    @Test
    func `isSelected is false when position does not match selected position`() {
        var camera = Camera()
        camera.selectedPosition = CGPoint(x: 10, y: 20)
        camera.selectedScale = .square(2)
        camera.position = CGPoint(x: 20, y: 10)
        camera.scale = camera.selectedScale
        #expect(camera.isSelected == false)
    }

    @Test
    func `isSelected setter sets pendingScale and pendingPosition to selected values`() {
        var camera = Camera()
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 3, y: 6)
        camera.isSelected = true
        #expect(camera.pendingScale == .square(4))
        #expect(camera.pendingPosition == CGPoint(x: 3, y: 6))
    }

    @Test
    func `isSelected getter returns true after setter`() {
        var camera = Camera()
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 3, y: 6)
        camera.isSelected = true
        #expect(camera.isSelected == true)
    }

    @Test
    func `isSelected getter uses pending values when set`() {
        var camera = Camera(
            position: CGPoint(x: 10, y: 20),
            scale: .square(2),
        )
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 3, y: 6)
        camera.pendingScale = camera.selectedScale
        camera.pendingPosition = camera.selectedPosition
        #expect(camera.isSelected == true)
    }
}

struct CameraPendingTests {
    @Test
    func `setting position clears pendingPosition`() {
        var camera = Camera()
        camera.pendingPosition = CGPoint(x: 1, y: 2)
        camera.position = CGPoint(x: 3, y: 4)
        #expect(camera.pendingPosition == nil)
    }

    @Test
    func `setting scale clears pendingScale`() {
        var camera = Camera()
        camera.pendingScale = .square(2)
        camera.scale = .square(3)
        #expect(camera.pendingScale == nil)
    }

    @Test
    func `setting zRotation clears pendingZRotation`() {
        var camera = Camera()
        camera.pendingZRotation = .pi / 4
        camera.zRotation = .pi / 2
        #expect(camera.pendingZRotation == nil)
    }
}

struct CameraRotationTests {
    @Test
    func `rotateLeft sets pendingZRotation to zRotation minus rotation angle`() {
        var camera = Camera(zRotation: .pi / 2)
        camera.rotateLeft()
        #expect(camera.pendingZRotation == camera.zRotation - Camera.rotationAngle)
    }

    @Test
    func `rotateRight sets pendingZRotation to zRotation plus rotation angle`() {
        var camera = Camera(zRotation: .pi / 2)
        camera.rotateRight()
        #expect(camera.pendingZRotation == camera.zRotation + Camera.rotationAngle)
    }

    @Test
    func `rotateLeft twice cumulatively decrements pendingZRotation`() {
        var camera = Camera(zRotation: .pi / 2)
        camera.rotateLeft()
        camera.rotateLeft()
        #expect(camera.pendingZRotation == camera.zRotation - Camera.rotationAngle * 2)
    }

    @Test
    func `rotateRight twice cumulatively increments pendingZRotation`() {
        var camera = Camera(zRotation: .pi / 2)
        camera.rotateRight()
        camera.rotateRight()
        #expect(camera.pendingZRotation == camera.zRotation + Camera.rotationAngle * 2)
    }

    @Test
    func `rotateLeft then rotateRight returns pendingZRotation to original zRotation`() {
        var camera = Camera(zRotation: .pi / 2)
        camera.rotateLeft()
        camera.rotateRight()
        #expect(camera.pendingZRotation == camera.zRotation)
    }
}

struct CameraZoomTests {
    @Test
    func `zoomIn sets pendingScale to scale times zoom factor`() {
        var camera = Camera(scale: .square(1))
        camera.zoomIn()
        #expect(camera.pendingScale == camera.scale * Camera.zoomScaleFactor)
    }

    @Test
    func `zoomOut sets pendingScale to scale divided by zoom factor`() {
        var camera = Camera(scale: .square(1))
        camera.zoomOut()
        #expect(camera.pendingScale == camera.scale / Camera.zoomScaleFactor)
    }

    @Test
    func `zoomIn twice cumulatively reduces pendingScale`() {
        var camera = Camera(scale: .square(1))
        camera.zoomIn()
        camera.zoomIn()
        #expect(camera.pendingScale == camera.scale * Camera.zoomScaleFactor * Camera.zoomScaleFactor)
    }

    @Test
    func `zoomOut twice cumulatively increases pendingScale`() {
        var camera = Camera(scale: .square(1))
        camera.zoomOut()
        camera.zoomOut()
        #expect(camera.pendingScale == camera.scale / Camera.zoomScaleFactor / Camera.zoomScaleFactor)
    }

    @Test
    func `zoomIn then zoomOut returns pendingScale to original scale`() throws {
        var camera = Camera(scale: .square(1))
        camera.zoomIn()
        camera.zoomOut()
        #expect(try #require(camera.pendingScale).isAlmostEqual(to: camera.scale))
    }
}
