//
//  CameraTests.swift
//  MaterialPlaneTests
//
//  Created by Scott James Remnant on 3/10/26.
//

import CoreGraphics
import Testing
@testable import MaterialPlane

struct CameraFrameTests {
    @Test
    func `frame returns size centered at origin`() {
        var camera = Camera(
            position: CGPoint(x: 200, y: 150),
        )
        camera.size = CGSize(width: 300, height: 200)
        #expect(camera.frame == CGRect(origin: CGPoint(x: 50, y: 50),
                                       size: camera.size))
    }

    @Test
    func `frame includes rotation`() {
        let angledSide: CGFloat = 200 * 2.squareRoot()
        var camera = Camera(
            position: CGPoint(x: 200, y: 150),
            rotation: .pi / 4,
        )
        camera.size = .square(200)
        #expect(camera.frame
            .isAlmostEqual(to: CGRect(origin: CGPoint(x: 200 - angledSide / 2, y: 150 - angledSide / 2),
                                      size: CGSize(width: angledSide, height: angledSide)),
                           tolerance: Camera.tolerance))
    }
}

struct CameraIsActualSizeTests {
    @Test
    func `isActualSize is true by default`() {
        let camera = Camera()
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
    func `isFitted is false by default`() {
        let camera = Camera()
        #expect(camera.isFitted == false)
    }

    @Test
    func `isFitted is true when scale and position match fitted values`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 100, y: 200)
        camera.fittedScale = .square(2)
        camera.position = camera.fittedPosition
        camera.scale = camera.fittedScale
        #expect(camera.isFitted == true)
    }

    @Test
    func `isFitted is false when scale does not match fitted scale`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 100, y: 200)
        camera.fittedScale = .square(2)
        camera.position = camera.fittedPosition
        camera.scale = .square(1)
        #expect(camera.isFitted == false)
    }

    @Test
    func `isFitted is false when position does not match fitted position`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 100, y: 200)
        camera.fittedScale = .square(2)
        camera.position = CGPoint(x: 200, y: 100)
        camera.scale = camera.fittedScale
        #expect(camera.isFitted == false)
    }

    @Test
    func `isFitted is true within tolerance`() {
        var camera = Camera()
        camera.fittedPosition = CGPoint(x: 100, y: 200)
        camera.fittedScale = .square(2)
        camera.position = CGPoint(x: 100 + 1e-9, y: 200 + 1e-9)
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
        camera.fittedPosition = CGPoint(x: 50, y: 100)
        camera.isFitted = true
        #expect(camera.isFitted == true)
    }

    @Test
    func `isFitted getter uses pending values when set`() {
        var camera = Camera(
            position: CGPoint(x: 100, y: 200),
            scale: .square(2),
        )
        camera.fittedScale = .square(3)
        camera.fittedPosition = CGPoint(x: 50, y: 100)
        camera.pendingScale = camera.fittedScale
        camera.pendingPosition = camera.fittedPosition
        #expect(camera.isFitted == true)
    }
}

struct CameraIsSelectedTests {
    @Test
    func `isSelected is false by default`() {
        let camera = Camera()
        #expect(camera.isSelected == false)
    }

    @Test
    func `isSelected is true when scale and position match selected values`() {
        var camera = Camera()
        camera.selectedPosition = CGPoint(x: 100, y: 200)
        camera.selectedScale = .square(2)
        camera.position = camera.selectedPosition
        camera.scale = camera.selectedScale
        #expect(camera.isSelected == true)
    }

    @Test
    func `isSelected is false when scale does not match selected scale`() {
        var camera = Camera()
        camera.selectedPosition = CGPoint(x: 100, y: 200)
        camera.selectedScale = .square(2)
        camera.position = camera.selectedPosition
        camera.scale = .square(1)
        #expect(camera.isSelected == false)
    }

    @Test
    func `isSelected is false when position does not match selected position`() {
        var camera = Camera()
        camera.selectedPosition = CGPoint(x: 100, y: 200)
        camera.selectedScale = .square(2)
        camera.position = CGPoint(x: 200, y: 100)
        camera.scale = camera.selectedScale
        #expect(camera.isSelected == false)
    }

    @Test
    func `isSelected setter sets pendingScale and pendingPosition to selected values`() {
        var camera = Camera()
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 300, y: 600)
        camera.isSelected = true
        #expect(camera.pendingScale == .square(4))
        #expect(camera.pendingPosition == CGPoint(x: 300, y: 600))
    }

    @Test
    func `isSelected getter returns true after setter`() {
        var camera = Camera()
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 300, y: 600)
        camera.isSelected = true
        #expect(camera.isSelected == true)
    }

    @Test
    func `isSelected getter uses pending values when set`() {
        var camera = Camera(
            position: CGPoint(x: 100, y: 200),
            scale: .square(2),
        )
        camera.selectedScale = .square(4)
        camera.selectedPosition = CGPoint(x: 300, y: 600)
        camera.pendingScale = camera.selectedScale
        camera.pendingPosition = camera.selectedPosition
        #expect(camera.isSelected == true)
    }
}

struct CameraPendingTests {
    @Test
    func `setting position clears pendingPosition`() {
        var camera = Camera()
        camera.pendingPosition = CGPoint(x: 100, y: 200)
        camera.position = CGPoint(x: 300, y: 400)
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
    func `setting rotation clears pendingRotation`() {
        var camera = Camera()
        camera.pendingRotation = .pi / 4
        camera.rotation = .pi / 2
        #expect(camera.pendingRotation == nil)
    }
}

struct CameraPositionTests {
    @Test
    func `moveBy(_:) sets pendingPosition to position plus delta`() {
        var camera = Camera(position: CGPoint(x: 300, y: 300))
        camera.moveBy(CGSize(width: 50, height: -50))
        #expect(camera.pendingPosition == camera.position + CGSize(width: 50, height: -50))
    }
}

struct CameraRotationTests {
    @Test
    func `rotateLeft sets pendingRotation to rotation minus rotation angle`() {
        var camera = Camera(rotation: .pi / 2)
        camera.rotateLeft()
        #expect(camera.pendingRotation == camera.rotation - Camera.rotationAngle)
    }

    @Test
    func `rotateRight sets pendingRotation to rotation plus rotation angle`() {
        var camera = Camera(rotation: .pi / 2)
        camera.rotateRight()
        #expect(camera.pendingRotation == camera.rotation + Camera.rotationAngle)
    }

    @Test
    func `rotateLeft twice cumulatively decrements pendingRotation`() {
        var camera = Camera(rotation: .pi / 2)
        camera.rotateLeft()
        camera.rotateLeft()
        #expect(camera.pendingRotation == camera.rotation - Camera.rotationAngle * 2)
    }

    @Test
    func `rotateRight twice cumulatively increments pendingRotation`() {
        var camera = Camera(rotation: .pi / 2)
        camera.rotateRight()
        camera.rotateRight()
        #expect(camera.pendingRotation == camera.rotation + Camera.rotationAngle * 2)
    }

    @Test
    func `rotateLeft then rotateRight returns pendingRotation to original rotation`() {
        var camera = Camera(rotation: .pi / 2)
        camera.rotateLeft()
        camera.rotateRight()
        #expect(camera.pendingRotation == camera.rotation)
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
