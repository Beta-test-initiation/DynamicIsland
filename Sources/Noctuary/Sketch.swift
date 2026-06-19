import SwiftUI

// ── Conceptual-sketch toolkit: hand-drawn fonts, ink palette, and rough Path shapes ──

enum SFont {
    static func marker(_ s: CGFloat) -> Font { .custom("BradleyHandITCTT-Bold", size: s) }
    static func hand(_ s: CGFloat) -> Font { .custom("BradleyHandITCTT-Bold", size: s) }
    static func note(_ s: CGFloat) -> Font { .custom("Noteworthy-Light", size: s) }
    static func noteBold(_ s: CGFloat) -> Font { .custom("Noteworthy-Bold", size: s) }
}

enum Ink {
    static let ink    = Color(hex: 0x26221c)   // near-black pen
    static let paper  = Color(hex: 0xf2ece0)   // sketch paper
    static let pencil = Color(hex: 0x8c8578)   // light pencil
    static let faint  = Color(hex: 0xc3bbab)   // very faint guide
}

/// Deterministic per-shape jitter so strokes look hand-drawn but don't shimmer each frame.
func sketchJitter(_ seed: Int, _ k: Int, _ amp: CGFloat) -> CGFloat {
    var x = UInt32(truncatingIfNeeded: (seed &* 2654435761) ^ (k &* 40503) ^ 0x9e3779b9)
    x ^= x >> 15; x = x &* 0x2c1b3c6d; x ^= x >> 12; x = x &* 0x297a2d39; x ^= x >> 15
    return (CGFloat(x % 1000) / 1000.0 - 0.5) * 2 * amp
}

/// A wobbly rectangle outline — for the card border and the checkboxes.
struct RoughRect: Shape {
    var seed: Int = 1
    var amp: CGFloat = 1.6
    func path(in r: CGRect) -> Path {
        var p = Path()
        func corner(_ x: CGFloat, _ y: CGFloat, _ k: Int) -> CGPoint {
            CGPoint(x: x + sketchJitter(seed, k, amp), y: y + sketchJitter(seed, k + 100, amp))
        }
        let a = corner(r.minX, r.minY, 1)
        let b = corner(r.maxX, r.minY, 2)
        let c = corner(r.maxX, r.maxY, 3)
        let d = corner(r.minX, r.maxY, 4)
        func side(_ s: CGPoint, _ e: CGPoint, _ k: Int) {
            let m = CGPoint(x: (s.x + e.x) / 2 + sketchJitter(seed, k, amp * 1.5),
                            y: (s.y + e.y) / 2 + sketchJitter(seed, k + 50, amp * 1.5))
            p.addQuadCurve(to: e, control: m)
        }
        p.move(to: a)
        side(a, b, 10); side(b, c, 11); side(c, d, 12); side(d, a, 13)
        return p
    }
}

/// A scrappy check mark.
struct RoughCheck: Shape {
    var seed: Int = 1
    func path(in r: CGRect) -> Path {
        var p = Path()
        func j(_ k: Int) -> CGFloat { sketchJitter(seed, k, 0.9) }
        p.move(to: CGPoint(x: r.minX + r.width * 0.16 + j(1), y: r.minY + r.height * 0.55 + j(2)))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.42 + j(3), y: r.minY + r.height * 0.82 + j(4)))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.90 + j(5), y: r.minY + r.height * 0.16 + j(6)))
        return p
    }
}

/// A hand-drawn line — strikethroughs and penciled baselines.
struct RoughLine: Shape {
    var seed: Int = 1
    var amp: CGFloat = 1.2
    func path(in r: CGRect) -> Path {
        var p = Path()
        let y = r.midY
        let segs = 6
        p.move(to: CGPoint(x: r.minX, y: y + sketchJitter(seed, 0, amp)))
        for i in 1...segs {
            let x = r.minX + r.width * CGFloat(i) / CGFloat(segs)
            p.addLine(to: CGPoint(x: x, y: y + sketchJitter(seed, i, amp)))
        }
        return p
    }
}

/// Diagonal crosshatch fill for completed week-marks.
struct Hatch: Shape {
    var spacing: CGFloat = 4
    var cross: Bool = false
    func path(in r: CGRect) -> Path {
        var p = Path()
        var off = -r.height
        while off < r.width {
            p.move(to: CGPoint(x: r.minX + off, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX + off + r.height, y: r.minY))
            off += spacing
        }
        if cross {
            var o2: CGFloat = 0
            while o2 < r.width + r.height {
                p.move(to: CGPoint(x: r.minX + o2, y: r.minY))
                p.addLine(to: CGPoint(x: r.minX + o2 - r.height, y: r.maxY))
                o2 += spacing
            }
        }
        return p
    }
}
