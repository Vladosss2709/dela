import SwiftUI

extension Theme {
    static let purple = Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
    static let pain = Color(red: 255 / 255, green: 69 / 255, blue: 58 / 255)
}

struct HeadacheView: View {
    @EnvironmentObject var store: HeadacheStore

    @State private var month = Date()          // любой день показываемого месяца
    @State private var selected = Date()

    private static let weekdays = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "ru_RU")
        c.firstWeekday = 2   // неделя с понедельника
        return c
    }

    private func isFuture(_ date: Date) -> Bool {
        let c = cal
        return c.startOfDay(for: date) > c.startOfDay(for: Date())
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                monthHeader
                calendarCard
                legend
                dayCard
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Голова")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Сегодня") {
                    month = Date()
                    selected = Date()
                }
            }
        }
    }

    // ── Месяц ──

    private var monthHeader: some View {
        HStack {
            Text(capitalized(format(month, "LLLL yyyy")))
                .font(.title2.weight(.semibold))
                .foregroundColor(.white)
            Spacer()
            Button { shiftMonth(-1) } label: {
                Image(systemName: "chevron.left").font(.title3).frame(width: 36, height: 32)
            }
            Button { shiftMonth(1) } label: {
                Image(systemName: "chevron.right").font(.title3).frame(width: 36, height: 32)
            }
        }
    }

    private var calendarCard: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(HeadacheView.weekdays, id: \.self) { d in
                    Text(d)
                        .font(.caption)
                        .foregroundColor(Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(Array(gridDays().enumerated()), id: \.offset) { item in
                    if let d = item.element {
                        dayCell(d)
                    } else {
                        Color.clear.frame(height: 40)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 12)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func gridDays() -> [Date?] {
        let c = cal
        guard let interval = c.dateInterval(of: .month, for: month),
              let days = c.range(of: .day, in: .month, for: month) else { return [] }
        let first = interval.start
        let weekday = c.component(.weekday, from: first)
        let lead = (weekday - c.firstWeekday + 7) % 7
        var out: [Date?] = Array(repeating: nil, count: lead)
        for d in days {
            out.append(c.date(byAdding: .day, value: d - 1, to: first))
        }
        return out
    }

    private func dayCell(_ date: Date) -> some View {
        let c = cal
        let status = store.status(for: date)
        let isSelected = c.isDate(date, inSameDayAs: selected)
        let isToday = c.isDateInToday(date)
        let future = isFuture(date)

        let fill: Color
        switch status {
        case .good: fill = Theme.good
        case .pain: fill = Theme.pain
        case .none: fill = Theme.card2
        }
        let ring: Color = isSelected ? .white : (isToday ? Theme.accent : .clear)

        return Button {
            selected = date
        } label: {
            Text("\(c.component(.day, from: date))")
                .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(fill)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(ring, lineWidth: 2)
                )
                .opacity(future ? 0.35 : 1)
        }
        .buttonStyle(.plain)
        .disabled(future)
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem(Theme.good, "Не болела")
            legendItem(Theme.pain, "Болела")
            legendItem(Theme.card2, "Нет отметки")
            Spacer()
        }
        .padding(.horizontal, 2)
    }

    private func legendItem(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(title)
                .font(.caption)
                .foregroundColor(Theme.secondary)
        }
    }

    // ── Отметка за выбранный день ──

    private var dayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(capitalized(format(selected, "EEEE, d MMMM")))
                .font(.headline)
                .foregroundColor(.white)

            HStack(spacing: 12) {
                statusButton(.good)
                statusButton(.pain)
            }

            HStack(spacing: 8) {
                Image(systemName: "bell.fill")
                    .font(.caption)
                    .foregroundColor(Theme.accent)
                Text("Напомню в 22:00, если день не отмечен")
                    .font(.caption)
                    .foregroundColor(Theme.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func statusButton(_ s: HeadacheStatus) -> some View {
        let isOn = store.status(for: selected) == s
        let color: Color = (s == .good) ? Theme.good : Theme.pain
        let future = isFuture(selected)

        return Button {
            store.set(isOn ? nil : s, for: selected)
        } label: {
            VStack(spacing: 8) {
                Image(systemName: s == .good ? "hand.thumbsup.fill" : "hand.thumbsdown.fill")
                    .font(.system(size: 30))
                Text(s == .good ? "Не болела" : "Болела")
                    .font(.body.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(isOn ? color : Theme.card2)
            .foregroundColor(isOn ? .white : color)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(future ? 0.35 : 1)
        }
        .buttonStyle(.plain)
        .disabled(future)
    }

    // ── Действия и форматирование ──

    private func shiftMonth(_ delta: Int) {
        if let m = cal.date(byAdding: .month, value: delta, to: month) {
            month = m
        }
    }

    private func format(_ date: Date, _ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = pattern
        return f.string(from: date)
    }

    private func capitalized(_ s: String) -> String {
        s.prefix(1).uppercased() + s.dropFirst()
    }
}
