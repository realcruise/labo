import Foundation
import SwiftData
import UIKit

enum DiaryStore {
    private static let entriesKey = "labo.diary.entries.v1"
    private static let imageDirectoryName = "DiaryImages"
    private static let thumbnailSuffix = "-thumb"
    private static let isoFormatter = ISO8601DateFormatter()

    static func loadLegacyEntries() -> [LegacyDiaryEntry] {
        guard let data = UserDefaults.standard.data(forKey: entriesKey),
              let decoded = try? JSONDecoder().decode([LegacyDiaryEntry].self, from: data) else {
            return []
        }

        return decoded.sortedForDiary()
    }

    static func markLegacyMigrationComplete() {
        UserDefaults.standard.set(true, forKey: "\(entriesKey).migratedToSwiftData")
    }

    static func isLegacyMigrationComplete() -> Bool {
        UserDefaults.standard.bool(forKey: "\(entriesKey).migratedToSwiftData")
    }

    static func nowString() -> String {
        isoFormatter.string(from: Date())
    }

    static func dateString(from date: Date) -> String {
        DiaryDateFormatters.storage.string(from: date)
    }

    static func date(from string: String) -> Date {
        DiaryDateFormatters.storage.date(from: string) ?? Date()
    }

    static func displayDateTime(_ entry: DiaryEntry) -> String {
        let date = date(from: entry.date)
        let timeSource = isoFormatter.date(from: entry.updatedAt) ?? isoFormatter.date(from: entry.createdAt) ?? date
        return "\(DiaryDateFormatters.displayDate.string(from: date)) \(DiaryDateFormatters.time.string(from: timeSource))"
    }

    static func saveImageData(_ data: Data) throws -> String {
        let directory = try imageDirectory()
        let filename = "\(UUID().uuidString).jpg"
        let url = directory.appendingPathComponent(filename)
        let prepared = prepareImageData(data) ?? PreparedImageData(fullSizeData: data, thumbnailData: data)
        try prepared.fullSizeData.write(to: url, options: [.atomic])
        try prepared.thumbnailData.write(to: thumbnailFileURL(for: filename), options: [.atomic])
        return filename
    }

    static func imageURL(for image: String) -> URL {
        if image.hasPrefix("/") {
            return URL(fileURLWithPath: image)
        }

        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent(imageDirectoryName).appendingPathComponent(image)
    }

    static func thumbnailURL(for image: String) -> URL {
        let url = imageURL(for: image)
        let thumbnail = thumbnailFileURL(for: image)
        return FileManager.default.fileExists(atPath: thumbnail.path) ? thumbnail : url
    }

    static func prepareImageData(_ data: Data) -> PreparedImageData? {
        ImageProcessing.prepareJPEGData(data)
    }

    static func thumbnailImage(from data: Data) -> UIImage? {
        ImageProcessing.image(from: data)
    }

    static func deleteImages(_ images: [String]) {
        for image in images {
            try? FileManager.default.removeItem(at: imageURL(for: image))
            try? FileManager.default.removeItem(at: thumbnailFileURL(for: image))
        }
    }

    private static func thumbnailFileURL(for image: String) -> URL {
        let url = imageURL(for: image)
        let baseName = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
        return url.deletingLastPathComponent().appendingPathComponent("\(baseName)\(thumbnailSuffix).\(ext)")
    }

    private static func imageDirectory() throws -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let directory = documents.appendingPathComponent(imageDirectoryName, isDirectory: true)

        if !FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        return directory
    }

    static func mockEntries() -> [DiaryEntry] {
        let now = Date()
        let today = dateString(from: now)
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now).map(dateString) ?? today
        let threeDaysAgo = Calendar.current.date(byAdding: .day, value: -3, to: now).map(dateString) ?? today
        let timestamp = nowString()

        return [
            DiaryEntry(
                id: UUID().uuidString,
                title: "今天的小片段",
                content: "上午把几个想法整理了一遍，下午散步时天气很好。没有特别重大的事情，但这些细小的瞬间也值得留下。",
                images: [],
                date: today,
                createdAt: timestamp,
                updatedAt: timestamp
            ),
            DiaryEntry(
                id: UUID().uuidString,
                title: "晚间复盘",
                content: "把待办列表清了一半，剩下的明天继续。今天最好的决定是早点休息。",
                images: [],
                date: yesterday,
                createdAt: timestamp,
                updatedAt: timestamp
            ),
            DiaryEntry(
                id: UUID().uuidString,
                title: "路上的风",
                content: "路过熟悉的街口，发现新开了一家小店。下次可以进去看看。",
                images: [],
                date: threeDaysAgo,
                createdAt: timestamp,
                updatedAt: timestamp
            )
        ]
    }
}

struct LegacyDiaryEntry: Codable {
    var id: String
    var title: String
    var content: String
    var images: [String]
    var date: String
    var createdAt: String
    var updatedAt: String
}

enum DiaryDateFormatters {
    static let storage: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let displayDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }()

    static let monthTitle: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月"
        return formatter
    }()

    static let monthWeek: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月 / EEEE"
        return formatter
    }()

    static let editorDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }()

    static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

extension Array where Element == LegacyDiaryEntry {
    func sortedForDiary() -> [LegacyDiaryEntry] {
        sorted {
            if $0.date == $1.date {
                return $0.createdAt > $1.createdAt
            }

            return $0.date > $1.date
        }
    }
}

extension Array where Element == DiaryEntry {
    func sortedForDiary() -> [DiaryEntry] {
        sorted {
            if $0.date == $1.date {
                return $0.createdAt > $1.createdAt
            }

            return $0.date > $1.date
        }
    }
}
