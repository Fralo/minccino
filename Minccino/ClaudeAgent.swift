import Foundation
import os

/// What a finished (or killed) process produced.
struct ProcessResult: Sendable {
    let exitStatus: Int32
    let standardOutput: String
    let standardError: String
    let timedOut: Bool
}

enum ProcessLaunchError: Error, Sendable {
    /// The process could not be started; the associated value is the system's description.
    case couldNotStart(String)
}

/// The process side of the agent: finding the executable and running it. Knows nothing about
/// prompts, arguments or how results are interpreted.
@MainActor
final class ClaudeAgent {
    private var cachedExecutable: URL?

    init() {}

    /// The agent executable, or nil when it is not installed. Checks, in order,
    /// ~/.local/bin/claude, /opt/homebrew/bin/claude, /usr/local/bin/claude, then asks the
    /// user's login shell once (`command -v claude`). A successful result is cached for the
    /// lifetime of the object; a failed lookup is retried on the next call so that installing
    /// the agent does not require relaunching the app.
    func locateExecutable() async -> URL? {
        if let cachedExecutable { return cachedExecutable }
        let fileManager = FileManager.default
        let home = fileManager.homeDirectoryForCurrentUser.path
        let candidates = ["\(home)/.local/bin/claude", "/opt/homebrew/bin/claude", "/usr/local/bin/claude"]
        var found = candidates.first { fileManager.isExecutableFile(atPath: $0) }
        if found == nil {
            let shell = ProcessInfo.processInfo.environment["SHELL"].flatMap { $0.isEmpty ? nil : $0 } ?? "/bin/zsh"
            if let result = try? await run(
                executable: URL(fileURLWithPath: shell),
                arguments: ["-l", "-c", "command -v claude"],
                input: "",
                timeout: .seconds(5)
            ), !result.timedOut,
               let line = result.standardOutput.split(whereSeparator: \.isNewline).first.map(String.init),
               line.hasPrefix("/"), fileManager.isExecutableFile(atPath: line) {
                found = line
            }
        }
        cachedExecutable = found.map { URL(fileURLWithPath: $0) }
        return cachedExecutable
    }

    /// Runs `executable` with `arguments`, writing `input` (UTF-8) to standard input and then
    /// closing it. Never goes through a shell. Kills the process if it runs longer than `timeout`.
    func run(executable: URL, arguments: [String], input: String, timeout: Duration) async throws(ProcessLaunchError) -> ProcessResult {
        try await Self.execute(executable: executable, arguments: arguments, input: Data(input.utf8), timeout: timeout)
    }

    @concurrent
    private nonisolated static func execute(executable: URL, arguments: [String], input: Data, timeout: Duration) async throws(ProcessLaunchError) -> ProcessResult {
        let fileManager = FileManager.default
        let workDirectory = fileManager.temporaryDirectory
            .appendingPathComponent("minccino-\(UUID().uuidString)", isDirectory: true)
        do {
            try fileManager.createDirectory(at: workDirectory, withIntermediateDirectories: true)
        } catch {
            throw .couldNotStart(error.localizedDescription)
        }
        defer { try? fileManager.removeItem(at: workDirectory) }

        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = workDirectory
        let stdinPipe = Pipe(), stdoutPipe = Pipe(), stderrPipe = Pipe()
        process.standardInput = stdinPipe
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        let state = OSAllocatedUnfairLock(initialState: RunState())
        process.terminationHandler = { _ in
            state.withLock { s -> CheckedContinuation<Void, Never>? in
                s.exited = true
                defer { s.waiter = nil }
                return s.waiter
            }?.resume()
        }

        // A write to a process that already exited must fail with EPIPE, not kill the app with SIGPIPE.
        let stdinHandle = stdinPipe.fileHandleForWriting
        _ = fcntl(stdinHandle.fileDescriptor, F_SETNOSIGPIPE, 1)

        do {
            try process.run()
        } catch {
            throw .couldNotStart(error.localizedDescription)
        }
        let pid = process.processIdentifier

        // Same as Process.terminate(), then SIGKILL 2 s later if still running.
        let stop: @Sendable () -> Void = {
            guard !state.withLock({ $0.exited }) else { return }
            kill(pid, SIGTERM)
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
                if !state.withLock({ $0.exited }) { kill(pid, SIGKILL) }
            }
        }

        // Read both streams and write stdin concurrently so no pipe buffer can deadlock us.
        let output = PipeReader(stdoutPipe.fileHandleForReading)
        let errors = PipeReader(stderrPipe.fileHandleForReading)
        DispatchQueue.global().async {
            try? stdinHandle.write(contentsOf: input)
            try? stdinHandle.close()
        }

        let timer = Task {
            try? await Task.sleep(for: timeout)
            guard !Task.isCancelled else { return }
            let fire = state.withLock { s -> Bool in
                guard !s.exited else { return false }
                s.timedOut = true
                return true
            }
            if fire { stop() }
        }

        // Not cancellation-aware on purpose: after cancelling we still wait for the process to die.
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                let alreadyExited = state.withLock { s -> Bool in
                    if !s.exited { s.waiter = continuation }
                    return s.exited
                }
                if alreadyExited { continuation.resume() }
            }
        } onCancel: {
            stop()
        }
        timer.cancel()

        // A grandchild may still hold the pipes open after the process ended (FR-019): allow 1 s for the rest, then stop reading.
        let grace = ContinuousClock.now + .seconds(1)
        while !(output.reachedEnd && errors.reachedEnd), ContinuousClock.now < grace {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return ProcessResult(
            exitStatus: process.terminationStatus,
            standardOutput: String(decoding: output.finish(), as: UTF8.self),
            standardError: String(decoding: errors.finish(), as: UTF8.self),
            timedOut: state.withLock { $0.timedOut }
        )
    }

    private struct RunState: Sendable {
        var exited = false
        var timedOut = false
        var waiter: CheckedContinuation<Void, Never>?
    }

    /// Collects what a pipe delivers until end-of-file or `finish()`, without blocking a thread.
    private final class PipeReader: Sendable {
        private let handle: FileHandle
        private let state = OSAllocatedUnfairLock(initialState: (data: Data(), atEnd: false))

        init(_ handle: FileHandle) {
            self.handle = handle
            handle.readabilityHandler = { [state] handle in
                let chunk = handle.availableData
                state.withLock { if chunk.isEmpty { $0.atEnd = true } else { $0.data.append(chunk) } }
                if chunk.isEmpty { handle.readabilityHandler = nil }
            }
        }

        var reachedEnd: Bool { state.withLock { $0.atEnd } }

        /// Stops reading and returns what arrived. The descriptor closes when the handle is released,
        /// not here, so a handler still running cannot read a closed handle.
        func finish() -> Data {
            handle.readabilityHandler = nil
            return state.withLock { $0.data }
        }
    }
}
