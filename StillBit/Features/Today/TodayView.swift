import DeviceActivity
import StillBitCore
import StillBitDesign
import StillBitScreenTime
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var focusSpace

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    // First screen: greeting at the top, the photo in the middle, Focus pinned
                    // just above the tab bar. The rest starts below the fold.
                    VStack(alignment: .leading, spacing: 0) {
                        greeting
                        if model.license.trialEndsSoon(at: model.now) {
                            TrialReminder().padding(.top, Theme.Space.m)
                        }
                        Spacer(minLength: Theme.Space.xl)
                        Group {
                            if let session = model.runningSession {
                                ActiveSessionCard(session: session, namespace: focusSpace)
                            } else {
                                StartFocusCard(namespace: focusSpace)
                            }
                        }
                        .animation(Theme.Motion.animation(Theme.Motion.smooth, reduceMotion: reduceMotion),
                                   value: model.runningSession?.id)
                    }
                    .frame(minHeight: max(geo.size.height - Theme.Space.m, 0), alignment: .top)

                    // Below the fold.
                    ActiveBlocksSection()

                    // The report draws transparently on the glass, so no spinner behind it
                    // (it would show through once the stats are loaded).
                    DeviceActivityReport(.todaySummary, filter: ReportFilters.today())
                        .frame(height: 290)
                        .stillGlassCard(padding: 0)
                        .clipShape(.rect(cornerRadius: Theme.Radius.card, style: .continuous))
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.bottom, Theme.Space.l)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .onBackdrop()
        .navigationTitle("Today")
        .toolbar(.hidden, for: .navigationBar)
    }

    private var greeting: some View {
        let quote = Quotes.today()
        return VStack(alignment: .leading, spacing: Theme.Space.m) {
            // Greeting on the left, date on the right; stacked when the text is large.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
                    greetingText
                    Spacer(minLength: Theme.Space.s)
                    dateText
                }
                VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                    greetingText
                    dateText
                }
            }

            // Kept small and quiet: a line to notice, not a headline.
            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Text("“\(Text(quote.text))”")
                    .font(.system(.footnote, design: .serif).italic())
                    .foregroundStyle(Theme.inkSecondary)
                    .lineSpacing(1)
                    .fixedSize(horizontal: false, vertical: true)
                Text(quote.author)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(maxWidth: 420, alignment: .leading)
            .shadow(color: .black.opacity(0.35), radius: 4, y: 1)
            .accessibilityElement(children: .combine)
        }
        .padding(.top, Theme.Space.xl)
        .padding(.bottom, Theme.Space.s)
        .background(alignment: .top) { headerScrim }
    }

    /// Subtle dark fade behind the greeting, date and quote, so they stay legible over bright photos.
    private var headerScrim: some View {
        LinearGradient(stops: [
            .init(color: .black.opacity(0.45), location: 0),
            .init(color: .black.opacity(0.30), location: 0.6),
            .init(color: .black.opacity(0), location: 1),
        ], startPoint: .top, endPoint: .bottom)
        .padding(.horizontal, -Theme.Space.m)
        .padding(.top, -160)
        .padding(.bottom, -Theme.Space.xl)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var greetingText: some View {
        Text(Greeting.text())
            .font(.stillDisplay)
            .foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private var dateText: some View {
        Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
            .font(.subheadline)
            .foregroundStyle(Theme.inkSecondary)
    }
}

// MARK: Start

private struct StartFocusCard: View {
    let namespace: Namespace.ID
    @Environment(AppModel.self) private var model
    @AppStorage("focus.lastMinutes") private var minutes = 45
    @AppStorage("focus.lastLists") private var lastListsRaw = ""
    @State private var selectedLists: Set<UUID> = []
    @State private var confirmStrict = false
    @State private var creatingList = false
    @State private var started = 0

    static let presets = [15, 25, 45, 60, 90, 120]

    private var lists: [BlockList] { model.sortedLists.filter { !$0.isEmpty } }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                    Text("Focus now")
                        .font(.stillTitle)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Block your lists for a while.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSecondary)
                }
                Spacer()
                StillMark(size: 34)
                    .matchedGeometryEffect(id: "mark", in: namespace)
            }

            if lists.isEmpty {
                noLists
            } else {
                durationPicker
                listPicker
                Button {
                    if model.state.settings.strictMode { confirmStrict = true } else { start() }
                } label: {
                    Label(String(localized: "Start \(DurationText.minutes(minutes)) focus"), systemImage: model.state.settings.strictMode ? "lock.fill" : "play.fill")
                }
                .buttonStyle(.stillPrimary)
                .disabled(selectedLists.isEmpty)
            }
        }
        .stillGlassCard()
        .matchedGeometryEffect(id: "card", in: namespace)
        .onAppear(perform: restoreLists)
        .sensoryFeedback(.start, trigger: started)
        .confirmationDialog(Text("Strict mode is on"), isPresented: $confirmStrict, titleVisibility: .visible) {
            Button("Start strict focus", action: start)
        } message: {
            Text("You won't be able to end or shorten this session until it's over.")
        }
        .sheet(isPresented: $creatingList) { ListEditorView(list: nil) }
    }

    private var noLists: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("Create a list of apps to block first.")
                .foregroundStyle(Theme.inkSecondary)
            Button { creatingList = true } label: { Label("Create a list", systemImage: "plus") }
                .buttonStyle(.stillSecondary)
        }
    }

    private var durationPicker: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Duration")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Space.xs) {
                    ForEach(Self.presets, id: \.self) { m in
                        DotChip(DurationText.minutes(m), isOn: minutes == m) { minutes = m }
                    }
                }
            }
            StillStepper(value: $minutes, in: BlockingEngine.minimumSessionMinutes...(12 * 60), step: 5,
                         format: DurationText.minutes)
                .accessibilityLabel(Text("Duration"))
        }
    }

    private var listPicker: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Block")
            FlowLayout(spacing: Theme.Space.xs) {
                ForEach(lists) { list in
                    DotChip(list.name, isOn: selectedLists.contains(list.id)) {
                        if selectedLists.contains(list.id) { selectedLists.remove(list.id) } else { selectedLists.insert(list.id) }
                    }
                }
            }
        }
    }

    private func restoreLists() {
        let saved = Set(lastListsRaw.split(separator: ",").compactMap { UUID(uuidString: String($0)) })
        let valid = saved.intersection(lists.map(\.id))
        selectedLists = valid.isEmpty ? Set(lists.prefix(1).map(\.id)) : valid
    }

    private func start() {
        lastListsRaw = selectedLists.map(\.uuidString).joined(separator: ",")
        model.startSession(listIDs: lists.map(\.id).filter(selectedLists.contains), minutes: minutes)
        started += 1
    }
}

// MARK: Running

private struct ActiveSessionCard: View {
    let session: FocusSession
    let namespace: Namespace.ID
    @Environment(AppModel.self) private var model
    @State private var confirmEnd = false
    @State private var ended = 0

    private var policy: StrictPolicy { model.policy }
    private var listNames: String {
        session.listIDs.compactMap { model.state.list($0)?.name }.joined(separator: ", ")
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            HStack {
                Label(session.isStrict ? "Strict focus" : "Focusing", systemImage: session.isStrict ? "lock.fill" : "circle.circle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                Spacer()
            }

            ZStack {
                ProgressRing(start: session.startedAt, end: session.endsAt)
                    .frame(width: 220, height: 220)
                StillMark(size: 220, breathing: true)
                    .opacity(0.25)
                    .matchedGeometryEffect(id: "mark", in: namespace)
                VStack(spacing: Theme.Space.xxs) {
                    Text(timerInterval: Date.now...max(session.endsAt, .now), countsDown: true)
                        .font(.stillNumber(.largeTitle))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text("until \(session.endsAt, format: .dateTime.hour().minute())")
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: 170)
                .accessibilityElement(children: .combine)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Space.s)

            if !listNames.isEmpty {
                Text(listNames)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: Theme.Space.s) {
                Button {
                    model.extendSession(minutes: 15)
                } label: {
                    Label("15 min", systemImage: "plus")
                }
                .buttonStyle(.stillSecondary)
                .accessibilityLabel(Text("Add 15 minutes"))

                if policy.canEndSession {
                    Button { confirmEnd = true } label: { Label("End", systemImage: "stop.fill") }
                        .buttonStyle(.stillSecondary)
                }
            }

            if !policy.canEndSession {
                Label("Strict mode: this session can't be ended early.", systemImage: "lock")
                    .font(.footnote)
                    .foregroundStyle(Theme.inkTertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .stillGlassCard()
        .matchedGeometryEffect(id: "card", in: namespace)
        .sensoryFeedback(.success, trigger: ended)
        .task(id: session.endsAt) {
            // Refresh the moment the session ends, so the card turns back into "Focus now".
            let wait = session.endsAt.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(for: .seconds(wait + 0.5)) }
            if !Task.isCancelled { model.becameActive() }
        }
        .confirmationDialog(Text("End this focus session?"), isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End session", role: .destructive) {
                model.endSession()
                ended += 1
            }
            Button("Keep focusing", role: .cancel) {}
        }
    }
}

/// Brass ring that fills as the session progresses. Updated every few seconds.
private struct ProgressRing: View {
    let start: Date
    let end: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { context in
            let total = max(end.timeIntervalSince(start), 1)
            let progress = min(max(context.date.timeIntervalSince(start) / total, 0), 1)
            ZStack {
                Circle().stroke(Theme.hairline, lineWidth: 6)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.smooth(duration: 1), value: progress)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: Other active blocks

private struct ActiveBlocksSection: View {
    @Environment(AppModel.self) private var model

    private var rows: [(id: String, icon: String, title: String, detail: String)] {
        let state = model.state
        let cal = model.engine.calendar
        var result: [(String, String, String, String)] = []
        for source in model.activeSources {
            switch source {
            case .session:
                continue
            case .schedule(let id):
                guard let s = state.schedules.first(where: { $0.id == id }) else { continue }
                let end = ScheduleRule.currentWindow(s, at: model.now, calendar: cal)?.end
                let detail = end.map { String(localized: "until \($0.formatted(.dateTime.hour().minute()))") } ?? ""
                result.append((id.uuidString, "calendar", s.name, detail))
            case .limit(let id):
                guard let l = state.limits.first(where: { $0.id == id }) else { continue }
                result.append((id.uuidString, "hourglass.bottomhalf.filled", state.list(l.listID)?.name ?? "",
                               String(localized: "Daily limit reached")))
            }
        }
        return result.sorted { $0.2 < $1.2 }.map { (id: $0.0, icon: $0.1, title: $0.2, detail: $0.3) }
    }

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                SectionLabel("Blocking now")
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        HStack(spacing: Theme.Space.m) {
                            IconTile(row.icon)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.title).font(.headline).foregroundStyle(Theme.ink)
                                Text(row.detail).font(.subheadline).foregroundStyle(Theme.inkSecondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, Theme.Space.xs)
                        .accessibilityElement(children: .combine)
                        if index < rows.count - 1 { Divider().overlay(Theme.hairline) }
                    }
                }
                .stillGlassCard(padding: Theme.Space.m)
            }
        }
    }
}

// MARK: Small components

/// Wraps children onto several lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for (i, sub) in subviews.enumerated() {
            let size = sub.sizeThatFits(.unspecified)
            let needed = rows[rows.count - 1].indices.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(i)
            rows[rows.count - 1] = row
        }
        return rows
    }
}

// MARK: Trial reminder

/// Shown only in the last days of the free trial. Never blocks anything.
private struct TrialReminder: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.unlockReason = .settings } label: {
            HStack(spacing: Theme.Space.s) {
                Image(systemName: "leaf").accessibilityHidden(true)
                Text("Your free trial ends in ^[\(model.license.trialDaysLeft(at: model.now)) day](inflect: true).")
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Theme.Space.xs)
                Text("See options").fontWeight(.semibold)
            }
            .font(.subheadline)
            .foregroundStyle(Theme.ink)
            .stillGlassCard(padding: Theme.Space.m)
        }
        .buttonStyle(PressScaleStyle())
    }
}
