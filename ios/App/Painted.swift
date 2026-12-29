import SwiftUI

/// A painting across the top of a screen, melting into the mist
/// that covers the rest: the full-screen paintings' look, for screens that
/// aren't a battle (BattlePainting). It holds still behind the keyboard.
struct PaintedBackdrop: View {
    /// The painting's name in the assets; bare mist until it is known.
    let painting: String?
    /// How much of the screen the painting takes, from the top.
    var share: CGFloat = 0.5

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                Theme.mist
                if let painting, let image = UIImage(named: painting) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height * share)
                        .clipped()
                        // Pale at the top, for the bar's title over dark skies.
                        .overlay(alignment: .top) {
                            LinearGradient(colors: [Theme.mist.opacity(0.9), Theme.mist.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 130)
                        }
                        .overlay(alignment: .bottom) { Theme.fade.frame(height: 110) }
                        .transition(.opacity)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// The backdrop of where the pilgrim stands: mist until the engine says,
/// or when it can't.
struct PilgrimBackdrop: View {
    var share: CGFloat = 0.5
    @Environment(Engine.self) private var engine
    @State private var region: String?

    var body: some View {
        PaintedBackdrop(painting: region.map { "vista-\($0)" }, share: share)
            .task {
                let here = try? await engine.road().region.id
                withAnimation(.easeOut(duration: 0.4)) { region = here }
            }
    }
}

extension View {
    /// The navigation bar over a painting: all but clear, with dark words.
    /// Shown, not hidden, because iOS keeps to the light scheme only on a
    /// bar that shows; a paler one's edge cuts a dark painting. The
    /// backdrop's own mist lies behind the title.
    func paintedBar() -> some View {
        preferredColorScheme(.light) // the mist and the paintings are light
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.mist.opacity(0.01), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
    }

    /// A scrolling page's words on mist that begins `gap` below its top and
    /// hides the painting as it scrolls up, melting into it over `fade`.
    func onMist(gap: CGFloat, fade: CGFloat = 48) -> some View {
        padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                VStack(spacing: 0) {
                    Theme.fade.frame(height: fade).allowsHitTesting(false) // what lies on the painting can be tapped
                    Theme.mist
                }
                .padding(.top, -fade)
            }
            .padding(.top, gap)
    }

    /// What scrolls fades out below the clear bar, and never runs under its title.
    func fadesBelowBar() -> some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 1) // or a scroll view reaches under the bar
            self
        }
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 20)
                Color.black.ignoresSafeArea(edges: .bottom)
            }
        }
    }
}

/// A row on a page of mist: what it is, a line on it, and at the end how it
/// stands.
struct MistRow: View {
    let title: String
    let detail: String
    var symbol: String?
    var status: String?
    var done = false
    var leads = false // to a screen of its own

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                if let symbol { Image(systemName: symbol).foregroundStyle(Theme.deepJade).frame(minWidth: 28).accessibilityHidden(true) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.caption).foregroundStyle(Theme.soft)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                if let status { Text(status).font(.caption.weight(.semibold)).foregroundStyle(done ? Theme.deepJade : Theme.deepOchre) }
                if leads { Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Theme.soft).accessibilityHidden(true) }
            }
            .padding(.vertical, 10)
            .frame(minHeight: 52)
            Rectangle().fill(Theme.ink.opacity(0.12)).frame(height: 1).accessibilityHidden(true)
        }
        .contentShape(.rect)
    }
}

/// A row that can be tapped. Closed, it reads as clearly as the others:
/// its symbol says why.
struct RowButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Something to do, on a tile at the foot of a page: its name, and what it
/// costs if it does.
struct MistTile: View {
    let chinese: String
    let english: String
    var price: String?

    var body: some View {
        VStack(spacing: 2) {
            Text(chinese).font(Theme.heading(20))
            Text(english).font(.caption.weight(.semibold))
            if let price { Text(price).font(.caption).foregroundStyle(Theme.soft) }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 6).padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Theme.tile, in: .rect(cornerRadius: 14))
        .contentShape(.rect(cornerRadius: 14))
    }
}

/// The one thing to do next: a wide cinnabar button.
struct WideButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold)).foregroundStyle(.white).multilineTextAlignment(.center)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Theme.cinnabar.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 16))
            .contentShape(.rect(cornerRadius: 16))
    }
}

/// A choice among a few, on a tile; the usual one stands out in jade.
struct TileButton: ButtonStyle {
    var usual = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(usual ? .white : Theme.ink)
            .background(usual ? Theme.deepJade : Theme.tile, in: .rect(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.rect(cornerRadius: 14))
    }
}

/// A choice on a dark panel; the first is pale, the others dim.
struct InkButton: ButtonStyle {
    var first = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold)).lineLimit(1)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 48)
            // One that can't be pressed keeps pale words, or they drown in the grey.
            .foregroundStyle(first && enabled ? Theme.ink : Theme.mist)
            .background(Theme.mist.opacity(first && enabled ? 0.92 : 0.18), in: .rect(cornerRadius: 14))
            .opacity(!enabled ? 0.55 : configuration.isPressed ? 0.7 : 1)
            .contentShape(.rect(cornerRadius: 14))
    }
}

/// Something to do on the side: an outline in jade.
struct OutlineButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold)).foregroundStyle(Theme.deepJade)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 48)
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.deepJade, lineWidth: 1.5))
            .opacity(!enabled ? 0.4 : configuration.isPressed ? 0.6 : 1)
            .contentShape(.rect(cornerRadius: 14))
    }
}
