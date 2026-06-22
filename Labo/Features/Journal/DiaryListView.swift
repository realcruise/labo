import SwiftUI

enum DiaryListDisplayMode: String, CaseIterable {
    case calendar = "月历"
    case list = "列表"
}

enum DiaryQuickRange: String, CaseIterable {
    case today = "今日"
    case month = "本月"
    case year = "今年"
}

enum DiaryListAction {
    case new
    case open(String)
}

struct DiaryListView: View {
    let entries: [DiaryEntry]
    let onDelete: (DiaryEntry) -> Void
    let onAction: (DiaryListAction) -> Void

    @State private var visibleMonth = Date()
    @State private var selectedDate: String?
    @State private var pendingDelete: DiaryEntry?
    @State private var displayMode: DiaryListDisplayMode = .calendar
    @State private var quickRange: DiaryQuickRange = .month

    private var filteredEntries: [DiaryEntry] {
        let rangedEntries = entries.filter { entry in
            matchesQuickRange(entry)
        }

        guard let selectedDate else {
            return rangedEntries.sortedForDiary()
        }

        return rangedEntries.filter { $0.date == selectedDate }.sortedForDiary()
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DiaryJournalHeader(
                        range: $quickRange,
                        displayMode: $displayMode,
                        selectedDate: $selectedDate
                    )

                    if displayMode == .calendar {
                        DiaryCalendarView(
                            month: $visibleMonth,
                            selectedDate: $selectedDate,
                            entries: entries
                        )
                    }

                    diaryListContent
                }
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, 94)
            }
            .scrollIndicators(.hidden)

            Button {
                onAction(.new)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(.black, in: Circle())
                    .shadow(color: .black.opacity(0.14), radius: 10, x: 0, y: 6)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 24)
            .padding(.bottom, 22)
            .accessibilityLabel("写一篇")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .alert("删除这篇日记？", isPresented: Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )) {
            Button("取消", role: .cancel) {
                pendingDelete = nil
            }

            Button("删除", role: .destructive) {
                deletePendingEntry()
            }
        } message: {
            Text("删除后无法恢复。")
        }
    }

    @ViewBuilder
    private var diaryListContent: some View {
        if entries.isEmpty {
            DiaryEmptyState {
                onAction(.new)
            }
        } else if filteredEntries.isEmpty {
            DiaryFilteredEmptyState {
                selectedDate = nil
                quickRange = .year
            }
        } else {
            LazyVStack(spacing: 16) {
                ForEach(filteredEntries) { entry in
                    DiaryPhotoCard(entry: entry) {
                        onAction(.open(entry.id))
                    } onDelete: {
                        pendingDelete = entry
                    }
                }
            }
        }
    }

    private func matchesQuickRange(_ entry: DiaryEntry) -> Bool {
        let calendar = Calendar.current
        let date = DiaryStore.date(from: entry.date)
        let now = Date()

        switch quickRange {
        case .today:
            return calendar.isDateInToday(date)
        case .month:
            return calendar.isDate(date, equalTo: now, toGranularity: .month)
                && calendar.isDate(date, equalTo: now, toGranularity: .year)
        case .year:
            return calendar.isDate(date, equalTo: now, toGranularity: .year)
        }
    }

    private func deletePendingEntry() {
        guard let pendingDelete else { return }
        onDelete(pendingDelete)
        self.pendingDelete = nil
    }
}

struct DiaryJournalHeader: View {
    @Binding var range: DiaryQuickRange
    @Binding var displayMode: DiaryListDisplayMode
    @Binding var selectedDate: String?

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center) {
                HStack(spacing: 22) {
                    ForEach(DiaryQuickRange.allCases, id: \.self) { item in
                        Button {
                            range = item
                            selectedDate = nil
                        } label: {
                            VStack(spacing: 5) {
                                Text(item.rawValue)
                                    .font(.system(size: item == range ? 28 : 18, weight: item == range ? .semibold : .medium))
                                    .foregroundStyle(item == range ? .black : Color(hex: 0xA7A7A7))

                                Capsule()
                                    .fill(item == range ? Color.black : .clear)
                                    .frame(width: item == range ? 28 : 10, height: 3)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer()

                HStack(spacing: 0) {
                    ForEach(DiaryListDisplayMode.allCases, id: \.self) { mode in
                        Button {
                            displayMode = mode
                        } label: {
                            Text(mode.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(displayMode == mode ? .white : Color(hex: 0x777777))
                                .frame(width: 44, height: 30)
                                .background(displayMode == mode ? Color.black : Color.clear, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(Color(hex: 0xF1F1F1), in: Capsule())
            }
        }
    }
}

struct DiaryTimelineHeader: View {
    let selectedDate: String?
    let count: Int
    let clearSelection: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 6) {
                Text(selectedDate == nil ? "日记列表" : "当天记录")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.black)

                if let selectedDate {
                    Text("\(selectedDate) 的日记")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(hex: 0x7A7A7A))
                } else {
                    Text("\(count) 篇记录")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(hex: 0x9A9A9A))
                }
            }

            Spacer()

            if selectedDate != nil {
                Button("查看全部") {
                    clearSelection()
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.black)
                .buttonStyle(.plain)
            }
        }
    }
}

