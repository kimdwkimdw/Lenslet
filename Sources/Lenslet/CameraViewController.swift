import AppKit
import AVFoundation
import ImageIO
import LensletCore
import UniformTypeIdentifiers

final class CameraViewController: NSViewController, AVCapturePhotoCaptureDelegate {
    private let captureStore: CaptureStore
    private let onResize: (PopoverSize, Bool) -> Void
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "Lenslet.camera.session")
    private let photoOutput = AVCapturePhotoOutput()
    private let previewView = PreviewView()
    private let messageLabel = NSTextField(labelWithString: "")
    private var cameraAspectRatio = PopoverSize.defaultSize.width / PopoverSize.defaultSize.height
    private var isMirrored = true
    private var configured = false

    init(captureStore: CaptureStore, onResize: @escaping (PopoverSize, Bool) -> Void = { _, _ in }) {
        self.captureStore = captureStore
        self.onResize = onResize
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func loadView() {
        let rootView = NSView(frame: NSRect(origin: .zero, size: PopoverSize.defaultSize.nsSize))
        rootView.wantsLayer = true
        rootView.layer?.backgroundColor = NSColor.black.cgColor
        rootView.layer?.cornerRadius = 12
        rootView.layer?.masksToBounds = true

        previewView.translatesAutoresizingMaskIntoConstraints = false
        previewView.previewLayer = AVCaptureVideoPreviewLayer(session: session)
        rootView.addSubview(previewView)

        let titleLabel = NSTextField(labelWithString: "Lenslet")
        titleLabel.alignment = .center
        titleLabel.font = .systemFont(ofSize: 19.2, weight: .medium)
        titleLabel.textColor = .white
        titleLabel.shadow = {
            let shadow = NSShadow()
            shadow.shadowBlurRadius = 3
            shadow.shadowOffset = NSSize(width: 0, height: -1)
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
            return shadow
        }()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(titleLabel)

        let powerButton = iconButton(symbolName: "power", tooltip: "Quit Lenslet", action: #selector(quit))
        let captureButton = iconButton(symbolName: "camera.fill", tooltip: "Capture", action: #selector(capturePhoto))
        let folderButton = iconButton(symbolName: "folder.fill", tooltip: "Open Save Folder", action: #selector(openFolder))
        rootView.addSubview(powerButton)
        rootView.addSubview(captureButton)
        rootView.addSubview(folderButton)
        let mirrorButton = iconButton(symbolName: "mirror", tooltip: "Toggle Mirror", action: #selector(toggleMirror))
        rootView.addSubview(mirrorButton)

        let resizeHandle = ResizeHandleView(
            onResize: onResize,
            onAutoResize: { [weak self] in
                self?.resizeToCameraAspectRatio()
            }
        )
        resizeHandle.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(resizeHandle)

        messageLabel.alignment = .center
        messageLabel.font = .systemFont(ofSize: 17, weight: .medium)
        messageLabel.textColor = .white
        messageLabel.isHidden = true
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(messageLabel)

        NSLayoutConstraint.activate([
            previewView.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
            previewView.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
            previewView.topAnchor.constraint(equalTo: rootView.topAnchor),
            previewView.bottomAnchor.constraint(equalTo: rootView.bottomAnchor),

            powerButton.leadingAnchor.constraint(equalTo: rootView.leadingAnchor, constant: 12),
            powerButton.topAnchor.constraint(equalTo: rootView.topAnchor, constant: 12),
            powerButton.widthAnchor.constraint(equalToConstant: 36),
            powerButton.heightAnchor.constraint(equalToConstant: 36),

            titleLabel.centerXAnchor.constraint(equalTo: rootView.centerXAnchor),
            titleLabel.centerYAnchor.constraint(equalTo: powerButton.centerYAnchor),

            folderButton.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -12),
            folderButton.centerYAnchor.constraint(equalTo: powerButton.centerYAnchor),
            folderButton.widthAnchor.constraint(equalToConstant: 36),
            folderButton.heightAnchor.constraint(equalToConstant: 36),

            mirrorButton.trailingAnchor.constraint(equalTo: folderButton.leadingAnchor, constant: -16),
            mirrorButton.centerYAnchor.constraint(equalTo: powerButton.centerYAnchor),
            mirrorButton.widthAnchor.constraint(equalToConstant: 36),
            mirrorButton.heightAnchor.constraint(equalToConstant: 36),

            captureButton.trailingAnchor.constraint(equalTo: mirrorButton.leadingAnchor, constant: -16),
            captureButton.centerYAnchor.constraint(equalTo: powerButton.centerYAnchor),
            captureButton.widthAnchor.constraint(equalToConstant: 36),
            captureButton.heightAnchor.constraint(equalToConstant: 36),

            resizeHandle.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -6),
            resizeHandle.bottomAnchor.constraint(equalTo: rootView.bottomAnchor, constant: -6),
            resizeHandle.widthAnchor.constraint(equalToConstant: 28),
            resizeHandle.heightAnchor.constraint(equalToConstant: 28),

            messageLabel.centerXAnchor.constraint(equalTo: rootView.centerXAnchor),
            messageLabel.centerYAnchor.constraint(equalTo: rootView.centerYAnchor),
            messageLabel.leadingAnchor.constraint(greaterThanOrEqualTo: rootView.leadingAnchor, constant: 24),
            messageLabel.trailingAnchor.constraint(lessThanOrEqualTo: rootView.trailingAnchor, constant: -24)
        ])

        view = rootView
    }

    func startCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    granted ? self?.startSession() : self?.showMessage("Camera access is required.")
                }
            }
        default:
            showMessage("Camera access is disabled in System Settings.")
        }
    }

    func stopCamera() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    @objc private func capturePhoto() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard self.session.isRunning else {
                DispatchQueue.main.async { self.showMessage("Camera is starting.") }
                return
            }

            let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            if self.photoOutput.maxPhotoQualityPrioritization == .quality {
                settings.photoQualityPrioritization = .quality
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    @objc private func openFolder() {
        do {
            try captureStore.ensureDirectory()
            NSWorkspace.shared.open(captureStore.directory)
        } catch {
            showMessage("Could not open save folder.")
        }
    }

    @objc private func toggleMirror() {
        isMirrored.toggle()
        previewView.isMirrored = isMirrored
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        if error != nil {
            DispatchQueue.main.async { self.showMessage("Capture failed.") }
            return
        }

        guard let data = photo.fileDataRepresentation() else {
            DispatchQueue.main.async { self.showMessage("Capture failed.") }
            return
        }

        let shouldMirror = isMirrored
        let jpegData: Data

        if shouldMirror {
            guard let mirroredData = Self.mirroredJPEGData(from: data) else {
                DispatchQueue.main.async { self.showMessage("Capture failed.") }
                return
            }
            jpegData = mirroredData
        } else {
            jpegData = data
        }

        do {
            try captureStore.writeJPEG(jpegData)
        } catch {
            DispatchQueue.main.async { self.showMessage("Could not save photo.") }
        }
    }

    private func startSession() {
        showMessage(nil)

        sessionQueue.async { [weak self] in
            guard let self else { return }

            do {
                try self.configureSessionIfNeeded()
                if !self.session.isRunning {
                    self.session.startRunning()
                }
            } catch {
                DispatchQueue.main.async { self.showMessage(error.localizedDescription) }
            }
        }
    }

    private func configureSessionIfNeeded() throws {
        guard !configured else { return }

        guard let camera = AVCaptureDevice.default(for: .video) else {
            throw CameraError.noCamera
        }

        let input = try AVCaptureDeviceInput(device: camera)
        let cameraAspectRatio = Self.aspectRatio(for: camera)

        session.beginConfiguration()
        session.sessionPreset = .photo

        guard session.canAddInput(input) else {
            session.commitConfiguration()
            throw CameraError.cannotUseCamera
        }
        session.addInput(input)

        guard session.canAddOutput(photoOutput) else {
            session.commitConfiguration()
            throw CameraError.cannotUseCamera
        }
        session.addOutput(photoOutput)

        session.commitConfiguration()
        Self.setPreviewFrameRate(15, for: camera)
        configured = true

        DispatchQueue.main.async { [weak self] in
            self?.cameraAspectRatio = cameraAspectRatio
            self?.previewView.isMirrored = self?.isMirrored ?? true
        }
    }

    private func resizeToCameraAspectRatio() {
        let height = view.window?.contentView?.bounds.height ?? view.bounds.height
        onResize(PopoverSize(width: height * cameraAspectRatio, height: height), true)
    }

    private static func aspectRatio(for camera: AVCaptureDevice) -> Double {
        let dimensions = CMVideoFormatDescriptionGetDimensions(camera.activeFormat.formatDescription)
        let width = Double(dimensions.width)
        let height = Double(dimensions.height)

        guard width > 0, height > 0 else {
            return PopoverSize.defaultSize.width / PopoverSize.defaultSize.height
        }

        return max(width, height) / min(width, height)
    }

    private static func setPreviewFrameRate(_ fps: Double, for camera: AVCaptureDevice) {
        guard camera.activeFormat.videoSupportedFrameRateRanges.contains(where: {
            $0.minFrameRate <= fps && fps <= $0.maxFrameRate
        }) else {
            return
        }

        do {
            try camera.lockForConfiguration()
            defer { camera.unlockForConfiguration() }

            let frameDuration = CMTime(value: 1, timescale: CMTimeScale(fps))
            camera.activeVideoMinFrameDuration = frameDuration
            camera.activeVideoMaxFrameDuration = frameDuration
        } catch {
            return
        }
    }

    private static func mirroredJPEGData(from data: Data) -> Data? {
        guard
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else {
            return nil
        }

        let width = image.width
        let height = image.height
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.noneSkipLast.rawValue

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return nil
        }

        context.translateBy(x: CGFloat(width), y: 0)
        context.scaleBy(x: -1, y: 1)
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        guard let mirroredImage = context.makeImage() else {
            return nil
        }

        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            return nil
        }

        CGImageDestinationAddImage(
            destination,
            mirroredImage,
            [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary
        )

        guard CGImageDestinationFinalize(destination) else {
            return nil
        }

        return output as Data
    }

    private func showMessage(_ message: String?) {
        messageLabel.stringValue = message ?? ""
        messageLabel.isHidden = message == nil
    }

    private func iconButton(symbolName: String, tooltip: String, action: Selector) -> NSButton {
        let button = NSButton()
        let image = iconImage(named: symbolName)
        button.image = image
        button.imageScaling = .scaleProportionallyDown
        button.imagePosition = .imageOnly
        button.isBordered = false
        button.toolTip = tooltip
        button.target = self
        button.action = action
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }

    private func iconImage(named symbolName: String) -> NSImage? {
        let fileName: String
        switch symbolName {
        case "power":
            fileName = "power"
        case "mirror":
            fileName = "mirror"
        case "camera.fill":
            fileName = "camera"
        case "folder.fill":
            fileName = "folder"
        default:
            return nil
        }

        return Bundle.main.url(forResource: fileName, withExtension: "png", subdirectory: "Icons")
            .flatMap(NSImage.init(contentsOf:))
    }
}

private final class ResizeHandleView: NSView {
    private let onResize: (PopoverSize, Bool) -> Void
    private let onAutoResize: () -> Void
    private var dragStartScreenLocation = NSPoint.zero
    private var dragStartSize = NSSize.zero
    private var currentSize = PopoverSize.defaultSize

    init(onResize: @escaping (PopoverSize, Bool) -> Void, onAutoResize: @escaping () -> Void) {
        self.onResize = onResize
        self.onAutoResize = onAutoResize
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.white.withAlphaComponent(0.65).setStroke()

        for offset in stride(from: 6.0, through: 18.0, by: 6.0) {
            let path = NSBezierPath()
            path.lineWidth = 1.5
            path.move(to: NSPoint(x: bounds.maxX - offset, y: bounds.minY + 4))
            path.line(to: NSPoint(x: bounds.maxX - 4, y: bounds.minY + offset))
            path.stroke()
        }
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            onAutoResize()
            return
        }

        dragStartScreenLocation = NSEvent.mouseLocation
        dragStartSize = window?.contentView?.bounds.size ?? superview?.bounds.size ?? PopoverSize.defaultSize.nsSize
        currentSize = PopoverSize(width: dragStartSize.width, height: dragStartSize.height)
    }

    override func mouseDragged(with event: NSEvent) {
        currentSize = resizedSize(for: NSEvent.mouseLocation)
        onResize(currentSize, false)
    }

    override func mouseUp(with event: NSEvent) {
        currentSize = resizedSize(for: NSEvent.mouseLocation)
        onResize(currentSize, true)
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .resizeLeftRight)
    }

    private func resizedSize(for screenLocation: NSPoint) -> PopoverSize {
        let deltaX = screenLocation.x - dragStartScreenLocation.x
        let deltaY = screenLocation.y - dragStartScreenLocation.y
        return PopoverSize(width: dragStartSize.width + (deltaX * 2), height: dragStartSize.height - deltaY)
    }
}

private extension PopoverSize {
    var nsSize: NSSize {
        NSSize(width: width, height: height)
    }
}

private enum CameraError: LocalizedError {
    case noCamera
    case cannotUseCamera

    var errorDescription: String? {
        switch self {
        case .noCamera:
            "No camera found."
        case .cannotUseCamera:
            "Could not use the camera."
        }
    }
}

private final class PreviewView: NSView {
    var isMirrored = true {
        didSet {
            applyMirroring()
        }
    }

    var previewLayer: AVCaptureVideoPreviewLayer? {
        didSet {
            oldValue?.removeFromSuperlayer()
            guard let previewLayer else { return }
            previewLayer.videoGravity = .resizeAspectFill
            layer?.addSublayer(previewLayer)
            applyMirroring()
            needsLayout = true
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer?.frame = bounds
        applyMirroring()
        CATransaction.commit()
    }

    private func applyMirroring() {
        guard let connection = previewLayer?.connection, connection.isVideoMirroringSupported else { return }
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = isMirrored
    }
}
