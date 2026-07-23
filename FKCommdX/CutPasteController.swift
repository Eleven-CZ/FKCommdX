import AppKit

final class CutPasteController {
    var onStateChange: (() -> Void)?
    var onMessage: ((_ message: String, _ shouldBeep: Bool) -> Void)?

    private let pasteboard = NSPasteboard.general
    private var pendingURLs: [URL] = []
    private var pendingPasteboardChangeCount: Int?
    private var pasteboardChangeCountBeforeCut = 0
    private var captureGeneration = 0
    private var isPreparingCut = false
    private var isPasteRequested = false

    var pendingItemCount: Int {
        pendingURLs.count
    }

    func beginCut() {
        captureGeneration += 1
        let generation = captureGeneration

        pendingURLs = []
        pendingPasteboardChangeCount = nil
        pasteboardChangeCountBeforeCut = pasteboard.changeCount
        isPreparingCut = true
        isPasteRequested = false
        onStateChange?()

        KeyboardEventSynthesizer.copy()

        capturePasteboard(after: 0.06, generation: generation, isFinalAttempt: false)
        capturePasteboard(after: 0.18, generation: generation, isFinalAttempt: false)
        capturePasteboard(after: 0.45, generation: generation, isFinalAttempt: true)
    }

    func canPasteCutItems() -> Bool {
        if isPreparingCut {
            if !finalizeCutFromPasteboard() {
                return true
            }
        }

        guard !pendingURLs.isEmpty,
              let expectedChangeCount = pendingPasteboardChangeCount,
              pasteboard.changeCount == expectedChangeCount else {
            if !pendingURLs.isEmpty || isPreparingCut {
                cancel()
            }
            return false
        }

        return true
    }

    func pasteCutItems() {
        if isPreparingCut, !finalizeCutFromPasteboard() {
            isPasteRequested = true
            return
        }

        performPaste()
    }

    private func performPaste() {
        guard canPasteCutItems() else { return }

        let movedItemCount = pendingURLs.count
        KeyboardEventSynthesizer.moveFinderItemsHere()
        clearState()
        onMessage?("已请求移动 \(movedItemCount) 项", false)
    }

    func cancel() {
        guard isPreparingCut || !pendingURLs.isEmpty else { return }
        captureGeneration += 1
        clearState()
    }

    private func capturePasteboard(after delay: TimeInterval, generation: Int, isFinalAttempt: Bool) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self,
                  self.captureGeneration == generation,
                  self.isPreparingCut else {
                return
            }

            if self.finalizeCutFromPasteboard() {
                return
            }

            if isFinalAttempt {
                self.clearState()
                self.onMessage?("未检测到 Finder 选中项", true)
            }
        }
    }

    @discardableResult
    private func finalizeCutFromPasteboard() -> Bool {
        guard pasteboard.changeCount != pasteboardChangeCountBeforeCut else {
            return false
        }

        let urls = fileURLsOnPasteboard()
        guard !urls.isEmpty else {
            return false
        }

        pendingURLs = urls
        pendingPasteboardChangeCount = pasteboard.changeCount
        isPreparingCut = false
        onStateChange?()

        if isPasteRequested {
            isPasteRequested = false
            DispatchQueue.main.async { [weak self] in
                self?.performPaste()
            }
        }

        return true
    }

    private func fileURLsOnPasteboard() -> [URL] {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [
            .urlReadingFileURLsOnly: true
        ]

        let objects = pasteboard.readObjects(forClasses: [NSURL.self], options: options) ?? []
        var seenPaths = Set<String>()

        return objects.compactMap { object in
            guard let url = object as? URL, url.isFileURL else { return nil }
            let standardizedURL = url.standardizedFileURL
            guard seenPaths.insert(standardizedURL.path).inserted else { return nil }
            return standardizedURL
        }
    }

    private func clearState() {
        pendingURLs = []
        pendingPasteboardChangeCount = nil
        isPreparingCut = false
        isPasteRequested = false
        onStateChange?()
    }
}
