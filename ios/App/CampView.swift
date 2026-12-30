import SpriteKit
import SwiftUI

/// Camp: the party on the road in the region's painting, the stage being
/// worked on, the way on and today's study always at hand below, and
/// further down the page the day, the party and every other part of the game.
struct CampView: View {
    /// Opens the 3D game; nil when this build carries none.
    var playChapter: (() -> Void)?
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var today: Today?
    @State private var todayFailed: String?
    @State private var inSight = true // the weather rests under the screens camp leads to

    var body: some View {
        Group {
            switch engine.status {
            case .opening:
                ProgressView("Opening the journey…")
            case .failed(let message):
                ContentUnavailableView("Camp didn't open", systemImage: "tent", description: Text(message))
            case .ready(let camp):
                GeometryReader { geo in
                    ZStack {
                        PilgrimBackdrop(share: share(geo), onTheParty: true, fade: 64)
                        TermAir(term: camp.term, shown: inSight)
                        page(camp, height: geo.size.height)
                    }
                }
                .foregroundStyle(Theme.ink)
            }
        }
        .onAppear { inSight = true }
        .onDisappear { inSight = false }
        .task(id: engine.status) { await loadToday() }
        .navigationTitle("营地 Camp")
        .paintedBar()
        .toolbar {
            if case .ready(let camp) = engine.status {
                ToolbarItem(placement: .topBarLeading) {
                    Button { Speaker.chinese(readAloud(camp)) } label: { Image(systemName: "speaker.wave.2") }
                        .accessibilityLabel("Read camp aloud")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { SettingsView() } label: { Image(systemName: "gearshape") }
                    .accessibilityLabel("Settings")
            }
        }
        .navigationDestination(for: Paper.self) { PaperView(paper: $0) }
        .navigationDestination(for: Door.self) { door in
            switch door {
            case .study: StudyView()
            case .read: ReadingListView()
            case .road: RoadView()
            case .talk: TalkView()
            case .towns: TownListView()
            case .lookup: LookupView()
            case .radicals: RadicalsView()
            case .festival: FestivalView()
            case .log: JourneyLogView()
            }
        }
        .lookupDestinations()
    }

    /// A failed refresh keeps the panel as it was, and says why.
    private func loadToday() async {
        guard case .ready = engine.status else { return }
        do {
            today = try await engine.today()
            todayFailed = nil
        } catch {
            todayFailed = error.localizedDescription
        }
    }

    /// Camp's Chinese, as one passage to read aloud.
    private func readAloud(_ camp: Camp) -> String {
        var parts = ["今天是\(camp.term)。"]
        if let s = camp.stage { parts.append("第\(s.number)难，\(s.name)，在\(s.location)。") }
        parts.append("\(camp.party.joined(separator: "、"))在路上。")
        return parts.joined()
    }

    /// Where the page starts below the bar. On a small phone that is higher,
    /// for the 3D game's door to clear the tiles at the foot.
    private func gap(_ height: CGFloat) -> CGFloat {
        if typeSize.isAccessibilitySize { return height * 0.2 }
        return min(height * 0.43, playChapter == nil ? height : max(height * 0.3, height - 376))
    }

    /// The painting ends where the page starts, so the travellers' feet, low
    /// in it, stay clear of the mist.
    private func share(_ geo: GeometryProxy) -> CGFloat {
        let top = geo.safeAreaInsets.top, screen = geo.size.height + top + geo.safeAreaInsets.bottom
        return typeSize.isAccessibilitySize ? 0.54 : (gap(geo.size.height) + top + 8) / max(1, screen)
    }

    private func page(_ camp: Camp, height: CGFloat) -> some View {
        let large = typeSize.isAccessibilitySize
        let gap = gap(height)
        return VStack(spacing: 0) {
            ScrollView {
                ZStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 24) {
                        if large { chips(camp) }
                        VStack(alignment: .leading, spacing: 14) {
                            if let stage = camp.stage { StageBlock(stage: stage) }
                            if let playChapter { PlayChapter(play: playChapter) }
                            if large { ways(camp) }
                        }
                        VStack(alignment: .leading, spacing: 14) {
                            if let today { TodayPanel(today: today) }
                            if let todayFailed { LoadNote(what: "Today's panel", message: todayFailed) { await loadToday() } }
                            IncenseRow()
                        }
                        party(camp)
                        CampFightsPanel()
                        MistSection(title: "见闻 Along the way") { door(.festival); door(.log) }
                        MistSection(title: "工具书 Reference") { door(.lookup); door(.radicals) }
                        ChecksPanel()
                        papers(camp)
                        ProgressSection()
                    }
                    .onMist(gap: gap)
                    if !large { chips(camp).padding(.horizontal, 20).padding(.top, 12) }
                }
            }
            .refreshable { await engine.refresh() }
            .fadesBelowBar()
            .overlay(alignment: .bottom) {
                // Rows melt away above the tiles instead of being cut.
                if !large { Theme.fade.frame(height: 28).allowsHitTesting(false).accessibilityHidden(true) }
            }
            if !large {
                ways(camp)
                    .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 12)
                    .background(Theme.mist)
            }
        }
    }

    /// The solar term, the streak and the purse, on the painting's sky.
    private func chips(_ camp: Camp) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { term(camp); Spacer(minLength: 0); purse(camp) }
            VStack(alignment: .leading, spacing: 8) { term(camp); purse(camp) }
        }
        .font(.footnote.weight(.semibold))
    }

    private func term(_ camp: Camp) -> some View {
        Text("\(camp.term) \(camp.termEnglish)").modifier(Chip())
            .accessibilityLabel("Solar term: \(camp.term) \(camp.termEnglish)")
    }

    private func purse(_ camp: Camp) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                Text("\(camp.streak)").accessibilityIdentifier("camp.streak")
                Text(camp.streak == 1 ? "day" : "days")
            }
            Text("\(camp.tongqian) 铜钱")
        }
        .monospacedDigit()
        .modifier(Chip())
    }

    /// The road, and the day's four usual places: four tiles in a row, or
    /// two at large text.
    private func ways(_ camp: Camp) -> some View {
        VStack(spacing: 10) {
            NavigationLink(value: Door.road) { Text("上路 Walk on") }
                .buttonStyle(WideButton())
                .accessibilityIdentifier("door.road")
            if typeSize >= .xxLarge {
                VStack(spacing: 8) {
                    HStack(spacing: 8) { study(camp); tile(.read, "读", "Read") }
                    HStack(spacing: 8) { tile(.towns, "城镇", "Towns"); tile(.talk, "谈", "Talk") }
                }
            } else {
                HStack(spacing: 8) { study(camp); tile(.read, "读", "Read"); tile(.towns, "城镇", "Towns"); tile(.talk, "谈", "Talk") }
            }
        }
        .fixedSize(horizontal: false, vertical: true) // the tiles share one height
    }

    private func tile(_ door: Door, _ chinese: String, _ english: String) -> some View {
        NavigationLink(value: door) { CampTile(chinese: chinese, english: english) }
            .buttonStyle(RowButton())
            .accessibilityLabel(door.title)
            .accessibilityHint(door.subtitle)
            .accessibilityIdentifier("door.\(door.rawValue)")
    }

    /// Study's tile counts the cards due, which stay a text of their own
    /// for VoiceOver.
    private func study(_ camp: Camp) -> some View {
        let new = camp.newLeft ?? 0
        return tile(.study, "复习", "Study")
            .overlay(alignment: .bottom) {
                HStack(spacing: 3) {
                    Text("\(camp.due)").accessibilityIdentifier("camp.due")
                    Text("due").accessibilityLabel(new > 0 ? "cards due, \(new) new" : "cards due")
                }
                .font(.caption.weight(.semibold).monospacedDigit()).foregroundStyle(Theme.deepCinnabar)
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.bottom, 8)
                .allowsHitTesting(false)
            }
    }

    private func party(_ camp: Camp) -> some View {
        MistSection(title: "师徒 The party") {
            VStack(alignment: .leading, spacing: 2) {
                Text(camp.party.joined(separator: " · ")).font(.body)
                Text("Lv \(camp.level) · \(camp.rank) \(camp.rankEnglish)").font(.footnote.weight(.semibold)).foregroundStyle(Theme.deepJade)
                Text("\(count(camp.learned, "character")) learned, \(camp.mastered) mastered")
                    .font(.footnote).foregroundStyle(Theme.soft)
            }
            .padding(.vertical, 4)
            PartyDoors()
        }
    }

    private func papers(_ camp: Camp) -> some View {
        MistSection(title: "营火边 By the fire") {
            CampFire(party: camp.party, term: camp.term).padding(.vertical, 6)
            ForEach(Paper.allCases) { p in
                NavigationLink(value: p) { MistRow(title: p.title, detail: p.detail, symbol: p.symbol, leads: true) }
                    .buttonStyle(RowButton())
                    .accessibilityIdentifier("paper.\(p.rawValue)")
            }
        }
    }

    private func door(_ door: Door) -> some View {
        NavigationLink(value: door) { MistRow(title: door.title, detail: door.subtitle, symbol: door.symbol, leads: true) }
            .buttonStyle(RowButton())
            .accessibilityIdentifier("door.\(door.rawValue)")
    }
}

/// One of the four places on camp's foot, with room under its name for a
/// count.
private struct CampTile: View {
    let chinese: String
    let english: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 2) {
            Text(chinese).font(typeSize.isAccessibilitySize ? .title3.bold() : Theme.heading(20))
            Text(english).font(.caption.weight(.semibold))
            Text(" ").font(.caption)
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 6).padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(Theme.tile, in: .rect(cornerRadius: 14))
        .contentShape(.rect(cornerRadius: 14))
    }
}

/// Words on a painting, on a pale capsule.
private struct Chip: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(.horizontal, 12).padding(.vertical, 7)
            .background(Theme.mist.opacity(0.85), in: .rect(cornerRadius: 16))
    }
}

/// The solar term's weather drifting over camp's painting: snow in deep
/// winter, rain, petals or leaves. Nothing on a clear day, or with Reduce
/// Motion on.
private struct TermAir: View {
    let term: String
    let shown: Bool

    var body: some View {
        if let weather = TermWeather(term: term), !Motion.reduced {
            Sky(weather: weather, shown: shown).id(term)
        }
    }

    private struct Sky: View {
        let shown: Bool
        @State private var scene: AirScene

        init(weather: TermWeather, shown: Bool) {
            self.shown = shown
            _scene = State(wrappedValue: AirScene(weather: weather))
        }

        var body: some View {
            SpriteView(scene: scene, isPaused: !shown, options: [.allowsTransparency])
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Weather alone, on nothing.
final class AirScene: SKScene {
    private let weather: TermWeather

    init(weather: TermWeather) {
        self.weather = weather
        super.init(size: CGSize(width: 390, height: 760))
        scaleMode = .resizeFill
        backgroundColor = .clear
        fall()
    }

    required init?(coder: NSCoder) { fatalError("AirScene is made in code") }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if size != oldSize { fall() }
    }

    private func fall() {
        removeAllChildren()
        guard size.width > 0, size.height > 0 else { return }
        addChild(weather.emitter(over: size))
    }
}

/// Camp's Today panel: the day against the goal, the bounties, the
/// festival, the solar term and the Inner Demon, as on the Mac.
private struct TodayPanel: View {
    let today: Today

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今天 Today").font(Theme.heading(18))
            HStack {
                ProgressView(value: Double(min(today.reviewed, today.dailyGoal)), total: Double(max(today.dailyGoal, 1)))
                    .tint(Theme.deepJade)
                Text("\(today.reviewed)/\(today.dailyGoal) reviewed").font(.footnote.monospacedDigit()).fixedSize()
            }
            if today.reviewed > 0 {
                Text("\(today.correct * 100 / today.reviewed)% right").font(.footnote).foregroundStyle(Theme.soft)
            }
            ForEach(today.bounties, id: \.text) { b in
                HStack(alignment: .firstTextBaseline) {
                    Image(systemName: b.done ? "checkmark.circle.fill" : "circle").foregroundStyle(b.done ? Theme.deepJade : Theme.soft)
                    Text(b.text).font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(b.done ? "+\(b.pay) 铜钱" : "\(b.have)/\(b.target)").font(.caption.monospacedDigit()).foregroundStyle(Theme.soft).fixedSize()
                }
            }
            Text(today.shields > 0 ? "All three bounties earn a streak shield · \(today.shields) held" : "All three bounties earn a streak shield")
                .font(.caption).foregroundStyle(Theme.soft)
            line("节气", "\(today.term.starts ? "今日" : "")\(today.term.name) \(today.term.english)", today.term.text + weather)
            if let f = today.festival {
                line("节日", f.on ? "\(f.name)快乐！ \(f.english)" : "\(f.name) \(f.english)", f.on ? "Today" : "In \(f.days) day\(f.days == 1 ? "" : "s")")
            }
            line("心魔", today.missed >= today.demonWakes ? "The Inner Demon wakes" : "The Inner Demon sleeps",
                 today.missed >= today.demonWakes ? "\(today.missed) words you missed this week" : "\(today.missed) of \(today.demonWakes) missed words this week wake it")
        }
    }

    private var weather: String {
        switch today.term.weather {
        case "cold": " · cold: the party eats more"
        case "heat": " · hot: the party drinks more"
        case "rain": " · rain fills the gourds"
        default: ""
        }
    }

    private func line(_ label: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(label).font(.caption.bold()).foregroundStyle(Theme.deepOchre)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline)
                Text(detail).font(.caption).foregroundStyle(Theme.soft)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Where progress is kept: syncing with the Mac, and exporting it.
private struct ProgressSection: View {
    @Environment(Engine.self) private var engine
    @State private var exported: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("进度 Progress").font(Theme.heading(18))
            Text(syncLine).font(.footnote).foregroundStyle(Theme.soft)
            if !Account.server.isEmpty { ContentStatus() }
            HStack {
                Button("Sync now") { Task { await engine.syncNow() } }
                Button("Export") {
                    Task {
                        do {
                            let dir = try await engine.export()
                            exported = "Exported to Files › On My \(UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone") › 推老师 › \(dir.lastPathComponent)"
                        } catch {
                            exported = "Couldn't export: \(error.localizedDescription)"
                        }
                    }
                }
            }
            .buttonStyle(OutlineButton())
            if let exported { Text(exported).font(.footnote).foregroundStyle(Theme.soft) }
        }
    }

    private var syncLine: String {
        switch engine.sync {
        case .never: "Not synced with the Mac yet."
        case .off(let why): why
        case .synced(let at): "Synced with your other devices \(at.formatted(.relative(presentation: .named)))."
        case .failed(let why): why
        }
    }
}

/// "1 character", "2 characters".
private func count(_ n: Int, _ noun: String) -> String {
    "\(n) \(noun)\(n == 1 ? "" : "s")"
}

/// The stage being worked on, large on the mist.
private struct StageBlock: View {
    let stage: Camp.Stage
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("第\(stage.number)难 · \(stage.region)").font(.footnote.weight(.semibold)).foregroundStyle(Theme.deepCinnabar)
            Text(stage.name).font(typeSize.isAccessibilitySize ? .title.bold() : Theme.heading(32)).accessibilityAddTraits(.isHeader)
            Text(stage.english).font(.callout)
            Text("Facing \(stage.demon) \(stage.demonEnglish) at \(stage.location)")
                .font(.footnote).foregroundStyle(Theme.soft)
        }
    }
}

/// The door back into the playable chapter.
private struct PlayChapter: View {
    let play: () -> Void

    var body: some View {
        Button(action: play) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("西游记").font(Theme.heading(20))
                    Text("Play Journey to the West").font(.footnote.weight(.semibold))
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: "play.circle.fill").font(.title).accessibilityHidden(true)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .frame(minHeight: 56)
            .foregroundStyle(.white)
            .background(Theme.deepJade, in: .rect(cornerRadius: 16))
            .contentShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(RowButton())
        .accessibilityIdentifier("camp.chapter")
    }
}

/// The places camp leads to.
enum Door: String, CaseIterable, Identifiable, Hashable {
    case study, read, road, talk, towns, lookup, radicals, festival, log

    var id: Self { self }

    var title: String {
        switch self {
        case .study: "复习 Study"
        case .read: "读 Read"
        case .road: "上路 The road"
        case .talk: "谈 Talk with Claude"
        case .towns: "城镇 Towns"
        case .lookup: "查 Look up"
        case .radicals: "部首 Radicals"
        case .festival: "节日 Festivals"
        case .log: "西游记 Journey log"
        }
    }

    var subtitle: String {
        switch self {
        case .study: "Today's reviews and new words"
        case .read: "Readings and the journey's episodes, glossed word by word"
        case .road: "Walk the region to the next tribulation"
        case .talk: "The tutor's chat, and sparring with the party"
        case .towns: "The inn, the store, notices, riddles and errands"
        case .lookup: "Grammar, words and characters in the wiki, by Chinese, pinyin or English"
        case .radicals: "Radical families: what each means and the characters built from it"
        case .festival: "The festival on now or next: its story, words and questions"
        case .log: "The demons of the road west, and the stories unlocked"
        }
    }

    var symbol: String {
        switch self {
        case .study: "rectangle.stack"
        case .read: "book"
        case .road: "map"
        case .talk: "bubble.left.and.bubble.right"
        case .towns: "building.columns"
        case .lookup: "magnifyingglass"
        case .radicals: "square.grid.3x3"
        case .festival: "sparkles"
        case .log: "books.vertical"
        }
    }
}
