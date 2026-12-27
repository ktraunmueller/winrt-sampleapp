import Foundation
import ucrt
import WinUI

/// Runs the UI tests. Pass a regular expression to run only the tests whose identifiers match it.
@main
struct UITestMain {
    static func main() {
        UITestApplication.main()
    }
}

/// Runs all tests in one process, one after another, in a real WinUI application. Each test opens its own window.
final class UITestApplication: SwiftApplication {

    // MARK: - SwiftApplication

    override class var windowsAppSdkSelfContained: Bool { true }

    override class var runLoop: RunLoop {
        let runLoop = super.runLoop
        return { queue in
            // Without this, the application would end when the first test closes its window.
            Application.current.dispatcherShutdownMode = .onExplicitShutdown
            return try runLoop(queue)
        }
    }

    override func onLaunched(_ args: WinUI.LaunchActivatedEventArgs) {
        super.onLaunched(args)
        Task { @MainActor in
            var didPass = false
            do {
                didPass = try await runTests(filter: CommandLine.arguments.dropFirst().first)
            } catch {
                print("Failed to run the tests: \(error)")
            }
            ucrt.exit(didPass ? EXIT_SUCCESS : EXIT_FAILURE)
        }
    }
}

private typealias EntryPoint = @convention(thin) @Sendable (
    _ configurationJSON: UnsafeRawBufferPointer?,
    _ recordHandler: @escaping @Sendable (UnsafeRawBufferPointer) -> Void
) async throws -> Bool

/// Swift Testing's stable entry point for running tests without `swift test`. It prints the results to the console.
@_extern(c, "swt_abiv0_getEntryPoint")
private func swt_abiv0_getEntryPoint() -> UnsafeRawPointer

private func runTests(filter: String?) async throws -> Bool {
    // The tests share the desktop with its one mouse and keyboard, so they can't run in parallel.
    var configuration: [String: Any] = ["parallel": false, "eventStreamVersion": 0]
    if let filter {
        configuration["filter"] = [filter]
    }
    let json = try JSONSerialization.data(withJSONObject: configuration)
    // `Data` only lends its bytes to synchronous code, so they are copied.
    let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: json.count, alignment: 1)
    defer {
        buffer.deallocate()
    }
    json.copyBytes(to: buffer)
    let entryPoint = unsafeBitCast(swt_abiv0_getEntryPoint(), to: EntryPoint.self)
    let testCounter = TestCounter()
    // Swift Testing looks for the tests in all loaded DLLs. On a busy computer, it occasionally finds none while the
    // app is still starting, so it gets a few attempts.
    for _ in 1...3 {
        let didPass = try await entryPoint(UnsafeRawBufferPointer(buffer)) {
            testCounter.count($0)
        }
        if testCounter.startedCount > 0 {
            return didPass
        }
        try await Task.sleep(for: .milliseconds(500))
    }
    // Swift Testing would count this as passed, but the filter may have a typo.
    throw UITestError("no tests found")
}

/// Counts the tests in Swift Testing's event stream, which consists of JSON records.
private final class TestCounter: @unchecked Sendable {

    private let lock = NSLock()
    private var count = 0

    var startedCount: Int {
        lock.withLock { count }
    }

    /// Swift Testing may call this on any thread.
    func count(_ record: UnsafeRawBufferPointer) {
        guard let json = try? JSONSerialization.jsonObject(with: Data(record)) as? [String: Any],
              let event = json["payload"] as? [String: Any], event["kind"] as? String == "testStarted" else {
            return
        }
        lock.withLock { count += 1 }
    }
}
