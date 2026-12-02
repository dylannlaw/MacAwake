import Foundation

/// Tells whether Claude Code or Codex is in the middle of a turn, from the session transcripts they
/// already write. Nothing to set up. CPU alone can't tell an agent waiting on a slow model reply (or on a
/// quiet tool, such as a CI watcher) from an idle one, but the last entry of its transcript can: a prompt
/// or a tool result waiting for the model, or a tool call that hasn't returned, means the turn is open.
///
/// - Claude Code: `~/.claude/projects/<project>/<session>.jsonl`
/// - Codex: `~/.codex/sessions/YYYY/MM/DD/rollout-….jsonl`
///
/// Only files written in the last `maxQuiet` are looked at, and only their last lines, on this Mac;
/// nothing is kept or sent anywhere. The formats aren't documented, so anything not recognised counts as
/// "no open turn": a format change falls back to the CPU rule instead of keeping the Mac awake.
struct AgentSessions {
    var home = FileManager.default.homeDirectoryForCurrentUser

    /// A transcript not written for this long doesn't count, even if its turn looks open: a crashed
    /// session, a permission prompt nobody answered. A long busy tool is still covered by the CPU rule.
    static let maxQuiet: TimeInterval = 30 * 60
    /// How much of the end of a transcript is read. A last entry longer than this (a huge tool result)
    /// can't be judged, and the entries before it are used instead.
    static let tailBytes = 512 * 1024
    /// How many entries from the end are tried before giving up.
    static let maxEntries = 64

    /// The watched command names that have transcripts.
    static let agents: Set<String> = ["claude", "codex"]

    /// Which of `ids` (`claude`, `codex`) have a recently written transcript with a turn under way.
    func openTurns(for ids: Set<String>, now: Date = Date()) -> Set<String> {
        var open: Set<String> = []
        if ids.contains("claude"),
           recentTranscripts(in: claudeDirs(), now: now).contains(where: { Self.lastState(of: $0, Self.claudeTurnOpen) == true }) {
            open.insert("claude")
        }
        if ids.contains("codex"),
           recentTranscripts(in: codexDirs(now: now), now: now).contains(where: { Self.lastState(of: $0, Self.codexTurnOpen) == true }) {
            open.insert("codex")
        }
        return open
    }

    // MARK: - Finding transcripts

    private func claudeDirs() -> [URL] {
        let projects = home.appendingPathComponent(".claude/projects", isDirectory: true)
        let dirs = try? FileManager.default.contentsOfDirectory(at: projects, includingPropertiesForKeys: [.isDirectoryKey],
                                                                options: [.skipsHiddenFiles])
        return (dirs ?? []).filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
    }

    /// Today's and yesterday's folders, by both local and UTC date (a session that crossed midnight
    /// stays in the folder of the day it started).
    private func codexDirs(now: Date) -> [URL] {
        let sessions = home.appendingPathComponent(".codex/sessions", isDirectory: true)
        var paths: Set<String> = []
        for zone in [TimeZone.current, TimeZone(identifier: "UTC")!] {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = zone
            for day in [now, now.addingTimeInterval(-86_400)] {
                let c = cal.dateComponents([.year, .month, .day], from: day)
                guard let y = c.year, let m = c.month, let d = c.day else { continue }
                paths.insert(String(format: "%04d/%02d/%02d", y, m, d))
            }
        }
        return paths.sorted().map { sessions.appendingPathComponent($0, isDirectory: true) }
    }

    private func recentTranscripts(in dirs: [URL], now: Date) -> [URL] {
        let keys: [URLResourceKey] = [.contentModificationDateKey, .isRegularFileKey]
        return dirs.flatMap { dir -> [URL] in
            let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: keys,
                                                                     options: [.skipsHiddenFiles])
            return (files ?? []).filter { url in
                guard url.pathExtension == "jsonl",
                      let v = try? url.resourceValues(forKeys: Set(keys)),
                      v.isRegularFile == true, let modified = v.contentModificationDate
                else { return false }
                return now.timeIntervalSince(modified) <= Self.maxQuiet
            }
        }
    }

    // MARK: - Reading the last entry

    /// The verdict of the last entry `judge` has an opinion on, reading backwards from the end.
    static func lastState(of url: URL, _ judge: ([String: Any]) -> Bool?) -> Bool? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let size = try? handle.seekToEnd() else { return nil }
        let start = size > UInt64(tailBytes) ? size - UInt64(tailBytes) : 0
        guard (try? handle.seek(toOffset: start)) != nil, let data = try? handle.readToEnd() else { return nil }

        var lines = data.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: true)
        // Reading from the middle of the file: the first piece is the end of a longer entry.
        if start > 0, !lines.isEmpty { lines.removeFirst() }
        for line in lines.reversed().prefix(maxEntries) {
            // A half-written last line doesn't parse and is skipped.
            guard let entry = (try? JSONSerialization.jsonObject(with: Data(line))) as? [String: Any] else { continue }
            if let verdict = judge(entry) { return verdict }
        }
        return nil
    }

    /// One Claude Code transcript entry: `true` = the turn is open, `false` = it ended, `nil` = no opinion.
    static func claudeTurnOpen(_ e: [String: Any]) -> Bool? {
        guard let type = e["type"] as? String, type == "user" || type == "assistant",
              let message = e["message"] as? [String: Any],
              e["isMeta"] as? Bool != true
        else { return nil }
        let blocks: [[String: Any]]
        if let text = message["content"] as? String {
            blocks = [["type": "text", "text": text]]
        } else {
            blocks = message["content"] as? [[String: Any]] ?? []
        }
        let kinds = Set(blocks.compactMap { $0["type"] as? String })
        let text = blocks.compactMap { $0["text"] as? String }.joined()

        if type == "user" {
            if kinds.contains("tool_result") { return true }       // a tool returned: the model goes on
            if text.hasPrefix("[Request interrupted") { return false }
            // A built-in slash command (/model, /clear…) runs locally; its output ends it.
            if text.contains("<local-command-stdout>") || text.contains("<local-command-stderr>") { return false }
            return text.isEmpty ? nil : true                       // a prompt: the model is answering
        }
        if e["isApiErrorMessage"] as? Bool == true { return false }
        // Each block of a reply is its own entry, and each carries the reply's stop reason.
        switch message["stop_reason"] as? String {
        case "tool_use": return true                               // a tool runs next
        case "end_turn", "stop_sequence", "max_tokens", "refusal": return false
        default: break
        }
        if kinds.contains("tool_use") { return true }
        if kinds.contains("text") { return false }                 // the answer
        return kinds.isEmpty ? nil : true                          // only thinking so far: more to come
    }

    /// One Codex rollout entry: `true` = the turn is open, `false` = it ended, `nil` = no opinion.
    static func codexTurnOpen(_ e: [String: Any]) -> Bool? {
        guard let type = e["type"] as? String, let p = e["payload"] as? [String: Any],
              let kind = p["type"] as? String else { return nil }
        switch (type, kind) {
        case ("event_msg", "task_complete"), ("event_msg", "turn_complete"), ("event_msg", "turn_aborted"):
            return false
        case ("event_msg", "task_started"), ("event_msg", "turn_started"):
            return true
        case ("response_item", "message"):
            switch p["role"] as? String {
            case "assistant":
                return false
            case "user":
                // Context Codex adds at the start of a session isn't a prompt.
                let text = (p["content"] as? [[String: Any]] ?? []).compactMap { $0["text"] as? String }.joined()
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.isEmpty || trimmed.hasPrefix("<environment_context>") || trimmed.hasPrefix("<user_instructions>") {
                    return nil
                }
                return true
            default:
                return nil
            }
        case ("response_item", "reasoning"), ("response_item", "function_call"), ("response_item", "function_call_output"),
             ("response_item", "custom_tool_call"), ("response_item", "custom_tool_call_output"),
             ("response_item", "local_shell_call"), ("response_item", "web_search_call"):
            return true
        default:
            return nil
        }
    }
}
