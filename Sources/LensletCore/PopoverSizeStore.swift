import Foundation

public struct PopoverSize: Equatable {
    public static let minimum = PopoverSize(width: 360, height: 240)
    public static let defaultSize = PopoverSize(width: 640, height: minimum.height)

    public let width: Double
    public let height: Double

    public init(width: Double, height: Double) {
        self.width = max(360, width)
        self.height = max(240, height)
    }
}

public struct PopoverSizeStore {
    private let defaults: UserDefaults
    private let widthKey = "popoverWidth"
    private let heightKey = "popoverHeight"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var size: PopoverSize {
        get {
            guard defaults.object(forKey: widthKey) != nil,
                  defaults.object(forKey: heightKey) != nil
            else {
                return .defaultSize
            }

            return PopoverSize(
                width: defaults.double(forKey: widthKey),
                height: defaults.double(forKey: heightKey)
            )
        }
        nonmutating set {
            defaults.set(newValue.width, forKey: widthKey)
            defaults.set(newValue.height, forKey: heightKey)
        }
    }
}
