import Charts
import SwiftUI

struct HistoryView: View {
    @Bindable var model: AppModel
    @Environment(\.recipeTheme) private var theme

    private var displayedHistory: [CookEvent] {
        if model.hasPro || model.showFullHistory { return model.library.history }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: model.availableClock)
        let start = calendar.date(byAdding: .day, value: 1 - FreePlan.historyDays, to: today) ?? today
        return model.library.history.filter { $0.date >= start }
    }

    var body: some View {
        PaperScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    if model.showStatistics { statistics }
                    else { history }
                }
                .padding(22).frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(L.t(model.showStatistics ? "premium.statistics" : "history.title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                if model.showStatistics {
                    Button(L.t("common.back")) { model.showStatistics = false }
                } else {
                    Button(L.t("common.close")) { model.panel = nil }
                        .accessibilityIdentifier("history-close")
                }
            }
        }
    }

    private var history: some View {
        let names = Dictionary(uniqueKeysWithValues: model.library.recipes.map { ($0.id, $0.name) })
        return VStack(alignment: .leading, spacing: 14) {
            if !model.hasPro && !model.showFullHistory {
                Button { model.openFullHistory() } label: {
                    Label(L.t("premium.history"), systemImage: "clock.arrow.circlepath")
                }
                .buttonStyle(PaperButton(primary: false)).accessibilityIdentifier("history-full")
            }
            Button { model.openStatistics() } label: {
                Label(L.t("premium.statistics"), systemImage: "chart.bar.xaxis")
            }
            .buttonStyle(PaperButton(primary: false)).accessibilityIdentifier("history-statistics")
            reportButton
            if displayedHistory.isEmpty {
                empty
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(displayedHistory) { event in
                        HStack(spacing: 12) {
                            FeatureIcon(symbol: "fork.knife", color: theme.tint)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(names[event.recipeID] ?? L.t("history.csvRecipe")).fontWeight(.semibold)
                                Text(event.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.footnote).foregroundStyle(Paper.muted)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        if event.id != displayedHistory.last?.id { Divider().padding(.horizontal, 10) }
                    }
                }
                .modifier(PaperCard(radius: 18))
            }
        }
    }

    private var statistics: some View {
        let history = model.library.history
        let counts = Dictionary(grouping: history, by: \.recipeID).mapValues(\.count)
        let top = model.library.recipes.filter { counts[$0.id] != nil }.sorted {
            let lhs = counts[$0.id] ?? 0
            let rhs = counts[$1.id] ?? 0
            if lhs == rhs { return $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            return lhs > rhs
        }.prefix(8)
        return VStack(alignment: .leading, spacing: 16) {
            if top.isEmpty {
                empty
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text(history.count.formatted()).font(.system(.largeTitle, design: .rounded).bold())
                        .foregroundStyle(theme.tint)
                    Text(L.t("history.total")).font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(15).modifier(PaperCard(radius: 18))
                VStack(alignment: .leading, spacing: 12) {
                    SectionLabel(key: "history.top")
                    Chart(Array(top)) { recipe in
                        BarMark(x: .value(L.t("history.total"), counts[recipe.id] ?? 0),
                                y: .value(L.t("history.csvRecipe"), recipe.id.uuidString))
                            .foregroundStyle(theme.tint)
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading) { value in
                            if let id = value.as(String.self), let recipe = top.first(where: { $0.id.uuidString == id }) {
                                AxisValueLabel { Text(recipe.name).lineLimit(2).frame(maxWidth: 135, alignment: .trailing) }
                            }
                        }
                    }
                    .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                    .frame(minHeight: CGFloat(top.count) * 45 + 36)
                    .accessibilityHidden(true)
                    ForEach(top) { recipe in
                        LabeledContent(recipe.name, value: (counts[recipe.id] ?? 0).formatted())
                            .font(.footnote)
                    }
                }
                .padding(15).modifier(PaperCard(radius: 18))
            }
            reportButton
        }
    }

    private var reportButton: some View {
        Button { model.exportHistory() } label: {
            Label(L.t("premium.report"), systemImage: "tablecells")
        }
        .buttonStyle(PaperButton(primary: false)).accessibilityIdentifier("history-export")
        .disabled(model.busy)
    }

    private var empty: some View {
        VStack(spacing: 9) {
            FeatureIcon(symbol: "fork.knife", color: theme.tint)
            Text(L.t("history.empty")).font(.subheadline).foregroundStyle(Paper.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(24)
        .modifier(PaperCard(radius: 18))
    }
}
