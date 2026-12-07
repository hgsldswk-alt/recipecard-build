import SwiftUI
import UserNotifications

enum CookReminder {
    private static func prefix(for id: UUID) -> String { "recipe-reminder." + id.uuidString + "." }

    static func pending(for id: UUID) async -> [UNNotificationRequest] {
        let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
        return requests.filter { $0.identifier.hasPrefix(prefix(for: id)) }
    }

    static func schedule(_ recipe: Recipe, date: Date, early: Bool, repeatNextDay: Bool) async throws {
        let center = UNUserNotificationCenter.current()
        let calendar = Calendar.current
        var dates = [date]
        if early { dates.append(date.addingTimeInterval(-15 * 60)) }
        if repeatNextDay, let next = calendar.date(byAdding: .day, value: 1, to: date) { dates.append(next) }
        guard dates.allSatisfy({ $0 > Date() }) else { throw RecipeIssue.reminderDate }
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
            throw RecipeIssue.reminderPermission
        }
        let prior = await pending(for: recipe.id)
        let content = UNMutableNotificationContent()
        content.title = L.t("reminder.title")
        content.body = recipe.name
        content.sound = .default

        var scheduled: [String] = []
        do {
            for date in dates {
                let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                guard trigger.nextTriggerDate().map({ $0 > Date() }) == true else { throw RecipeIssue.reminderDate }
                let id = prefix(for: recipe.id) + UUID().uuidString
                try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                scheduled.append(id)
            }
        } catch {
            center.removePendingNotificationRequests(withIdentifiers: scheduled)
            throw error
        }
        center.removePendingNotificationRequests(withIdentifiers: prior.map(\.identifier))
    }

    static func remove(for id: UUID) async {
        let requests = await pending(for: id)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: requests.map(\.identifier))
    }
}

struct ReminderView: View {
    @Bindable var model: AppModel
    let recipe: Recipe
    @State private var date = Date().addingTimeInterval(3600)
    @State private var early = false
    @State private var repeatNextDay = false
    @State private var dates: [Date] = []

    var body: some View {
        PaperScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Paper.title(recipe.name)
                    DatePicker(L.t("reminder.when"), selection: $date, in: Date.now...)
                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel(key: "premium.reminders")
                        Toggle(L.t("reminder.early"), isOn: $early)
                        Toggle(L.t("reminder.repeat"), isOn: $repeatNextDay)
                    }
                    .padding(14).modifier(PaperCard())
                    Button(L.t("reminder.save")) {
                        model.scheduleReminder(for: recipe, date: date, early: early, repeatNextDay: repeatNextDay) {
                            Task { await reload() }
                            model.notice = L.t("reminder.saved")
                        }
                    }
                    .buttonStyle(PaperButton())
                    .accessibilityIdentifier("reminder-save")
                    if !dates.isEmpty {
                        SectionLabel(key: "reminder.scheduled")
                        ForEach(Array(dates.enumerated()), id: \.offset) { _, date in
                            Text(date.formatted(date: .abbreviated, time: .shortened))
                        }
                        Button(L.t("reminder.remove"), role: .destructive) {
                            model.removeReminders(for: recipe) { dates = [] }
                        }
                        .buttonStyle(PaperButton(primary: false))
                    }
                }
                .padding(22).frame(maxWidth: 620).frame(maxWidth: .infinity)
                .disabled(model.busy)
            }
        }
        .navigationTitle(L.t("reminder.title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L.t("common.close")) { model.panel = nil }.disabled(model.busy)
            }
        }
        .task { await reload() }
    }

    private func reload() async {
        let requests = await CookReminder.pending(for: recipe.id)
        dates = requests.compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }.sorted()
    }
}
