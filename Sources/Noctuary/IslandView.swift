import SwiftUI

struct IslandView: View {
    @ObservedObject var state: AppState
    @State private var hoverInscribe = false

    private var pal: Palette { state.ground.palette }
    private var expanded: Bool { state.phase != .idle }

    private var cardW: CGFloat { expanded ? 560 : state.notchWidth }
    private var cardH: CGFloat {
        switch state.phase {
        case .idle:                 return state.topInset
        case .nudge, .sealed:       return 240
        case .writing:              return 372
        case .todos:                return 330
        }
    }
    private var corner: CGFloat { expanded ? 22 : 6 }

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear
            cardForPhase
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: state.phase)
    }

    @ViewBuilder private var cardForPhase: some View {
        if state.phase == .todos {
            TodoView(state: state)
                .frame(width: 470, height: 330, alignment: .top)
                .shadow(color: .black.opacity(0.28), radius: 18, x: 0, y: 12)
                .transition(.scale(scale: 0.97, anchor: .top).combined(with: .opacity))
        } else {
            ideaCard
        }
    }

    private var ideaCard: some View {
        ZStack(alignment: .topLeading) {
            if expanded {
                RadialGradient(gradient: Gradient(colors: [pal.g1, pal.g2]),
                               center: UnitPoint(x: 0.78, y: 0.22),
                               startRadius: 8, endRadius: cardW * 1.05)
            } else {
                Color.clear
            }

            if expanded, let img = state.statue {
                statueLayer(img)
                vignette
                grain
            }

            content

            if expanded && state.phase != .sealed { closeButton }
            if state.phase == .sealed { sealedOverlay }
        }
        .frame(width: cardW, height: cardH, alignment: .top)
        .clipShape(BottomRounded(radius: corner))
        .overlay(BottomRounded(radius: corner).stroke(pal.hair, lineWidth: expanded ? 1 : 0))
        .shadow(color: .black.opacity(0.5), radius: 22, x: 0, y: 16)
        .animation(.spring(response: 0.5, dampingFraction: 0.82), value: state.phase)
        .contentShape(Rectangle())
        .onTapGesture { if state.phase == .idle { state.captureNow() } }
    }

    // MARK: - Layers

    private func statueLayer(_ img: NSImage) -> some View {
        Image(nsImage: img)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: cardW * 0.6, height: cardH * 1.2)
            .grayscale(1).contrast(1.07).brightness(0.03)
            .opacity(state.phase == .writing ? pal.statueOpacity * 0.3 : pal.statueOpacity)
            .blendMode(pal.statueBlend)
            .mask(
                RadialGradient(gradient: Gradient(stops: [
                    .init(color: .black, location: 0.0),
                    .init(color: .black, location: 0.42),
                    .init(color: .clear, location: 0.96)
                ]), center: UnitPoint(x: 0.64, y: 0.4), startRadius: 4, endRadius: cardW * 0.42)
            )
            .frame(width: cardW, height: cardH, alignment: .topTrailing)
            .offset(x: 16, y: -6)
            .allowsHitTesting(false)
    }

    private var vignette: some View {
        RadialGradient(gradient: Gradient(colors: [.clear, .black.opacity(0.28)]),
                       center: UnitPoint(x: 0.3, y: 0.3),
                       startRadius: cardW * 0.2, endRadius: cardW * 0.8)
            .allowsHitTesting(false)
    }

    @ViewBuilder private var grain: some View {
        if let g = Grain.image {
            Image(nsImage: g)
                .resizable(resizingMode: .tile)
                .opacity(0.09)
                .blendMode(.overlay)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Content per phase

    @ViewBuilder private var content: some View {
        switch state.phase {
        case .idle:    idleContent
        case .nudge:   nudgeContent
        case .writing: writingContent
        case .sealed, .todos: Color.clear
        }
    }

    // Idle is invisible — it lives behind the physical notch and shows nothing on the wallpaper.
    private var idleContent: some View { Color.clear }

    private var nudgeContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            topline.rise(0)
            Text(romanDate()).font(NFont.didot(12)).tracking(3).foregroundColor(pal.dim)
                .padding(.top, 13).rise(0.05)
            headline.padding(.top, 4).rise(0.1)
            Text("\(state.streak > 0 ? roman(state.streak) : "—") NIGHTS KEPT · GOOD OR ILL")
                .font(NFont.tech(8)).tracking(2.4).foregroundColor(pal.dim)
                .padding(.top, 14).rise(0.16)
            Spacer(minLength: 6)
            HStack(alignment: .bottom) {
                Button { state.beginWriting() } label: {
                    HStack(spacing: 8) {
                        Text("BEGIN THE ENTRY").font(NFont.tech(9.5)).tracking(2.8)
                        Text("→").font(NFont.tech(11))
                    }
                    .foregroundColor(pal.ink)
                    .padding(.bottom, 3)
                    .overlay(Rectangle().frame(height: 1).foregroundColor(pal.ink), alignment: .bottom)
                }
                .buttonStyle(Pressable())
                Spacer()
                barcode
            }
            .rise(0.2)
        }
        .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 16)
        .frame(maxWidth: 330, maxHeight: .infinity, alignment: .topLeading)
    }

    private var writingContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            topline.rise(0)
            Text(state.prompt).font(NFont.serifItalic(13)).foregroundColor(pal.dim)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 9).rise(0.04)
            field.padding(.top, 11).rise(0.08)
            sparks.padding(.top, 11).rise(0.12)
            tagsRow.padding(.top, 11).rise(0.15)
            inscribeButton.padding(.top, 13).rise(0.19)
            Text("SAVED TO OBSIDIAN · STARTUP_IDEAS")
                .font(NFont.tech(7.5)).tracking(1.8).foregroundColor(pal.dim)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 9).rise(0.22)
        }
        .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Pieces

    private var topline: some View {
        HStack(spacing: 8) {
            Text("NOCTUARY").font(NFont.didot(10)).tracking(2.8)
                .scaleEffect(x: 1, y: 1.1).foregroundColor(pal.ink)
            Rectangle().frame(height: 1).foregroundColor(pal.hair)
            Text("No. \(roman(state.store.totalCount() + 1))")
                .font(NFont.tech(8.5)).tracking(2.2).foregroundColor(pal.dim)
        }
    }

    private var headline: some View {
        ZStack(alignment: .topLeading) {
            Text("THE\nHOUR")
                .font(NFont.didot(38)).foregroundColor(pal.ink)
                .scaleEffect(x: 0.97, y: 1.12, anchor: .topLeading)
            Text(state.scriptWord)
                .font(NFont.snell(36)).foregroundColor(pal.script)
                .rotationEffect(.degrees(-7))
                .offset(x: 78, y: 30)
        }
    }

    private var barcode: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(0..<22, id: \.self) { i in
                Rectangle().frame(width: 1.5, height: CGFloat(5 + (i * 37 % 12)))
            }
        }
        .foregroundColor(pal.ink)
        .opacity(0.55)
    }

    private var field: some View {
        ZStack(alignment: .topLeading) {
            if state.draft.isEmpty {
                Text("Tonight I imagined…")
                    .font(NFont.serifItalic(14.5)).foregroundColor(pal.paperDim)
                    .padding(.horizontal, 13).padding(.vertical, 12)
                    .allowsHitTesting(false)
            }
            TextEditor(text: $state.draft)
                .font(NFont.serif(14.5))
                .foregroundColor(pal.paperInk)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 9).padding(.vertical, 7)
                .frame(height: 74)
        }
        .background(pal.paper)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(pal.hair, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 2))
    }

    private var sparks: some View {
        HStack(spacing: 8) {
            ForEach(Rating.allCases, id: \.self) { r in
                Button { state.rating = r } label: {
                    VStack(spacing: 3) {
                        Text(r.title).font(NFont.didot(13))
                            .foregroundColor(state.rating == r ? pal.seal : pal.ink)
                        Text(r.sub.uppercased()).font(NFont.tech(8)).tracking(1.4)
                            .foregroundColor(pal.dim)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 7)
                    .overlay(RoundedRectangle(cornerRadius: 2)
                        .stroke(state.rating == r ? pal.seal : pal.hair, lineWidth: 1))
                }
                .buttonStyle(Pressable())
            }
        }
    }

    private var tagsRow: some View {
        HStack(spacing: 9) {
            Text("TAGS").font(NFont.tech(8)).tracking(2.6).foregroundColor(pal.dim)
            TextField("fintech, ai, marketplace…", text: $state.tags)
                .textFieldStyle(.plain)
                .font(NFont.serif(13)).foregroundColor(pal.ink)
                .padding(.bottom, 3)
                .overlay(Rectangle().frame(height: 1).foregroundColor(pal.hair), alignment: .bottom)
        }
    }

    private var inscribeButton: some View {
        Button { state.inscribe() } label: {
            Text("INSCRIBE · ENGRAVE TO THE VAULT")
                .font(NFont.tech(9.5)).tracking(3)
                .foregroundColor(hoverInscribe ? pal.g2 : pal.ink)
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(hoverInscribe ? pal.ink : Color.clear)
                .overlay(RoundedRectangle(cornerRadius: 2).stroke(pal.ink, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 2))
        }
        .buttonStyle(Pressable())
        .onHover { hoverInscribe = $0 }
    }

    private var closeButton: some View {
        VStack {
            HStack {
                Spacer()
                Button { state.dismiss() } label: {
                    Text("✕").font(NFont.tech(11)).foregroundColor(pal.dim)
                }
                .buttonStyle(Pressable())
            }
            Spacer()
        }
        .padding(.top, 8).padding(.trailing, 11)
    }

    private var sealedOverlay: some View {
        ZStack {
            RadialGradient(gradient: Gradient(colors: [pal.g1, pal.g2]),
                           center: UnitPoint(x: 0.78, y: 0.22),
                           startRadius: 8, endRadius: cardW)
            VStack(spacing: 11) {
                Text("N").font(NFont.didot(20)).foregroundColor(Color(hex: 0xf3e6d6))
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(pal.seal))
                    .modifier(Stamp())
                Text("Inscribed.").font(NFont.serifItalic(19)).foregroundColor(pal.ink)
                Text("UNTIL THE ELEVENTH HOUR").font(NFont.tech(8)).tracking(2.8).foregroundColor(pal.dim)
            }
        }
    }

    private func romanDate() -> String {
        let c = Calendar.current.dateComponents([.day, .month, .year], from: Date())
        return "\(roman(c.day ?? 1)) · \(roman(c.month ?? 1)) · \(roman(c.year ?? 2026))"
    }
}
