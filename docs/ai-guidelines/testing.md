# Testing

## Technology and execution

- Technology: Swift Testing.
- Location: every test, E2E tests included, lives in the test target of the Swift package that owns the code.
- Execution: build and test each isolated Swift package with `swift build` followed by `swift test`, run from that package's directory. Independent package command sequences may run concurrently; keep commands for one package sequential because they share its `.build` directory. Build the main app only through Xcode MCP, and serialize those Xcode MCP actions. Do not use `xcodebuild` directly. If Xcode MCP operations fail, record the failure and ask the engineer before changing methods.

## Mandatory test cycle for every code change

- Every code change must include added or updated automated tests in the same task, even when the prompt does not mention tests. This applies to small fixes, refactors, and changes that preserve existing behavior.
- After the final production-code and test edits, run all required tests for the affected feature, including its E2E tests. If any code or test changes are made after a run, run all required tests again.
- Required tests must pass before the task can be reported complete. If execution is blocked or tests fail, resolve the issue or ask the engineer how to proceed. Never silently skip test creation, test updates, or execution.
- Delegate reading long build and test logs to a subagent on the smallest model — Claude Haiku 4.5 (`haiku`) in Claude Code, GPT-6 Luna in Codex — and have it return only the errors, warnings, and failing tests.
- Apply this cycle together with all requirements below; these are requirements, not targets.

## Client platform test matrix

- Every code change to a client-facing app or a feature it uses must build the app for the required iPhone, iPad, and Mac destinations through Xcode MCP and run the affected package test suites, E2E tests included, with `swift test`. Serialize all Xcode MCP actions; independent package builds/tests may run at the same time.
- If any required platform target or test environment is unavailable, stop and ask the engineer how to proceed. Do not report the change complete based only on another platform's results.

## Test requirements

- Use the real production implementation for dependency injection. For a dependency from another module, use a test double.
- Every added or modified production type must have behavior tests for its changed success and failure paths. Record line coverage when available, but no percentage threshold gates review or completion.
- Every sad path must be logged by `ObservabilityService`.
- Every method added must have full happy- and sad-path coverage.
- Every method updated must have its happy- and sad-path coverage updated.
- Write tests for the feature or modification, not to satisfy an implementation.
- Do not write initializer tests.
- Cover every code addition or modification with E2E tests, written with Swift Testing in the owning package's test target — not as UI tests.
- An E2E test covers the full cycle of simulated user behavior in one large test for the package: it builds the feature through its Composition root, sends `UserAction`s, triggers everything, and asserts validations on every turn.
- Every Swift Testing suite that hosts an AppKit window or NSHostingView in a window uses the `.serialized` and `.hostedWindow` traits so hosted suites never run concurrently.
