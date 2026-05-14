import Foundation

final class TodoFileWatcher {
    private let url: URL
    private let interval: TimeInterval
    private var timer: DispatchSourceTimer?
    private var lastObservedModificationDate: Date?
    var onChange: (() -> Void)?

    init(url: URL, interval: TimeInterval = 1.0) {
        self.url = url
        self.interval = interval
    }

    deinit {
        stop()
    }

    func start() {
        lastObservedModificationDate = modificationDate()
        stop()

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + dispatchInterval, repeating: dispatchInterval)
        timer.setEventHandler { [weak self] in
            self?.checkForChange()
        }
        self.timer = timer
        timer.resume()
    }

    func stop() {
        timer?.setEventHandler {}
        timer?.cancel()
        timer = nil
    }

    func noteCurrentFileState() {
        lastObservedModificationDate = modificationDate()
    }

    private func checkForChange() {
        let currentModificationDate = modificationDate()
        guard currentModificationDate != lastObservedModificationDate else {
            return
        }

        lastObservedModificationDate = currentModificationDate
        onChange?()
    }

    private func modificationDate() -> Date? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        return attributes?[.modificationDate] as? Date
    }

    private var dispatchInterval: DispatchTimeInterval {
        .milliseconds(max(100, Int(interval * 1_000)))
    }
}
