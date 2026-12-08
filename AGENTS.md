# Agent instructions

This file is the entry point for AI coding agents working in this workspace.

## Before you work

- Read [the AI guidelines index](docs/ai-guidelines/README.md).
- Read [workspace memory](MEMORY.md), including the engineer-approved delivery lessons, at the start of each session.
- Read the topic-specific guidance that applies to the task.
- Check the repository's existing conventions and instructions before proposing changes.
- Treat applicable AI guidelines as binding requirements. Apply every decision they make; do not silently skip, weaken, or replace one based on task size or prompt wording.
- If instructions conflict, stop work that depends on the conflict and ask the engineer how to proceed. For a conflict with the required tech stack or architecture, ask whether to follow the existing project's conventions for the request or initiate a rewrite to align the project with these guidelines. Do not proceed with the affected implementation until the engineer chooses.
- Follow the [code review procedure](docs/ai-guidelines/code-review.md) as the final step of every task.

## Applying the guidelines

- Before changing code, identify and apply every relevant requirement in the tech stack, architecture, testing, and other applicable guidance.
- For every code change, add or update tests in the same task and run the required tests after the final code and test edits. If execution is blocked or tests fail, resolve the problem or ask the engineer for a decision; do not mark the task complete.
- Verify guideline compliance during the final review. A task is complete only after all applicable requirements are satisfied and required tests pass.

## Working in this workspace

- Follow the [agent workflow](docs/ai-guidelines/agent-workflow.md) for implementation tasks, including the root, coder, and reporter roles.
- Apply its [delivery lessons](docs/ai-guidelines/agent-workflow.md#delivery-lessons): test owned boundaries, classify failures, bound investigations, use focused diagnosis, keep coordination proportional, isolate independent work, and deliver meaningful behavior. These lessons preserve required testing and review gates.
- Coordinate shared build directories, serialize commands that share them, and do not let tests race with edits. The root agent performs the final review and confirms all applicable gates; passing package tests alone does not complete a task.
- Documentation-only changes do not require Swift package or client platform builds; code changes follow the linked testing and review guidance.
- Deliver implementation work in small, reviewable increments. After each increment's required checks pass and its final code review findings are resolved, follow the [agent workflow](docs/ai-guidelines/agent-workflow.md) to commit and push that increment before starting the next. Do not batch validated increments into a larger commit.

## Project-specific instructions

- For the comprehensive Figma UX plan and durable implementation handoff, read the entire Git-ignored [Figma UX parity plan](.planning/figma-ux-parity-plan.md), including its decisions and evidence limits, D01–D40 discrepancy register, G1–G7 decisions, P1–P6 Powder gates, S0–S12 dependencies and acceptance, verification requirements, completion ledger, and handoff template. Treat it as the working reference across sessions and reread relevant portions before each implementation session; recheck current source before implementing a discrepancy.
- If this plan is missing, stop parity work that depends on it and ask root/the engineer to restore it. Do not reconstruct or invent its approved decisions.
- The approved target is full Figma Design and Prototype capability parity, phased with explicit Powder gates and minimal-to-nil Powder changes. Do not reduce the target to matching current controls or claim parity while required capabilities remain gated. Keep authoring UX, Muffin preview, and Powder export/runtime acceptance distinct. The plan is Git-ignored local handoff; approved behavior belongs in tracked `docs/apps/Muffin/ui-spec.md`. Do not invent decisions absent from the plan; honor its unresolved decisions and ask the engineer before work that depends on them.
- Powder owns `route` and `onDisplay` internally. They may be omitted from Muffin authoring, are not UX discrepancies, and must not become dedicated repair tasks. Figma prototype navigation remains a separate authoring concern.
- Powder changes require the evidence and narrow-scope case specified by the plan's gates. Preserve existing compatibility and verification requirements, including G6's unresolved scope: use Xcode MCP for the required iPhone/iPad/Mac app matrix where applicable; never replace it with direct `xcodebuild` or UI tests. Do not infer a blanket package-only exception.
