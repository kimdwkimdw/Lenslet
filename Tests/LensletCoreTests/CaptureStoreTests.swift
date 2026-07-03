import Foundation
@testable import LensletCore
import XCTest

final class CaptureStoreTests: XCTestCase {
    func testWriteJPEGCreatesPicturesLensletStylePath() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("LensletCoreTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let date = try XCTUnwrap(DateComponents(
            calendar: calendar,
            timeZone: .current,
            year: 2026,
            month: 6,
            day: 29,
            hour: 1,
            minute: 2,
            second: 3,
            nanosecond: 456_000_000
        ).date)

        let store = CaptureStore(directory: directory)
        let url = try store.writeJPEG(Data([0xff, 0xd8, 0xff, 0xd9]), now: date)

        XCTAssertEqual(url.deletingLastPathComponent(), directory)
        XCTAssertEqual(url.lastPathComponent, "2026-06-29-01-02-03-456.jpg")
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
    }

    func testPopoverSizeDefaultsAndPersistsClampedSize() throws {
        let suiteName = "LensletCoreTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PopoverSizeStore(defaults: defaults)
        XCTAssertEqual(store.size, .defaultSize)
        XCTAssertEqual(store.size.height, PopoverSize.minimum.height)

        store.size = PopoverSize(width: 900, height: 500)
        XCTAssertEqual(store.size, PopoverSize(width: 900, height: 500))

        store.size = PopoverSize(width: 10, height: 20)
        XCTAssertEqual(store.size, .minimum)
    }
}
