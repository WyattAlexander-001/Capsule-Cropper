AGENTS.md — Capsule Cropper
1. Purpose
Capsule Cropper is a Godot desktop application for importing, cropping, previewing and exporting game storefront images. Keep the application maintainable, reliable, responsive and easy to distribute.

These instructions apply to the entire repository. Follow any more specific instructions in nested AGENTS.md files.
2. Mandatory approval workflow
- Read the relevant source, existing tests, documentation and Git status before proposing changes.
- Read-only investigation and running existing non-destructive tests are allowed without further approval.
- Before creating, editing, deleting or moving project files, request explicit user approval. This includes source code, scenes, tests, dependencies, build configuration and packaging.
- Present a proposal in chat containing:
  1. The problem and its root cause, or the evidence still needed.
  2. The files and behavior that would change.
  3. The current code (BEFORE) and proposed code or diff (AFTER).
  4. Why the change makes sense, including the design pattern or principle used, relevant trade-offs and expected impact.
  5. The unit and regression tests that will validate the change.
- Wait for approval before applying the proposal. Silence is not approval.
- Approval covers only the stated scope. Ask again before materially changing the approach or expanding the scope.
- Make changes incrementally in small, reviewable batches. Preserve unrelated changes and never revert user work.
- Do not commit, push, publish, install dependencies or perform destructive operations without explicit approval for that action.
3. Architecture and design
- Follow established design patterns where they solve a real problem. Do not introduce patterns merely to satisfy a checklist.
- Apply SOLID pragmatically: keep responsibilities focused, extend behavior without unnecessary modification, preserve substitutability, use narrow contracts and avoid hard dependencies between unrelated components.
- Prefer composition over inheritance. Use reusable Godot scenes and components, signals for appropriate event-driven communication, and Resources for shared data or configuration where useful.
- When inheritance is appropriate, explain why and consider an interface-like contract or composition alternative compatible with the project's GDScript or C# implementation.
- Separate UI and scene orchestration from cropping calculations, image processing, filesystem access and export logic where practical.
- Follow the existing project architecture, naming conventions, Godot version and directory structure. Do not impose a new architecture or test framework without approval.
- Keep functions focused, meaningful and testable. Favor readable, typed code where supported.
- Apply DRY, KISS and YAGNI without premature abstraction. Avoid hacks, duplicated business logic, unnecessary global state and speculative features.
4. Efficiency and reliability
- Fix root causes rather than masking symptoms. Investigate existing functionality before adding new code or dependencies.
- Prefer the simplest correct implementation with predictable resource usage.
- Avoid repeated image decoding, unnecessary texture copies, expensive per-frame work and unnecessary filesystem operations.
- Profile suspected bottlenecks before claiming performance improvements. Benchmark meaningful optimizations against a baseline.
- Validate inputs, crop bounds, dimensions, file paths and export results. Handle errors explicitly and preserve user data.
- Add useful, appropriately leveled diagnostic logging for important operations and failures. Use the existing logging conventions; avoid per-frame log spam, sensitive information and unnecessary output.
5. Mandatory testing
- Discover the repository's actual test framework and commands from its documentation, configuration and CI. Do not invent commands or assume a framework is installed.
- Before implementation, run the existing unit and regression suites to establish a baseline. Record failures separately from changes introduced by the task.
- Add or update focused unit tests for new or modified behavior. For a bug fix, reproduce the defect in a regression test and confirm it fails before the fix where feasible.
- After each incremental implementation, run the relevant unit tests. Before declaring the task complete, always run the full available unit and regression test suites, even if targeted tests pass.
- Test normal usage, boundary conditions, invalid inputs and failure paths. Relevant regressions include crop geometry and aspect ratio, image import, clipboard and drag-and-drop, previews, export naming and dimensions, and batch export.
- When touching Godot scenes, application startup or packaging, also perform relevant integration or smoke tests. Verify the exported Linux executable and installed Flatpak when applicable, including file access and image export.
- Never weaken, delete, skip or alter a test simply to make a failure disappear. Never claim a test passed unless it was executed successfully.
- If any required tests, runtime or dependencies are unavailable, report exactly what is blocked and why. Propose an approved way to establish or restore the test suite. Do not represent unverified work as complete or regression-free.
- Report test commands, pass/fail results, counts when available, and any pre-existing or new failures. Investigate new failures before handing off.
6. Final review and communication
After implementation, present the actual BEFORE and AFTER code or a readable diff in chat. Explain the reason for each meaningful change and whether the original proposal was followed.

Report:
- The files changed and behavior affected.
- The design decisions and their practical benefits.
- The tests executed, their commands and results.
- Any limitations, unresolved issues, risks or deviations from the approved approach.
- Suggested next steps, without implementing them until approved.
For large changes, show all meaningful modified sections grouped by file and summarize mechanical changes separately. Keep the full diff available for review. Do not hide changes behind a vague summary.
7. References
- AGENTS.md format: https://agents.md/
- Godot scene organization: https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html
- Godot project organization: https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html
