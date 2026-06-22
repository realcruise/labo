import SwiftUI

struct DiaryCalendarView: View {
    @Binding var month: Date
    @Binding var selectedDate: String?
    let entries: [DiaryEntry]

    private let calendar = Calendar.current
    private let weekdays = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]

    var body: some View {
        VStack(spacing: 11) {
            HStack(spacing: 10) {
                Text(DiaryDateFormatters.monthTitle.string(from: month))
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.black)

                Image(systemName: "calendar")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.black)

                Spacer()

                Button {
                    changeMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.black)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("上个月")

                Button {
                    changeMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.black)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("下个月")
            }

            HStack(spacing: 6) {
                ForEach(weekdays, id: \.self) { weekday in
                    Text(weekday)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color(hex: 0xB0B0B0))
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 7), spacing: 7) {
                ForEach(calendarDays) { day in
                    if let date = day.date {
                        let dateString = DiaryStore.dateString(from: date)
                        DiaryCalendarDayCell(
                            day: calendar.component(.day, from: date),
                            dateString: dateString,
                            entry: firstEntry(on: dateString),
                            isToday: calendar.isDateInToday(date),
                            isSelected: selectedDate == dateString
                        ) {
                            selectedDate = selectedDate == dateString ? nil : dateString
                        }
                    } else {
                        Color.clear
                            .frame(height: 30)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color(hex: 0xEFEFEF), lineWidth: 1)
        }
    }

    private var calendarDays: [DiaryCalendarDay] {
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let dayRange = calendar.range(of: .day, in: .month, for: month) else {
            return []
        }

        let weekday = calendar.component(.weekday, from: interval.start)
        let leadingEmptyCount = (weekday + 5) % 7
        var days = (0..<leadingEmptyCount).map { _ in DiaryCalendarDay(date: nil) }

        for day in dayRange {
            var components = calendar.dateComponents([.year, .month], from: month)
            components.day = day
            days.append(DiaryCalendarDay(date: calendar.date(from: components)))
        }

        let trailingEmptyCount = (7 - (days.count % 7)) % 7
        days.append(contentsOf: (0..<trailingEmptyCount).map { _ in DiaryCalendarDay(date: nil) })

        return days
    }

    private func changeMonth(by value: Int) {
        if let nextMonth = calendar.date(byAdding: .month, value: value, to: month) {
            month = nextMonth
        }
    }

    private func firstEntry(on dateString: String) -> DiaryEntry? {
        entries
            .filter { $0.date == dateString }
            .sortedForDiary()
            .first
    }
}

struct DiaryCalendarDay: Identifiable {
    let id = UUID()
    let date: Date?
}

struct DiaryCalendarDayCell: View {
    let day: Int
    let dateString: String
    let entry: DiaryEntry?
    let isToday: Bool
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if let image = entry?.images.first {
                    DiaryImage(filename: image)
                        .overlay(Color.black.opacity(0.18))
                } else if entry != nil {
                    LinearGradient(
                        colors: [Color(hex: 0x2E2E2E), Color(hex: 0x8A8A8A)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(.white)
                        .overlay {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(Color(hex: 0xEDEDED), lineWidth: 1.2)
                        }
                }

                Text("\(day)")
                    .font(.system(size: 16, weight: entry == nil ? .regular : .bold))
                    .foregroundStyle(entry == nil ? Color(hex: 0xB7B7B7) : .white)
                    .shadow(color: entry == nil ? .clear : .black.opacity(0.28), radius: 3, x: 0, y: 1)

                if isToday {
                    VStack {
                        Spacer()
                        Circle()
                            .fill(entry == nil ? Color.black : Color.white)
                            .frame(width: 3.5, height: 3.5)
                            .padding(.bottom, 4)
                    }
                }

                if isSelected {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(Color.black, lineWidth: 2.2)
                }
            }
            .frame(height: 30)
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(dateString)\(entry == nil ? "，无日记" : "，有日记")")
    }
}

struct DiaryPhotoCard: View {
    let entry: DiaryEntry
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dayText)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.black)

                Text(monthWeekText)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x8A8A8A))

                Spacer(minLength: 0)
            }
            .frame(width: 52, alignment: .leading)

            VStack(alignment: .leading, spacing: 12) {
                diaryPhoto
                    .frame(height: 194)
                    .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))

                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(entry.title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color(hex: 0x777777))
                            .lineLimit(1)

                        if !entry.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(entry.content)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color(hex: 0x8B8B8B))
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                    }

                    Spacer(minLength: 8)

                    Menu {
                        Button("编辑", action: onEdit)
                        Button("删除", role: .destructive, action: onDelete)
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xA5A5A5))
                            .frame(width: 30, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("更多")
                }

                HStack(spacing: 5) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 12, weight: .semibold))
                    Text(DiaryStore.displayDateTime(entry))
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(Color(hex: 0xB4B4B4))
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(14)
        .background(.white, in: RoundedRectangle(cornerRadius: 2, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .stroke(Color(hex: 0xEFEFEF), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var diaryPhoto: some View {
        if let firstImage = entry.images.first {
            DiaryImage(filename: firstImage)
        } else {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: 0xF0F0F0), Color(hex: 0xD9D9D9)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: "camera")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x8A8A8A))
            }
        }
    }

    private var dayText: String {
        let date = DiaryStore.date(from: entry.date)
        return "\(Calendar.current.component(.day, from: date))"
    }

    private var monthWeekText: String {
        DiaryDateFormatters.monthWeek.string(from: DiaryStore.date(from: entry.date))
    }
}

struct DiaryEmptyState: View {
    let action: () -> Void

    var body: some View {
        VStack(alignment: .center, spacing: 12) {
            Text("还没有日记")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.black)

            Text("记录今天值得留下的片段")
                .font(.system(size: 14))
                .foregroundStyle(Color(hex: 0x777777))

            Button("写一篇", action: action)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .frame(height: 42)
                .background(.black, in: Capsule())
                .buttonStyle(.plain)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 54)
    }
}

struct DiaryFilteredEmptyState: View {
    let clear: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("这里还没有日记")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.black)

            Button("查看全部", action: clear)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.black)
                .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
    }
}

