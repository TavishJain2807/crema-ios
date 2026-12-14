import CoreNFC
import Foundation

@MainActor
final class CremaNFCWriter: NSObject, ObservableObject, NFCNDEFReaderSessionDelegate {
    @Published var isWriting = false
    @Published var statusMessage: String?
    @Published var didFailMissingEntitlement = false

    private var session: NFCNDEFReaderSession?
    private var pendingURL: URL?
    private var completion: ((Result<String, Error>) -> Void)?

    var isHardwareAvailable: Bool {
        NFCNDEFReaderSession.readingAvailable
    }

    func write(urlString: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(.failure(CremaAPIError.httpError(400, "Invalid NFC URL.")))
            return
        }
        guard NFCNDEFReaderSession.readingAvailable else {
            didFailMissingEntitlement = true
            completion(.failure(CremaAPIError.httpError(403, "NFC hardware or CoreNFC entitlement is unavailable on this device/signing profile.")))
            return
        }

        didFailMissingEntitlement = false
        pendingURL = url
        self.completion = completion
        isWriting = true
        statusMessage = "Hold the top of your iPhone near an NFC tag…"

        let newSession = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
        newSession.alertMessage = "Hold the top of your iPhone near your NFC sticker to write Crema."
        self.session = newSession
        newSession.begin()
    }

    nonisolated func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {}

    nonisolated func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        let nsErr = error as NSError
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isWriting = false
            self.session = nil
            // Error 200 = user cancelled, 204 = first NDEF read completed cleanly
            if nsErr.code == 200 || nsErr.code == 204 {
                self.statusMessage = nil
                return
            }
            if nsErr.code == 2 || nsErr.localizedDescription.lowercased().contains("entitlement") {
                self.didFailMissingEntitlement = true
            }
            self.statusMessage = error.localizedDescription
            self.completion?(.failure(error))
            self.completion = nil
        }
    }

    nonisolated func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {}

    nonisolated func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard tags.count == 1, let tag = tags.first else {
            session.alertMessage = "More than one tag detected. Hold near one sticker at a time."
            session.restartPolling()
            return
        }

        Task { @MainActor [weak self] in
            guard let self, let url = self.pendingURL,
                  let payload = NFCNDEFPayload.wellKnownTypeURIPayload(url: url) else {
                session.invalidate(errorMessage: "Could not encode URL record.")
                return
            }
            let message = NFCNDEFMessage(records: [payload])

            session.connect(to: tag) { connectErr in
                if let connectErr {
                    session.invalidate(errorMessage: connectErr.localizedDescription)
                    return
                }
                tag.queryNDEFStatus { status, capacity, queryErr in
                    if let queryErr {
                        session.invalidate(errorMessage: queryErr.localizedDescription)
                        return
                    }
                    switch status {
                    case .notSupported:
                        session.invalidate(errorMessage: "Tag is not NDEF-compatible.")
                    case .readOnly:
                        session.invalidate(errorMessage: "This NFC tag is locked read-only.")
                    case .readWrite:
                        if message.length > capacity {
                            session.invalidate(errorMessage: "Tag capacity (\(capacity) B) is too small.")
                            return
                        }
                        tag.writeNDEF(message) { writeErr in
                            if let writeErr {
                                session.invalidate(errorMessage: writeErr.localizedDescription)
                                Task { @MainActor in
                                    self.completion?(.failure(writeErr))
                                    self.completion = nil
                                }
                            } else {
                                session.alertMessage = "Crema NFC tag programmed!"
                                session.invalidate()
                                Task { @MainActor in
                                    self.isWriting = false
                                    self.statusMessage = "Tag written cleanly!"
                                    self.completion?(.success(url.absoluteString))
                                    self.completion = nil
                                }
                            }
                        }
                    @unknown default:
                        session.invalidate(errorMessage: "Unknown NFC tag status.")
                    }
                }
            }
        }
    }
}
