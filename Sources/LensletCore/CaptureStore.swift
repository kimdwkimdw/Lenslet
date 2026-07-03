import Foundation

public struct CaptureStore {
    public let directory: URL

    public init(directory: URL = CaptureStore.defaultDirectory) {
        self.directory = directory
    }

    public static var defaultDirectory: URL {
        FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Lenslet", isDirectory: true)
    }

    public func ensureDirectory(fileManager: FileManager = .default) throws {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public func captureURL(now: Date = Date(), fileManager: FileManager = .default) -> URL {
        let basename = Self.timestampFormatter.string(from: now)
        var url = directory.appendingPathComponent("\(basename).jpg")
        var suffix = 1

        while fileManager.fileExists(atPath: url.path) {
            url = directory.appendingPathComponent("\(basename)-\(suffix).jpg")
            suffix += 1
        }

        return url
    }

    @discardableResult
    public func writeJPEG(_ data: Data, now: Date = Date(), fileManager: FileManager = .default) throws -> URL {
        try ensureDirectory(fileManager: fileManager)
        let url = captureURL(now: now, fileManager: fileManager)
        try data.write(to: url, options: .atomic)
        return url
    }

    private static var timestampFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HH-mm-ss-SSS"
        return formatter
    }
}
