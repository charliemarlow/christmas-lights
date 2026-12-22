import AppKit

// A visitor advances once in its home scene. Draw the portion visible through
// each adjacent window, including the frames where a sprite straddles the seam.
final class VisitorWindow {
    weak var stage: HolidayStage?
    let range: Range<CGFloat>
    private let tracks = CAShapeLayer()
    private var copies = [ObjectIdentifier: CALayer]()
    private var visible = Set<ObjectIdentifier>()

    init(_ stage: HolidayStage, origin: CGFloat) {
        self.stage = stage
        let x = origin - stage.rail.frame.minX
        range = x..<(x + stage.bounds.width)
    }

    func drawTracks(_ original: CAShapeLayer) {
        guard let path = original.path, path.boundingBox.maxX >= range.lowerBound,
              path.boundingBox.minX < range.upperBound else {
            tracks.removeFromSuperlayer()
            return
        }
        if tracks.superlayer == nil {
            tracks.position.x = -range.lowerBound
            tracks.fillColor = original.fillColor
            stage?.world.layer?.addSublayer(tracks)
        }
        tracks.path = path
    }

    func show(_ sprite: CALayer, in parent: CALayer) {
        let x = sprite.position.x
        // Santa's reindeer extend beyond the sleigh's own bounds.
        guard x + 220 >= range.lowerBound, x - 100 <= range.upperBound else { return }
        let id = ObjectIdentifier(sprite)
        visible.insert(id)
        let copy = copies[id] ?? CALayer()
        if copy.superlayer !== parent {
            parent.addSublayer(copy)
            copies[id] = copy
        }
        update(copy, from: sprite)
        copy.position.x -= range.lowerBound
    }

    private func update(_ copy: CALayer, from sprite: CALayer) {
        copy.name = sprite.name
        copy.bounds = sprite.bounds
        copy.anchorPoint = sprite.anchorPoint
        copy.position = sprite.position
        copy.zPosition = sprite.zPosition
        copy.transform = sprite.transform
        copy.contents = sprite.contents
        copy.opacity = sprite.opacity
        copy.isHidden = sprite.isHidden
        let parts = sprite.sublayers ?? []
        if (copy.sublayers?.count ?? 0) != parts.count {
            copy.sublayers = parts.map { _ in CALayer() }
        }
        for (part, original) in zip(copy.sublayers ?? [], parts) {
            update(part, from: original)
        }
    }

    func finishFrame() {
        for id in copies.keys where !visible.contains(id) {
            copies.removeValue(forKey: id)?.removeFromSuperlayer()
        }
        visible.removeAll(keepingCapacity: true)
    }
}
