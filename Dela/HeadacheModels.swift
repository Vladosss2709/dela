import Foundation
import UserNotifications

enum HeadacheStatus: String, Codable {
    case good   // голова не болела
    case pain   // болела
}

/// Отметки по дням: ключ вида "2026-12-12".
final class HeadacheStore: ObservableObject {
    @Published var days: [String: HeadacheStatus] = [:] {
        didSet { save() }
    }

    private let fileURL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("headache.json")

    private static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    init() {
        load()
        refreshReminders()
    }

    static func key(_ date: Date) -> String {
        keyFormatter.string(from: date)
    }

    func status(for date: Date) -> HeadacheStatus? {
        days[HeadacheStore.key(date)]
    }

    /// nil — снять отметку.
    func set(_ status: HeadacheStatus?, for date: Date) {
        let k = HeadacheStore.key(date)
        if let s = status {
            days[k] = s
        } else {
            days.removeValue(forKey: k)
        }
        refreshReminders()
    }

    // ── Напоминание в 22:00 ──
    // Уведомление нельзя «отменить в момент показа», поэтому заранее ставим напоминания
    // на ближайшие 30 дней только для неотмеченных дней. Как только день отмечен,
    // его напоминание снимается. При каждом запуске приложения список обновляется.

    func refreshReminders() {
        let center = UNUserNotificationCenter.current()
        let cal = Calendar.current
        let now = Date()

        for offset in 0..<30 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            let id = "headache-" + HeadacheStore.key(day)

            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = 22
            comps.minute = 0

            guard let fire = cal.date(from: comps), fire > now, status(for: day) == nil else {
                center.removePendingNotificationRequests(withIdentifiers: [id])
                continue
            }

            let content = UNMutableNotificationContent()
            content.title = "Как голова сегодня?"
            content.body = "Отметьте, болела ли голова за день."
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([String: HeadacheStatus].self, from: data) else { return }
        days = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(days) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
