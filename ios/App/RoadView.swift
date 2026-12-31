import SpriteKit
import SwiftUI
import UIKit

/// The region the pilgrim walks, as the engine's Road() reports it. Tiles
/// are rows of letters: B blocked, R the road, G wild ground, T a town,
/// S a tribulation, E the door east, W the door west, C the crossing.
struct RoadMap: Decodable, Equatable, Sendable {
    struct Region: Decodable, Equatable, Sendable { let id: String; let name: String; let english: String; let terrain: String }
    struct Town: Decodable, Equatable, Sendable { let id: String; let name: String; let english: String; let x: Int; let y: Int }
    struct Stage: Decodable, Equatable, Sendable { let number: Int; let x: Int; let y: Int; let state: String }
    struct Crossing: Decodable, Equatable, Sendable { let kind: String; let name: String; let english: String; let x: Int; let y: Int; let crossed: Bool }

    let region: Region
    let width: Int
    let height: Int
    let tiles: [String]
    let towns: [Town]
    let stages: [Stage]
    let crossing: Crossing?
    let pos: RoadPoint
}

struct RoadPoint: Decodable, Equatable, Sendable { let x: Int; let y: Int }

/// What a step came to, as the engine's Step() reports it.
struct StepOutcome: Decodable, Equatable, Sendable {
    struct Name: Decodable, Equatable, Sendable { let id: String?; let name: String; let english: String }
    let kind: String // moved, blocked, town, tribulation, encounter, region, crossing, event or plot
    let text: String?
    let chinese: String?
    let stage: Int?
    let fight: Bool?
    let town: RoadMap.Town?
    let soldier: Name?
    let region: Name?
    let day: String?       // a day ended on this step, and what it brought
    let collapsed: Bool?   // the master collapsed and was carried back
    let event: RoadEvent?  // an event or the crossing, to choose
    let plot: RoadPlot?    // demons overheard, to answer
    let gate: RoadGate?    // the lair's grammar gate, to lay
    let pos: RoadPoint
}

extension StepOutcome {
    /// A banner of the app's own, where the engine said nothing.
    init(blocked text: String, at pos: RoadPoint) {
        self.init(kind: "blocked", text: text, chinese: nil, stage: nil, fight: nil, town: nil, soldier: nil, region: nil,
                  day: nil, collapsed: nil, event: nil, plot: nil, gate: nil, pos: pos)
    }

    /// What it brought that opens as a sheet, if anything.
    var sheet: RoadSheet? {
        if let event { return .event(event) }
        if let plot { return .plot(plot) }
        if let gate { return .gate(gate) }
        return nil
    }
}

/// The road: the region's painting across the top of the screen with its
/// road dotted over it, drawn by SpriteKit (RoadScene) and walked a cell at
/// a time by tapping a neighbouring cell, swiping, or the direction pad. The
/// camera keeps on the pilgrim. On the mist below, what is ahead, then the
/// region's name with the trail's day and supplies beside the pad. The day's
/// events, demons overheard, the region's crossing and the grammar gate
/// before its lair play as sheets (RoadSheets.swift). A soldier met on wild
/// ground, or the open tribulation, is fought full screen (BattleView), after
/// which the road and camp reload. A chapter's scene is read before its
/// battle, and its line of the record written after (ChapterView.swift). A
/// town walked into opens from the banner (TownView).
struct RoadView: View {
    @Environment(Engine.self) private var engine
    @State private var map: RoadMap?
    @State private var pos = RoadPoint(x: 0, y: 0)
    @State private var banner: StepOutcome?
    @State private var walking = false
    @State private var queued: [RoadPoint] = [] // steps asked for while one is under way
    @State private var trail: Trail?
    @State private var note: String? // the last day's news, or the last change to the trail
    @State private var sheet: RoadSheet?
    @State private var chapter: Chapter?
    @State private var fighting: BattleStart?
    @State private var fightNext = false // the scene read, its battle starts once the sheet is gone
    @State private var foughtStage = false
    @State private var error: String?
    @State private var scene = RoadScene(size: CGSize(width: 390, height: 400))

    var body: some View {
        Group {
            if let map {
                GeometryReader { geo in
                    let bar = geo.safeAreaInsets.top
                    // The map is as tall as the panel below leaves it, its topmost row, which nobody walks, under
                    // the bar. A cell is half as tall again as it is wide, as the paintings are drawn.
                    let tall = max(24, (geo.size.height - reserved) / CGFloat(map.height - 1))
                    let cell = CGSize(width: tall / 1.5, height: tall)
                    VStack(spacing: 0) {
                        board(map, cell: cell, headroom: max(0, bar - tall))
                            .frame(minHeight: 120, maxHeight: .infinity)
                        panel(map).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, -bar)
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge) // larger, the words leave the map no room
                .background(Theme.mist)
                .background(OwnSwipes())
                .foregroundStyle(Theme.ink)
            } else if let error {
                ContentUnavailableView("The road didn't open", systemImage: "map", description: Text(error))
            } else {
                ProgressView("Finding the road…")
            }
        }
        .navigationTitle("上路 The road")
        .paintedBar()
        .task { await load() }
        .sheet(item: $sheet, onDismiss: startStage) { s in
            Group {
                switch s {
                case .event(let e):
                    EventSheet(event: e, choose: { try await engine.choose($0) }, walkOn: walkOn)
                case .plot(let p):
                    PlotSheet(plot: p, answer: { try await engine.answer($0) }, walkOn: walkOn)
                case .gate(let g):
                    GateSheet(gate: g, lay: { try await engine.lay($0) }, write: { try await engine.gateWrite($0) },
                              tilesInstead: { try await engine.gateTilesInstead() }, walkOn: walkOn)
                case .scene(let c, let item, let fight):
                    ChapterSheet(chapter: c, item: item, fight: fight) {
                        fightNext = fight
                        sheet = nil
                        Task { await loadChapter() }
                    }
                case .line(let l):
                    RecordSheet(line: l) {
                        sheet = nil
                        Task { await loadChapter() }
                    }
                }
            }
            .environment(engine)
        }
        .fullScreenCover(item: $fighting, onDismiss: offerLine) { start in
            BattleView(start: start) {
                fighting = nil
                banner = nil
                await load() // a stage cleared, or carried back to town
                await engine.refresh()
            }
            .environment(engine)
        }
    }

    /// Height kept for the panel below the map at the usual text sizes; one
    /// that needs more covers some of the map, which then scrolls.
    private let reserved: CGFloat = 252

    private func load() async {
        do {
            let m = try await engine.road()
            map = m
            pos = m.pos
            await loadTrail()
            await loadChapter()
        } catch {
            self.error = error.localizedDescription
            if map != nil { banner = StepOutcome(blocked: "The road didn't load. \(error.localizedDescription)", at: pos) }
        }
    }

    /// A failed refresh keeps the trail as it was, and says why.
    private func loadTrail() async {
        do { trail = try await engine.trail() } catch {
            banner = StepOutcome(blocked: "The trail didn't load. \(error.localizedDescription)", at: pos)
        }
    }

    private func loadChapter() async {
        do { chapter = try await engine.chapter() } catch {
            banner = StepOutcome(blocked: "The chapter didn't load. \(error.localizedDescription)", at: pos)
        }
    }

    /// Reads the chapter's scene, if it is still to read.
    private func readChapter(fight: Bool) -> Bool {
        guard let chapter, let item = chapter.toRead else { return false }
        sheet = .scene(chapter, item, fight: fight)
        return true
    }

    /// The battle the scene led to, once its sheet is gone.
    private func startStage() {
        guard fightNext else { return }
        fightNext = false
        foughtStage = true
        fighting = .stage
    }

    /// A chapter just won asks for its line of the record.
    private func offerLine() {
        guard foughtStage else { return }
        foughtStage = false
        Task {
            await loadChapter()
            if sheet == nil, let line = chapter?.line { sheet = .line(line) }
        }
    }

    private func change(_ c: TrailChange) async {
        do {
            let t = try await engine.trail(c)
            (trail, note) = (t, t.note)
            if let p = t.pos { pos = p }
        } catch { banner = StepOutcome(blocked: error.localizedDescription, at: pos) }
    }

    /// Closes the sheet met: across the river once a way is chosen, past
    /// the gate, or on along the road.
    private func walkOn() {
        Task {
            do {
                let o = try await engine.walkOn()
                sheet = nil
                pos = o.pos
                banner = (o.text ?? "").isEmpty ? nil : o
                if map?.crossing.map({ !$0.crossed && $0.x == o.pos.x && $0.y == o.pos.y }) == true {
                    await load() // across: the crossing shows crossed
                } else {
                    await loadTrail()
                }
            } catch {
                banner = StepOutcome(blocked: error.localizedDescription, at: pos)
            }
        }
    }

    /// What lies below the map: what is ahead, then where the pilgrim is and
    /// how the trail goes, beside the pad.
    private func panel(_ map: RoadMap) -> some View {
        VStack(spacing: 10) {
            ahead.frame(maxWidth: .infinity, minHeight: 64)
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    header(map)
                    if let trail { TrailStrip(trail: trail, note: note) { c in Task { await change(c) } } }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                pad.fixedSize()
            }
        }
        .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
        .background(Theme.mist)
    }

    private func header(_ map: RoadMap) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(map.region.name).font(Theme.heading(24)).lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Button { Speaker.chinese(map.region.name) } label: {
                    Image(systemName: "speaker.wave.2").foregroundStyle(Theme.deepJade).frame(width: 44, height: 36).contentShape(.rect)
                }
                .accessibilityLabel("Read the region's name aloud")
            }
            Text(map.region.english).font(.footnote)
        }
    }

    // MARK: The map

    /// The region drawn by SpriteKit, the camera on the pilgrim: pale at
    /// the top for the bar's title, its last row melting into the mist.
    private func board(_ map: RoadMap, cell: CGSize, headroom: CGFloat) -> some View {
        SpriteView(scene: scene, options: [.allowsTransparency])
            .onChange(of: Board(map: map, cell: cell, pos: pos, headroom: headroom), initial: true) { _, b in
                scene.onStep = { walk($0, $1) }
                scene.show(b.map, cell: b.cell, pos: b.pos, headroom: b.headroom)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Map of \(map.region.english). Use the direction buttons to walk.")
            .accessibilityIdentifier("road.map")
            .overlay(alignment: .top) {
                LinearGradient(colors: [Theme.mist.opacity(0.9), Theme.mist.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 130).allowsHitTesting(false).accessibilityHidden(true)
            }
            .overlay(alignment: .bottom) {
                Theme.fade.frame(height: cell.height * 1.3).allowsHitTesting(false).accessibilityHidden(true)
            }
    }

    /// What the scene shows.
    private struct Board: Equatable {
        let map: RoadMap
        let cell: CGSize
        let pos: RoadPoint
        let headroom: CGFloat
    }

    // MARK: Walking

    /// Asks for one step; steps asked for quickly are taken in turn.
    private func walk(_ dx: Int, _ dy: Int) {
        guard map != nil else { return }
        queued.append(RoadPoint(x: dx, y: dy))
        guard !walking else { return }
        walking = true
        Task {
            while !queued.isEmpty { await take(queued.removeFirst()) }
            walking = false
        }
    }

    private func take(_ d: RoadPoint) async {
        do {
            let o = try await engine.step(dx: d.x, dy: d.y)
            pos = o.pos
            banner = ["moved", "event", "plot"].contains(o.kind) || o.gate != nil ? nil : o
            if o.kind == "region" {
                queued.removeAll() // the new region's map comes first
                await load()
            } else if o.day != nil || o.sheet != nil {
                await loadTrail()
            }
            if let day = o.day { note = day }
            if let next = o.sheet {
                queued.removeAll() // what the road brought comes first
                sheet = next
            }
            if o.collapsed == true, let day = o.day { banner = StepOutcome(blocked: day, at: o.pos) }
            if o.kind == "encounter", let s = o.soldier {
                Cue.encounter.play()
                scene.ambush()
                queued.removeAll()
                try? await Task.sleep(for: .milliseconds(400)) // the ambush shows before the fight
                fighting = .encounter(s.name)
            } else if o.kind == "tribulation", o.fight == true {
                queued.removeAll()
                if !readChapter(fight: true) {
                    foughtStage = true
                    fighting = .stage
                }
            }
            if ["town", "encounter", "region", "crossing", "event"].contains(o.kind), let zh = o.chinese { Speaker.chinese(zh) }
        } catch {
            banner = StepOutcome(blocked: error.localizedDescription, at: pos)
        }
    }

    /// What the last step came to, else the chapter, else how to walk.
    @ViewBuilder private var ahead: some View {
        if let b = banner {
            HStack(spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: symbol(b.kind)).foregroundStyle(tint(b.kind))
                    VStack(alignment: .leading, spacing: 2) {
                        if let s = b.soldier {
                            Text("\(s.name) \(s.english)").font(.headline)
                        }
                        Text(b.text ?? "").font(.subheadline)
                    }
                    Spacer(minLength: 0)
                    if let zh = b.chinese, !zh.isEmpty {
                        Button { Speaker.chinese(zh) } label: { Image(systemName: "speaker.wave.2").foregroundStyle(Theme.deepJade) }
                            .accessibilityLabel("Read it aloud")
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("road.banner")
                if b.kind == "town", let t = b.town {
                    NavigationLink { TownView(id: t.id, title: "\(t.name) \(t.english)") } label: { Text("Go in") }
                        .buttonStyle(StripButton(tint: Theme.cinnabar))
                        .accessibilityLabel("Go into \(t.name) \(t.english)")
                        .accessibilityIdentifier("road.enterTown")
                }
            }
            .modifier(RoadCard())
        } else if let chapter {
            ChapterStrip(chapter: chapter, read: { _ = readChapter(fight: false) }, write: { sheet = .line($0) })
        } else {
            Text("Tap the ground beside him, swipe, or use the arrows to walk.").font(.footnote).foregroundStyle(Theme.soft)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func symbol(_ kind: String) -> String {
        switch kind {
        case "blocked": "hand.raised"
        case "tribulation": "flame"
        case "encounter": "exclamationmark.triangle"
        case "crossing": "water.waves"
        case "town": "building.columns"
        default: "map"
        }
    }

    private func tint(_ kind: String) -> Color {
        switch kind {
        case "blocked", "crossing": Theme.slate
        case "tribulation", "encounter": Theme.deepCinnabar
        case "town": Theme.deepOchre
        default: Theme.deepJade
        }
    }

    /// The direction pad, for one step a press, round where he stands.
    private var pad: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                padButton("north", "chevron.up", 0, -1)
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
            }
            GridRow {
                padButton("west", "chevron.left", -1, 0)
                Text("\(pos.x), \(pos.y)")
                    .font(.caption.monospacedDigit()).foregroundStyle(Theme.soft).lineLimit(1).minimumScaleFactor(0.6)
                    .frame(width: 44, height: 44)
                    .accessibilityLabel("Position \(pos.x), \(pos.y)")
                    .accessibilityIdentifier("road.position")
                padButton("east", "chevron.right", 1, 0)
            }
            GridRow {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                padButton("south", "chevron.down", 0, 1)
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
            }
        }
    }

    private func padButton(_ name: String, _ symbol: String, _ dx: Int, _ dy: Int) -> some View {
        Button { walk(dx, dy) } label: {
            Image(systemName: symbol).font(.title3.bold()).foregroundStyle(Theme.deepJade)
                .frame(width: 46, height: 46)
                .background(Theme.tile, in: .rect(cornerRadius: 14))
                .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(RowButton())
        .accessibilityLabel("Walk \(name)")
        .accessibilityIdentifier("road.\(name)")
    }
}

/// A card on the mist under the road's map.
struct RoadCard: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(12)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(Theme.tile, in: .rect(cornerRadius: 16))
    }
}

/// The one thing to do on a RoadCard.
struct StripButton: ButtonStyle {
    var tint = Theme.deepJade

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
            .padding(.horizontal, 16).frame(minHeight: 44)
            .background(tint.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 14))
            .contentShape(.rect(cornerRadius: 14))
    }
}

/// Keeps a swipe east for walking: iOS 26 otherwise takes one from anywhere
/// on a screen as the way back. The swipe from the screen's edge still is.
private struct OwnSwipes: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Holder { Holder() }
    func updateUIViewController(_ holder: Holder, context: Context) {}

    final class Holder: UIViewController {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            goBack(false)
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            goBack(true)
        }

        private func goBack(_ on: Bool) {
            if #available(iOS 26, *) { navigationController?.interactiveContentPopGestureRecognizer?.isEnabled = on }
        }
    }
}

/// The region's road drawn over its painting: a dot for each cell of it,
/// fainter ones for the wild ground beside it, and discs for the
/// tribulations, the towns, the crossing and the doors. Without a painting,
/// the ground is filled in under them. RoadScene draws it once into a texture.
struct RoadMarks: View {
    let map: RoadMap
    let painted: Bool

    var body: some View {
        Canvas { ctx, size in
            let cell = CGSize(width: size.width / CGFloat(map.width), height: size.height / CGFloat(map.height))
            func centre(_ x: Int, _ y: Int) -> CGPoint { CGPoint(x: (CGFloat(x) + 0.5) * cell.width, y: (CGFloat(y) + 0.5) * cell.height) }
            func circle(_ at: CGPoint, _ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: r * 2, height: r * 2)) }
            func disc(_ x: Int, _ y: Int, _ mark: String, _ colour: Color) {
                let at = centre(x, y), r = cell.height * 0.36
                ctx.fill(circle(at, r), with: .color(colour))
                ctx.stroke(circle(at, r), with: .color(.white), lineWidth: max(2, r * 0.14))
                ctx.draw(Text(mark).font(.system(size: r * (mark.count > 1 ? 0.95 : 1.1), weight: .bold).monospacedDigit()).foregroundColor(.white), at: at)
            }
            let rows = map.tiles.map(Array.init)
            if !painted {
                for (y, row) in rows.enumerated() {
                    for (x, t) in row.enumerated() {
                        let r = CGRect(x: CGFloat(x) * cell.width, y: CGFloat(y) * cell.height, width: cell.width, height: cell.height)
                        ctx.fill(Path(r), with: .color(t == "B" ? Theme.slate.opacity(0.8) : Theme.jade.opacity(0.45)))
                    }
                }
            }
            for (y, row) in rows.enumerated() {
                for (x, t) in row.enumerated() where t != "B" {
                    let wild = t == "G", r = cell.height * (wild ? 0.05 : 0.1)
                    ctx.fill(circle(centre(x, y), r), with: .color(.white.opacity(wild ? 0.6 : 1)))
                    ctx.stroke(circle(centre(x, y), r), with: .color(Theme.ink.opacity(wild ? 0.35 : 0.9)), lineWidth: wild ? 0.7 : 1.5)
                }
            }
            for (y, row) in rows.enumerated() {
                for (x, t) in row.enumerated() where t == "E" || t == "W" { disc(x, y, t == "E" ? "→" : "←", Theme.deepOchre) }
            }
            if let c = map.crossing { disc(c.x, c.y, String(c.name.prefix(1)), c.crossed ? Theme.deepJade : Theme.slate) }
            for t in map.towns { disc(t.x, t.y, String(t.name.prefix(1)), Theme.deepOchre) }
            for s in map.stages { disc(s.x, s.y, "\(s.number)", stageColour(s.state)) }
        }
    }

    private func stageColour(_ state: String) -> Color {
        switch state {
        case "cleared": Theme.deepJade
        case "open": Theme.cinnabar
        default: Theme.slate
        }
    }
}
