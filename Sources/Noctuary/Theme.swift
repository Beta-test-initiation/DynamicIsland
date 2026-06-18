import SwiftUI

// MARK: - Grounds (colour fields)

enum Ground: String, CaseIterable {
    case crimson, parchment, rose
}

struct Palette {
    let g1, g2: Color
    let ink, dim, hair: Color
    let script, seal: Color
    let paper, paperInk, paperDim: Color
    let statueBlend: BlendMode
    let statueOpacity: Double
}

extension Ground {
    var palette: Palette {
        switch self {
        case .crimson:
            return Palette(
                g1: Color(hex: 0x5e1d16), g2: Color(hex: 0x380f0c),
                ink: Color(hex: 0xefe5cf), dim: Color(hex: 0xc7a98c), hair: Color(hex: 0xefe5cf).opacity(0.26),
                script: Color(hex: 0xecd9b0), seal: Color(hex: 0xc5402b),
                paper: Color(hex: 0xefe5cf).opacity(0.07), paperInk: Color(hex: 0xefe5cf), paperDim: Color(hex: 0xb79a7e),
                statueBlend: .screen, statueOpacity: 0.95)
        case .parchment:
            return Palette(
                g1: Color(hex: 0xe6dabd), g2: Color(hex: 0xcbbc96),
                ink: Color(hex: 0x322619), dim: Color(hex: 0x796344), hair: Color(hex: 0x322619).opacity(0.22),
                script: Color(hex: 0x26356f), seal: Color(hex: 0x7c2417),
                paper: Color(hex: 0xfffcf4).opacity(0.5), paperInk: Color(hex: 0x322619), paperDim: Color(hex: 0x8a755a),
                statueBlend: .multiply, statueOpacity: 0.92)
        case .rose:
            return Palette(
                g1: Color(hex: 0xedd2cd), g2: Color(hex: 0xd3aaa8),
                ink: Color(hex: 0x3a2120), dim: Color(hex: 0x855e5c), hair: Color(hex: 0x3a2120).opacity(0.20),
                script: Color(hex: 0x2b3a8c), seal: Color(hex: 0x9c3b2c),
                paper: Color(hex: 0xfffbf7).opacity(0.55), paperInk: Color(hex: 0x3a2120), paperDim: Color(hex: 0x94706e),
                statueBlend: .multiply, statueOpacity: 0.82)
        }
    }
}

extension Color {
    init(hex: UInt) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255,
                  opacity: 1)
    }
}

// MARK: - Fonts (all ship with macOS, so the app matches the mockup exactly)

enum NFont {
    static func didot(_ s: CGFloat) -> Font { .custom("Didot", size: s) }
    static func snell(_ s: CGFloat) -> Font { .custom("SnellRoundhand-Black", size: s) }
    static func tech(_ s: CGFloat) -> Font { .custom("HelveticaNeue", size: s) }
    static func serif(_ s: CGFloat) -> Font { .custom("Hoefler Text", size: s) }
    static func serifItalic(_ s: CGFloat) -> Font { .custom("HoeflerText-Italic", size: s) }
}

// MARK: - Roman numerals

func roman(_ n: Int) -> String {
    guard n > 0 else { return "—" }
    let vals: [(Int, String)] = [(1000, "M"), (900, "CM"), (500, "D"), (400, "CD"),
                                 (100, "C"), (90, "XC"), (50, "L"), (40, "XL"),
                                 (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")]
    var x = n, r = ""
    for (v, s) in vals { while x >= v { r += s; x -= v } }
    return r
}

// MARK: - Shapes & motion (Emil Kowalski principles: drawer spring, blur-masked rise, scale-on-press)

struct BottomRounded: Shape {
    var radius: CGFloat
    var animatableData: CGFloat {
        get { radius }
        set { radius = newValue }
    }
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = min(radius, rect.height / 2, rect.width / 2)
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - r, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - r), control: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct Rise: ViewModifier {
    let delay: Double
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 9)
            .blur(radius: shown ? 0 : 3)
            .onAppear { withAnimation(.easeOut(duration: 0.5).delay(delay)) { shown = true } }
    }
}

extension View {
    func rise(_ d: Double = 0) -> some View { modifier(Rise(delay: d)) }
}

struct Stamp: ViewModifier {
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(shown ? 1 : 1.5)
            .rotationEffect(.degrees(shown ? 0 : -12))
            .opacity(shown ? 1 : 0)
            .blur(radius: shown ? 0 : 3)
            .onAppear { withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { shown = true } }
    }
}
