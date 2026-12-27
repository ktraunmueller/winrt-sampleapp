import SampleCore
import WindowsFoundation

// Conversions from the geometry types of SampleCore to those of Windows.

extension WindowsFoundation.Rect {

    init(_ rect: SampleCore.Rect) {
        self.init(x: Float(rect.x), y: Float(rect.y), width: Float(rect.width), height: Float(rect.height))
    }
}

extension Vector2 {

    init(_ point: SampleCore.Point) {
        self.init(x: Float(point.x), y: Float(point.y))
    }
}
