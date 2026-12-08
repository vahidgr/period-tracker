# Code review

Perform this review as the final step of every task.

1. Assess every change in the working tree — staged, unstaged, and untracked files — against every applicable guideline, including the required tech stack, iOS/iPadOS/macOS support, the app UI specification, architecture and file layout, concurrency, and testing requirements. Make sure no empty files and directories are present in the project.
2. Record every violation in gitignored directory `.code-review/` and assign each finding a priority: High, Medium, or Low.
3. Resolve all review findings.
4. Confirm that every code change has added or updated tests, and run all required tests after all review fixes, including each required client platform target. If a review fix changes code or tests, rerun all required tests.
5. Mark the task complete only after all findings are resolved and required tests pass. If tests cannot run or do not pass, ask the engineer how to proceed and leave the task incomplete.

If no Git repository is available, ask the engineer for the repository before reviewing.
