# Required tech stack

These choices are mandatory for new production code in this workspace. Do not introduce a different language, platform framework, IDE workflow, or dependency manager for a matching target without the engineer's decision.

- Language: Swift 6.4.0
- Platforms and frameworks:
  - iOS, iPadOS, and macOS UI: the UI framework most of the project's existing views use. For a new project, ask the engineer which UI framework to use before writing UI code.
  - Games: SpriteKit
  - Backend: Vapor
- IDE: Xcode
- Dependency manager: SPM // swift-tools-version: 6.4

Every client-facing app developed in this workspace must support iOS, iPadOS, and macOS. These are required platform destinations, not optional future platforms; iOS and iPadOS may share an Xcode target when both are explicitly supported. An existing project that does not support all three is a conflict and must follow the decision process below before affected implementation continues.

## Conflicts with an existing project

Before implementation, compare the target project and its build configuration with this stack. If the project's established conventions conflict with a listed choice, stop and ask the engineer to choose one of these paths:

1. Follow the existing project's stack, platform scope, and conventions for the requested work as an explicit exception.
2. Initiate a rewrite or expansion to bring the project into alignment with this stack and the required client platforms before continuing the request.

Do not silently choose, mix stacks, or begin affected implementation before the engineer decides. Apply the decision to the agreed scope; record it in project-specific guidance if it is intended to persist.
