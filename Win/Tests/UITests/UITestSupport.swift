import WinUI

struct UITestError: Error, CustomStringConvertible {

    init(_ description: String) {
        self.description = description
    }

    // MARK: - CustomStringConvertible

    let description: String
}

/// Waits until `condition` is true, and fails the test if that takes too long. Use this instead of fixed delays: the
/// app keeps running while the test waits, and the test continues as soon as possible.
@MainActor
func wait(for description: String, timeout: Swift.Duration = .seconds(5), until condition: () -> Bool) async throws {
    let deadline = ContinuousClock.now.advanced(by: timeout)
    while !condition() {
        guard ContinuousClock.now < deadline else {
            throw UITestError("Timed out waiting for \(description)")
        }
        try await Task.sleep(for: .milliseconds(10))
    }
}
