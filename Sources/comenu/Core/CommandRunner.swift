import Foundation
import os

struct CommandResult: Equatable, Sendable {
    var status: Int32
    var output: String
}

/// Every shell call goes through this seam so tests can fake it and never
/// touch the real system setting.
protocol CommandRunner: Sendable {
    func run(_ executable: String, _ arguments: [String]) async -> CommandResult
}

/// Console.app: filter by subsystem com.fuongz.comenu.
let commandLog = Logger(subsystem: "com.fuongz.comenu", category: "command")

struct ProcessRunner: CommandRunner {
    func run(_ executable: String, _ arguments: [String]) async -> CommandResult {
        await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            let line = ([executable] + arguments).joined(separator: " ")
            do {
                try process.run()
            } catch {
                commandLog.error("\(line, privacy: .public) failed to launch: \(error.localizedDescription, privacy: .public)")
                return CommandResult(status: -1, output: error.localizedDescription)
            }
            // Read before waiting, otherwise a full pipe would block the child.
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let output = String(decoding: data, as: UTF8.self)
            commandLog.notice("\(line, privacy: .public) -> exit \(process.terminationStatus) \(output, privacy: .public)")
            return CommandResult(status: process.terminationStatus, output: output)
        }.value
    }
}
