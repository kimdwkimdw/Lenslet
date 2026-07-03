import AppKit
import LensletCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let sizeStore = PopoverSizeStore()
    private lazy var cameraViewController = CameraViewController(
        captureStore: CaptureStore(),
        onResize: { [weak self] size, isFinal in
            self?.resizePopover(to: size, persist: isFinal)
        }
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let button = statusItem.button {
            let image = Bundle.main.url(forResource: "status-bar", withExtension: "png", subdirectory: "Icons")
                .flatMap(NSImage.init(contentsOf:))
                ?? NSImage(systemSymbolName: "person.crop.rectangle", accessibilityDescription: "Lenslet")
            image?.isTemplate = true
            image?.size = NSSize(width: 18, height: 18)
            button.image = image
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover.behavior = .transient
        popover.contentSize = sizeStore.size.nsSize
        popover.contentViewController = cameraViewController
        popover.delegate = self
    }

    func applicationWillTerminate(_ notification: Notification) {
        cameraViewController.stopCamera()
    }

    func popoverWillShow(_ notification: Notification) {
        cameraViewController.startCamera()
    }

    func popoverDidClose(_ notification: Notification) {
        cameraViewController.stopCamera()
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func resizePopover(to size: PopoverSize, persist: Bool) {
        if persist {
            sizeStore.size = size
        }
        popover.contentSize = size.nsSize
    }
}

private extension PopoverSize {
    var nsSize: NSSize {
        NSSize(width: width, height: height)
    }
}
