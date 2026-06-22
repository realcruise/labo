import Foundation
import SwiftUI

struct TodoFormField<Content: View>: View {
    let label: String
    let required: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 3) {
                if required {
                    Text("*")
                        .foregroundStyle(Color(hex: 0x555555))
                }

                Text(label)
                    .foregroundStyle(Color(hex: 0x444444))
            }
            .font(.system(size: 13, weight: .semibold))

            content
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(minHeight: 42, alignment: .center)
                .background(.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color(hex: 0xD9D9D9), lineWidth: 1)
                }
        }
    }
}

struct TogglePill: View {
    let title: String
    let systemImage: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(isOn ? Color.black : Color(hex: 0xF5F5F5))
                        .frame(width: 36, height: 20)

                    Circle()
                        .fill(.white)
                        .frame(width: 16, height: 16)
                        .offset(x: isOn ? 8 : -8)
                        .shadow(color: .black.opacity(0.12), radius: 2, x: 0, y: 1)
                }

                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isOn ? .black : Color(hex: 0x777777))

                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x333333))
            }
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color(hex: 0xD9D9D9), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

enum TodoQuickRange: String, CaseIterable {
    case today = "今日"
    case week = "本周"
}

struct TodoRangeHeader: View {
    @Binding var range: TodoQuickRange

    var body: some View {
        HStack(spacing: 22) {
            ForEach(TodoQuickRange.allCases, id: \.self) { item in
                Button {
                    range = item
                } label: {
                    VStack(spacing: 5) {
                        Text(item.rawValue)
                            .font(.system(size: item == range ? 25 : 16, weight: item == range ? .bold : .medium))
                            .foregroundStyle(item == range ? .black : Color(hex: 0xA7A7A7))

                        Capsule()
                            .fill(item == range ? Color.black : .clear)
                            .frame(width: item == range ? 28 : 10, height: 3)
                    }
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)
        }
    }
}

extension TodoItem {
    var isImportantPriority: Bool {
        let normalizedPriority = (priority ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return ["high", "important", "urgent", "重要", "高", "紧急"].contains(normalizedPriority)
    }

    func matches(_ range: TodoQuickRange) -> Bool {
        switch range {
        case .today:
            return isTodayTodo
        case .week:
            return isThisWeekTodo
        }
    }

    func matches(_ query: String) -> Bool {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedQuery.isEmpty else { return true }

        if title.localizedCaseInsensitiveContains(normalizedQuery)
            || note.localizedCaseInsensitiveContains(normalizedQuery) {
            return true
        }

        return children.contains {
            $0.title.localizedCaseInsensitiveContains(normalizedQuery)
                || $0.note.localizedCaseInsensitiveContains(normalizedQuery)
        }
    }

    private var isTodayTodo: Bool {
        let dueText = normalizedDueText
        if dueText.isEmpty {
            return Calendar.current.isDateInToday(createdAt)
        }

        if dueText.contains("今天")
            || dueText.contains("今日")
            || dueText.localizedCaseInsensitiveContains("today")
            || dueText.localizedCaseInsensitiveContains("my day") {
            return true
        }

        if let dueDate {
            return Calendar.current.isDateInToday(dueDate)
        }

        return false
    }

    private var isThisWeekTodo: Bool {
        let dueText = normalizedDueText
        if dueText.isEmpty {
            return Calendar.current.isDate(createdAt, equalTo: Date(), toGranularity: .weekOfYear)
        }

        if isTodayTodo
            || dueText.contains("明天")
            || dueText.contains("本周")
            || dueText.localizedCaseInsensitiveContains("tomorrow")
            || dueText.localizedCaseInsensitiveContains("week") {
            return true
        }

        if let dueDate {
            return Calendar.current.isDate(dueDate, equalTo: Date(), toGranularity: .weekOfYear)
        }

        return false
    }

    private var normalizedDueText: String {
        (dueText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var dueDate: Date? {
        TodoDueDateParsers.parse(normalizedDueText)
    }
}

enum TodoDueDateParsers {
    static func parse(_ value: String) -> Date? {
        guard !value.isEmpty else { return nil }
        for formatter in formatters {
            if let date = formatter.date(from: value) {
                return date
            }
        }
        return nil
    }

    private static let formatters: [DateFormatter] = {
        let locale = Locale(identifier: "zh_CN")
        return [
            "yyyy-MM-dd HH:mm",
            "yyyy-MM-dd",
            "yyyy/MM/dd HH:mm",
            "yyyy/MM/dd",
            "M月d日 HH:mm",
            "M月d日"
        ].map { format in
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.dateFormat = format
            formatter.defaultDate = Date()
            return formatter
        }
    }()
}

