import XCTest
@testable import MacAwake

final class AgentSessionsTests: XCTestCase {
    private func json(_ s: String) -> [String: Any] {
        try! JSONSerialization.jsonObject(with: Data(s.utf8)) as! [String: Any]
    }

    // Shapes taken from a real Claude Code transcript (content shortened).
    let prompt = #"{"type":"user","message":{"role":"user","content":"fix the tests"}}"#
    let toolResult = #"{"type":"user","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"x","content":"ok"}]}}"#
    let toolUse = #"{"type":"assistant","message":{"role":"assistant","stop_reason":"tool_use","content":[{"type":"tool_use","id":"x","name":"Bash","input":{}}]}}"#
    let thinkingBeforeTool = #"{"type":"assistant","message":{"role":"assistant","stop_reason":"tool_use","content":[{"type":"thinking","thinking":"…"}]}}"#
    let answer = #"{"type":"assistant","message":{"role":"assistant","stop_reason":"end_turn","content":[{"type":"text","text":"Done."}]}}"#
    let thinkingBeforeAnswer = #"{"type":"assistant","message":{"role":"assistant","stop_reason":"end_turn","content":[{"type":"thinking","thinking":"…"}]}}"#
    let title = #"{"type":"ai-title","title":"Fix tests"}"#

    func testClaudeEntries() {
        let judge = AgentSessions.claudeTurnOpen
        XCTAssertEqual(judge(json(prompt)), true)
        XCTAssertEqual(judge(json(toolResult)), true)
        XCTAssertEqual(judge(json(toolUse)), true)
        XCTAssertEqual(judge(json(thinkingBeforeTool)), true)
        XCTAssertEqual(judge(json(answer)), false)
        XCTAssertEqual(judge(json(thinkingBeforeAnswer)), false)
        XCTAssertNil(judge(json(title)))
        XCTAssertNil(judge(json(#"{"type":"user","isMeta":true,"message":{"content":"caveat"}}"#)))
        XCTAssertNil(judge(json(#"{"type":"user","message":{"content":""}}"#)))
        XCTAssertNil(judge(json(#"{"type":"assistant"}"#)))
        XCTAssertEqual(judge(json(#"{"type":"user","message":{"content":[{"type":"text","text":"[Request interrupted by user]"}]}}"#)), false)
        XCTAssertEqual(judge(json(#"{"type":"user","message":{"content":"<local-command-stdout>Set model</local-command-stdout>"}}"#)), false)
        XCTAssertEqual(judge(json(#"{"type":"assistant","isApiErrorMessage":true,"message":{"content":[{"type":"text","text":"error"}]}}"#)), false)
        // Without a stop reason, the blocks decide.
        XCTAssertEqual(judge(json(#"{"type":"assistant","message":{"content":[{"type":"tool_use"}]}}"#)), true)
        XCTAssertEqual(judge(json(#"{"type":"assistant","message":{"content":[{"type":"text","text":"hi"}]}}"#)), false)
        XCTAssertEqual(judge(json(#"{"type":"assistant","message":{"content":[{"type":"thinking"}]}}"#)), true)
        XCTAssertNil(judge(json(#"{"type":"assistant","message":{"content":[]}}"#)))
    }

    func testCodexEntries() {
        let judge = AgentSessions.codexTurnOpen
        func item(_ payload: String) -> [String: Any] { json(#"{"type":"response_item","payload":"# + payload + "}") }
        func event(_ kind: String) -> [String: Any] { json(#"{"type":"event_msg","payload":{"type":""# + kind + #""}}"#) }
        XCTAssertEqual(judge(item(#"{"type":"message","role":"user","content":[{"type":"input_text","text":"fix it"}]}"#)), true)
        XCTAssertNil(judge(item(#"{"type":"message","role":"user","content":[{"type":"input_text","text":"<environment_context>…"}]}"#)))
        XCTAssertNil(judge(item(#"{"type":"message","role":"user","content":[{"type":"input_text","text":"<user_instructions>…"}]}"#)))
        XCTAssertNil(judge(item(#"{"type":"message","role":"user","content":[]}"#)))
        XCTAssertNil(judge(item(#"{"type":"message","role":"developer","content":[]}"#)))
        XCTAssertEqual(judge(item(#"{"type":"message","role":"assistant","content":[{"type":"output_text","text":"Done"}]}"#)), false)
        for kind in ["reasoning", "function_call", "function_call_output", "custom_tool_call", "custom_tool_call_output",
                     "local_shell_call", "web_search_call"] {
            XCTAssertEqual(judge(item(#"{"type":""# + kind + #""}"#)), true, kind)
        }
        XCTAssertNil(judge(item(#"{"type":"something_new"}"#)))
        XCTAssertEqual(judge(event("task_started")), true)
        XCTAssertEqual(judge(event("turn_started")), true)
        XCTAssertEqual(judge(event("task_complete")), false)
        XCTAssertEqual(judge(event("turn_complete")), false)
        XCTAssertEqual(judge(event("turn_aborted")), false)
        XCTAssertNil(judge(event("token_count")))
        XCTAssertNil(judge(json(#"{"type":"session_meta","payload":{"type":"x"}}"#)))
        XCTAssertNil(judge(json(#"{"type":"event_msg"}"#)))
    }

    // MARK: Files

    private func write(_ lines: [String], to url: URL, modified: Date = Date(), trailingNewline: Bool = true) {
        try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! (lines.joined(separator: "\n") + (trailingNewline ? "\n" : "")).write(to: url, atomically: true, encoding: .utf8)
        try! FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
    }

    func testLastStateReadsBackwards() {
        let dir = makeTempDir(self)
        let f = dir.appendingPathComponent("s.jsonl")
        write([prompt, toolUse, title], to: f)
        XCTAssertEqual(AgentSessions.lastState(of: f, AgentSessions.claudeTurnOpen), true)
        // A half-written last line is skipped.
        write([prompt, answer, #"{"type":"user","mess"#], to: f, trailingNewline: false)
        XCTAssertEqual(AgentSessions.lastState(of: f, AgentSessions.claudeTurnOpen), false)
        // Nothing recognised: no opinion.
        write([title, "not json"], to: f)
        XCTAssertNil(AgentSessions.lastState(of: f, AgentSessions.claudeTurnOpen))
        XCTAssertNil(AgentSessions.lastState(of: dir.appendingPathComponent("missing.jsonl"), AgentSessions.claudeTurnOpen))
    }

    func testLastStateOnlyReadsTheTail() {
        let f = makeTempDir(self).appendingPathComponent("s.jsonl")
        // An open prompt, then one entry too long to read, then an answer: the answer decides.
        let huge = #"{"type":"user","message":{"content":[{"type":"tool_result","content":""# +
            String(repeating: "x", count: AgentSessions.tailBytes) + #""}]}}"#
        write([prompt, huge, answer], to: f)
        XCTAssertEqual(AgentSessions.lastState(of: f, AgentSessions.claudeTurnOpen), false)
        // The huge entry last: it's cut, so it can't be judged, and nothing before it is in reach.
        write([answer, huge], to: f)
        XCTAssertNil(AgentSessions.lastState(of: f, AgentSessions.claudeTurnOpen))
    }

    func testOpenTurnsFindsRecentTranscripts() {
        let home = makeTempDir(self)
        let sessions = AgentSessions(home: home)
        let now = Date()
        XCTAssertEqual(sessions.openTurns(for: ["claude", "codex"], now: now), [])   // no folders at all

        let projects = home.appendingPathComponent(".claude/projects")
        write([prompt, answer], to: projects.appendingPathComponent("a/done.jsonl"))
        write([prompt], to: projects.appendingPathComponent("b/stale.jsonl"), modified: now.addingTimeInterval(-AgentSessions.maxQuiet - 60))
        write([prompt], to: projects.appendingPathComponent("b/notes.txt"))
        XCTAssertEqual(sessions.openTurns(for: ["claude"], now: now), [])

        write([answer, prompt], to: projects.appendingPathComponent("b/live.jsonl"))
        XCTAssertEqual(sessions.openTurns(for: ["claude", "codex"], now: now), ["claude"])
        XCTAssertEqual(sessions.openTurns(for: ["codex"], now: now), [])   // only what's asked for

        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy/MM/dd"
        let today = home.appendingPathComponent(".codex/sessions/" + f.string(from: now))
        let codexOpen = #"{"type":"response_item","payload":{"type":"function_call"}}"#
        let codexDone = #"{"type":"event_msg","payload":{"type":"task_complete"}}"#
        write([codexOpen, codexDone], to: today.appendingPathComponent("rollout-1.jsonl"))
        XCTAssertEqual(sessions.openTurns(for: ["codex"], now: now), [])
        write([codexDone, codexOpen], to: today.appendingPathComponent("rollout-2.jsonl"))
        XCTAssertEqual(sessions.openTurns(for: ["claude", "codex"], now: now), ["claude", "codex"])
    }
}
