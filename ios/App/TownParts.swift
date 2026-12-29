import SwiftUI

/// A row on a town's page: what it is, a line on it, and for a notice how
/// it stands.
struct TownRow: View {
    let title: String
    let detail: String
    var symbol: String?
    var status: String?
    var done = false
    var leads = false // to a screen of its own

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                if let symbol { Image(systemName: symbol).foregroundStyle(Theme.deepJade).frame(width: 28).accessibilityHidden(true) }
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

/// A service at the inn or the store: its name, and what it costs.
struct TownTile: View {
    let chinese: String
    let english: String
    let price: String

    var body: some View {
        VStack(spacing: 2) {
            Text(chinese).font(Theme.heading(20))
            Text(english).font(.caption.weight(.semibold))
            Text(price).font(.caption).foregroundStyle(Theme.soft)
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 6).padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Theme.tile, in: .rect(cornerRadius: 14))
        .contentShape(.rect(cornerRadius: 14))
    }
}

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
