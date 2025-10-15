#!/usr/bin/env swift

import Foundation

// MARK: - Configuration

struct Config {
    var indent: Int = 2
    var aliases: [String: String] = [:]

    static func load() -> Config {
        var config = Config()

        // Load from environment variables
        if let indentStr = ProcessInfo.processInfo.environment["GHOKIN_INDENT"],
           let indent = Int(indentStr) {
            config.indent = indent
        }

        if let aliasesStr = ProcessInfo.processInfo.environment["GHOKIN_ALIASES"],
           let data = aliasesStr.data(using: .utf8),
           let aliases = try? JSONSerialization.jsonObject(with: data) as? [String: String] {
            config.aliases = aliases
        }

        // Try to load from .ghokin.yml
        let possiblePaths = [
            ".ghokin.yml",
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".ghokin.yml").path
        ]

        for path in possiblePaths {
            if let content = try? String(contentsOfFile: path, encoding: .utf8) {
                config.parseYAML(content)
                break
            }
        }

        return config
    }

    mutating func parseYAML(_ content: String) {
        let lines = content.components(separatedBy: .newlines)
        var inAliases = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("#") || trimmed.isEmpty {
                continue
            }

            if trimmed.hasPrefix("indent:") {
                let parts = trimmed.components(separatedBy: ":")
                if parts.count == 2, let value = Int(parts[1].trimmingCharacters(in: .whitespaces)) {
                    indent = value
                }
            }

            if trimmed == "aliases:" {
                inAliases = true
                continue
            }

            if inAliases {
                if !line.hasPrefix(" ") && !line.hasPrefix("\t") {
                    inAliases = false
                    continue
                }

                let pattern = #"^\s+([^:]+):\s*"([^"]+)""#
                if let regex = try? NSRegularExpression(pattern: pattern),
                   let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) {
                    if let keyRange = Range(match.range(at: 1), in: line),
                       let valueRange = Range(match.range(at: 2), in: line) {
                        let key = String(line[keyRange]).trimmingCharacters(in: .whitespaces)
                        let value = String(line[valueRange])
                        aliases[key] = value
                    }
                }
            }
        }
    }
}

// MARK: - Gherkin Token Types

enum TokenType: String {
    case feature = "Feature"
    case background = "Background"
    case scenario = "Scenario"
    case scenarioOutline = "Scenario Outline"
    case examples = "Examples"
    case given = "Given"
    case when = "When"
    case then = "Then"
    case and = "And"
    case but = "But"
    case rule = "Rule"
    case comment
    case tag
    case table
    case docString
    case description
    case empty
    case language

    var indent: Int {
        switch self {
        case .feature: return 0
        case .background, .scenario, .scenarioOutline, .rule: return 1
        case .given, .when, .then, .and, .but, .examples: return 2
        case .table, .docString: return 3
        case .description: return 1
        case .comment, .tag: return 0
        case .empty, .language: return 0
        }
    }
}

// MARK: - Gherkin Line

struct GherkinLine {
    let type: TokenType
    let content: String
    let originalLine: String

    init(line: String) {
        originalLine = line
        let trimmed = line.trimmingCharacters(in: .whitespaces)

        if trimmed.isEmpty {
            type = .empty
            content = ""
        } else if trimmed.hasPrefix("#") {
            type = trimmed.hasPrefix("# language:") ? .language : .comment
            content = trimmed
        } else if trimmed.hasPrefix("@") {
            type = .tag
            content = trimmed
        } else if trimmed.hasPrefix("|") {
            type = .table
            content = trimmed
        } else if trimmed.hasPrefix("\"\"\"") {
            type = .docString
            content = trimmed
        } else if let keyword = GherkinLine.extractKeyword(from: trimmed) {
            type = keyword.type
            content = keyword.formatted
        } else {
            type = .description
            content = trimmed
        }
    }

    static func extractKeyword(from line: String) -> (type: TokenType, formatted: String)? {
        let keywords: [(String, TokenType)] = [
            ("Feature:", .feature),
            ("Fonctionnalité:", .feature),
            ("Función:", .feature),
            ("Background:", .background),
            ("Contexte:", .background),
            ("Antecedentes:", .background),
            ("Scenario Outline:", .scenarioOutline),
            ("Scénario:", .scenario),
            ("Scenario:", .scenario),
            ("Esquema del escenario:", .scenarioOutline),
            ("Examples:", .examples),
            ("Exemples:", .examples),
            ("Ejemplos:", .examples),
            ("Rule:", .rule),
            ("Regla:", .rule),
            ("Règle:", .rule),
            ("Given ", .given),
            ("Dado ", .given),
            ("Soit ", .given),
            ("When ", .when),
            ("Cuando ", .when),
            ("Quand ", .when),
            ("Then ", .then),
            ("Entonces ", .then),
            ("Alors ", .then),
            ("And ", .and),
            ("Y ", .and),
            ("Et ", .and),
            ("But ", .but),
            ("Pero ", .but),
            ("Mais ", .but)
        ]

        for (keyword, type) in keywords {
            if line.hasPrefix(keyword) {
                let text = String(line.dropFirst(keyword.count)).trimmingCharacters(in: .whitespaces)
                if keyword.hasSuffix(":") {
                    let keywordWithoutColon = String(keyword.dropLast())
                    return (type, "\(keywordWithoutColon): \(text)")
                } else {
                    return (type, "\(keyword.trimmingCharacters(in: .whitespaces)) \(text)")
                }
            }
        }
        return nil
    }
}

// MARK: - Table Formatter

struct TableFormatter {
    let rows: [String]

    func format(baseIndent: String) -> [String] {
        var tableRows: [[String]] = []
        var columnWidths: [Int] = []

        // Parse all rows and calculate column widths
        for row in rows {
            let cells = parseCells(from: row)
            tableRows.append(cells)

            for (index, cell) in cells.enumerated() {
                let width = cell.count
                if index >= columnWidths.count {
                    columnWidths.append(width)
                } else if width > columnWidths[index] {
                    columnWidths[index] = width
                }
            }
        }

        // Format rows with proper alignment
        return tableRows.map { cells in
            var formattedRow = "|"
            for (index, cell) in cells.enumerated() {
                let width = index < columnWidths.count ? columnWidths[index] : 0
                let padded = cell.padding(toLength: width, withPad: " ", startingAt: 0)
                formattedRow += " \(padded) |"
            }
            return baseIndent + formattedRow
        }
    }

    func parseCells(from row: String) -> [String] {
        var cells: [String] = []
        let trimmed = row.trimmingCharacters(in: .whitespaces)
        let parts = trimmed.components(separatedBy: "|")

        // Skip first and last (empty before first | and after last |)
        for i in 1..<parts.count-1 {
            cells.append(parts[i].trimmingCharacters(in: .whitespaces))
        }

        return cells
    }
}

// MARK: - Gherkin Formatter

class GherkinFormatter {
    let config: Config
    var ruleLevel = 0
    var afterFeature = false
    var afterScenario = false
    var inDocString = false
    var tableBuffer: [String] = []

    init(config: Config) {
        self.config = config
    }

    func format(content: String) -> String {
        let lines = content.components(separatedBy: .newlines)
        var formattedLines: [String] = []

        for line in lines {
            let gherkinLine = GherkinLine(line: line)

            // Handle table buffering
            if gherkinLine.type == .table {
                tableBuffer.append(gherkinLine.content)
                continue
            }

            // Flush table buffer if we have one
            if !tableBuffer.isEmpty {
                let baseIndent = makeIndent(3 + (ruleLevel > 0 ? 1 : 0))
                let formatter = TableFormatter(rows: tableBuffer)
                formattedLines.append(contentsOf: formatter.format(baseIndent: baseIndent))
                tableBuffer.removeAll()
            }

            // Process current line
            formattedLines.append(formatLine(gherkinLine))
        }

        // Flush any remaining table
        if !tableBuffer.isEmpty {
            let baseIndent = makeIndent(3 + (ruleLevel > 0 ? 1 : 0))
            let formatter = TableFormatter(rows: tableBuffer)
            formattedLines.append(contentsOf: formatter.format(baseIndent: baseIndent))
        }

        return formattedLines.joined(separator: "\n") + "\n"
    }

    func formatLine(_ line: GherkinLine) -> String {
        switch line.type {
        case .empty:
            return ""

        case .feature:
            afterFeature = true
            afterScenario = false
            return line.content

        case .rule:
            ruleLevel = 1
            return makeIndent(1) + line.content

        case .background, .scenario, .scenarioOutline:
            afterFeature = false
            afterScenario = true
            let level = 1 + ruleLevel
            return makeIndent(level) + line.content

        case .examples:
            let level = 2 + ruleLevel
            return makeIndent(level) + line.content

        case .given, .when, .then, .and, .but:
            afterFeature = false
            let level = 2 + ruleLevel
            return makeIndent(level) + line.content

        case .docString:
            inDocString.toggle()
            let level = 3 + ruleLevel
            return makeIndent(level) + line.content

        case .description:
            if afterFeature {
                return makeIndent(1) + line.content
            } else if afterScenario {
                let level = 2 + ruleLevel
                return makeIndent(level) + line.content
            }
            return line.content

        case .comment:
            if afterScenario {
                return makeIndent(2) + line.content
            } else if afterFeature {
                return makeIndent(1) + line.content
            }
            return line.content

        case .tag:
            if afterScenario {
                return makeIndent(2) + line.content
            }
            return line.content

        case .language:
            return line.content

        case .table:
            // Should be buffered, but handle just in case
            return line.content
        }
    }

    func makeIndent(_ level: Int) -> String {
        return String(repeating: " ", count: level * config.indent)
    }
}

// MARK: - File Operations

class FileProcessor {
    let config: Config

    init(config: Config) {
        self.config = config
    }

    func formatStdout(path: String?) throws {
        let content: String

        if let path = path {
            content = try String(contentsOfFile: path, encoding: .utf8)
        } else {
            // Read from stdin
            var input = ""
            while let line = readLine(strippingNewline: false) {
                input += line
            }
            content = input
        }

        let formatter = GherkinFormatter(config: config)
        let formatted = formatter.format(content: content)
        print(formatted, terminator: "")
    }

    func formatReplace(path: String, extensions: [String]) throws {
        var files: [String] = []

        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false

        guard fileManager.fileExists(atPath: path, isDirectory: &isDirectory) else {
            throw ProcessError.pathNotFound(path)
        }

        if isDirectory.boolValue {
            files = try findFeatureFiles(in: path, extensions: extensions)
        } else {
            files = [path]
        }

        if files.isEmpty {
            printSuccess("No files found to format")
            return
        }

        var errorCount = 0

        for file in files {
            do {
                let content = try String(contentsOfFile: file, encoding: .utf8)
                let formatter = GherkinFormatter(config: config)
                let formatted = formatter.format(content: content)
                try formatted.write(toFile: file, atomically: true, encoding: .utf8)
            } catch {
                printError("Failed to format: \(file)")
                errorCount += 1
            }
        }

        if errorCount > 0 {
            exit(1)
        }

        printSuccess("\"\(path)\" formatted")
    }

    func check(path: String, extensions: [String]) throws {
        var files: [String] = []

        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false

        guard fileManager.fileExists(atPath: path, isDirectory: &isDirectory) else {
            throw ProcessError.pathNotFound(path)
        }

        if isDirectory.boolValue {
            files = try findFeatureFiles(in: path, extensions: extensions)
        } else {
            files = [path]
        }

        if files.isEmpty {
            printSuccess("No files found to check")
            return
        }

        var errorCount = 0

        for file in files {
            do {
                let content = try String(contentsOfFile: file, encoding: .utf8)
                let formatter = GherkinFormatter(config: config)
                let formatted = formatter.format(content: content)

                if content != formatted {
                    printError("File is not properly formatted: \(file)")
                    errorCount += 1
                }
            } catch {
                printError("Error processing: \(file)")
                errorCount += 1
            }
        }

        if errorCount > 0 {
            exit(1)
        }

        printSuccess("\"\(path)\" is well formatted")
    }

    func findFeatureFiles(in directory: String, extensions: [String]) throws -> [String] {
        let fileManager = FileManager.default
        var files: [String] = []

        guard let enumerator = fileManager.enumerator(atPath: directory) else {
            return []
        }

        while let file = enumerator.nextObject() as? String {
            let fullPath = (directory as NSString).appendingPathComponent(file)
            let ext = (file as NSString).pathExtension

            if extensions.contains(ext) {
                files.append(fullPath)
            }
        }

        return files
    }
}

// MARK: - Error Handling

enum ProcessError: Error, CustomStringConvertible {
    case pathNotFound(String)
    case invalidArguments(String)

    var description: String {
        switch self {
        case .pathNotFound(let path):
            return "Path not found: \(path)"
        case .invalidArguments(let message):
            return message
        }
    }
}

// MARK: - Output Helpers

func printError(_ message: String) {
    fputs("\u{001B}[0;31mError: \(message)\u{001B}[0m\n", stderr)
}

func printSuccess(_ message: String) {
    print("\u{001B}[0;32m\(message)\u{001B}[0m")
}

func printUsage() {
    print("""
    Clean and/or apply transformation on gherkin files

    Usage:
      ghokin.swift [command]

    Available Commands:
      check       Check a file/folder is well formatted
      fmt         Format a feature file/folder
      help        Show this help message

    Flags:
      --config string   config file
      -h, --help       help for ghokin

    Use "ghokin.swift [command] --help" for more information about a command.
    """)
}

func printFmtUsage() {
    print("""
    Format a feature file/folder

    Usage:
      ghokin.swift fmt [command]

    Available Commands:
      stdout      Format stdin or a file and dump the result on stdout
      replace     Format and replace a file or a pool of files in folder

    Flags:
      -h, --help   help for fmt
    """)
}

func printCheckUsage() {
    print("""
    Check a file/folder is well formatted

    Usage:
      ghokin.swift check [file or folder path]

    Flags:
      -e, --extensions   Define file extensions to use (default: feature)
      -h, --help        help for check
    """)
}

// MARK: - Main

func main() {
    let args = Array(CommandLine.arguments.dropFirst())

    if args.isEmpty || args[0] == "help" || args[0] == "-h" || args[0] == "--help" {
        printUsage()
        return
    }

    let config = Config.load()
    let processor = FileProcessor(config: config)

    do {
        switch args[0] {
        case "fmt":
            if args.count < 2 {
                printFmtUsage()
                return
            }

            switch args[1] {
            case "stdout":
                let path = args.count > 2 ? args[2] : nil
                try processor.formatStdout(path: path)

            case "replace":
                guard args.count > 2 else {
                    throw ProcessError.invalidArguments("you must provide a filename or a folder as argument")
                }

                var extensions = ["feature"]
                var pathArg = args[2]

                // Parse flags
                var i = 2
                while i < args.count {
                    if args[i] == "-e" || args[i] == "--extensions" {
                        if i + 1 < args.count {
                            extensions = args[i + 1].components(separatedBy: ",")
                            i += 2
                        }
                    } else {
                        pathArg = args[i]
                        i += 1
                    }
                }

                try processor.formatReplace(path: pathArg, extensions: extensions)

            default:
                printFmtUsage()
            }

        case "check":
            guard args.count > 1 else {
                throw ProcessError.invalidArguments("you must provide a filename or a folder as argument")
            }

            var extensions = ["feature"]
            var pathArg = args[1]

            // Parse flags
            var i = 1
            while i < args.count {
                if args[i] == "-e" || args[i] == "--extensions" {
                    if i + 1 < args.count {
                        extensions = args[i + 1].components(separatedBy: ",")
                        i += 2
                    }
                } else {
                    pathArg = args[i]
                    i += 1
                }
            }

            try processor.check(path: pathArg, extensions: extensions)

        default:
            printError("Unknown command: \(args[0])")
            printUsage()
            exit(1)
        }
    } catch {
        printError(error.localizedDescription)
        exit(1)
    }
}

main()
