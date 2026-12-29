import SwiftUI

extension View {
    /// A list on one of a town's own screens, under the top of the town's
    /// painting; where the pilgrim stands, for a screen of no one town.
    func townPage(_ town: String?) -> some View {
        GeometryReader { geo in
            ZStack {
                if let town { PaintedBackdrop(painting: "town-\(town)", share: 0.4) } else { PilgrimBackdrop(share: 0.4) }
                // A gate's dark beam lies behind the title: more mist over it.
                LinearGradient(stops: [.init(color: Theme.mist.opacity(0.6), location: 0), .init(color: Theme.mist.opacity(0.6), location: 0.7),
                                       .init(color: Theme.mist.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                    .frame(height: geo.safeAreaInsets.top + 40)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                scrollContentBackground(.hidden)
                    .contentMargins(.top, geo.size.height * 0.2, for: .scrollContent)
                    .fadesBelowBar()
            }
        }
        .foregroundStyle(Theme.ink)
        .tint(Theme.deepJade)
        .paintedBar()
    }
}
