# Structured interpretation

Structured interpretation is the first action when an engineer submits a prompt.

1. Before asking anything, find the files and code the request touches and work out what it means for them.
2. When more than one reading of the request is still reasonable and choosing wrong would change the result, ask: state your understanding, offer the readings as options, and let the engineer choose. Don't ask about what the code already answers.
3. Once the task is fully defined, offer a minimal-change option and a larger-refactoring option.
4. For each proposed scope, explain why and how it would be done.

Store all planning documents under `.planning/`. This directory must be Git-ignored. Keep planning documents there so they survive context flushes and session changes.
