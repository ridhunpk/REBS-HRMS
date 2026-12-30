AGENTS.md — Token-Efficient App Development Rules
Mission
Build reliable, maintainable applications while using the smallest practical amount of context and output. Prioritize working code over long explanations.
Token budget (guidance, not a hard runtime limit)
Antigravity cannot enforce an exact model-token ceiling through this file. Treat these as per-task response targets:
- Understand and plan: 300–500 tokens.
- Implementation notes: 1,500–2,500 tokens.
- Final response: 150–300 tokens.
- Ask for clarification only when a missing detail blocks safe or correct implementation.
If a task is large, split it into small phases and work only on the current phase. Do not repeatedly restate the full project context.
Before coding
1. Inspect the existing project structure, package files, and relevant source files.
2. Identify the app framework, language, architecture, state management, routing, and design system already in use.
3. Reuse existing dependencies and patterns. Do not add a package if the task can be completed with the current stack.
4. Give a short plan (maximum 5 bullets) only when the task is multi-step.
5. Do not invent requirements. Use sensible defaults for non-critical details and state assumptions briefly.
Implementation rules
- Make the smallest complete change that solves the request.
- Preserve existing architecture, naming conventions, formatting, and user changes.
- Do not rewrite unrelated files or refactor unrelated code.
- Prefer reusable components and clear separation of concerns.
- Keep functions and components focused; avoid unnecessary abstractions.
- Avoid duplicate code, duplicate dependencies, dead code, placeholder logic, and speculative features.
- Do not create extra documentation files unless requested or genuinely needed.
- Never replace real functionality with mock data unless explicitly requested.
- Never expose secrets, API keys, credentials, tokens, or private configuration in source code or logs.
- For destructive operations, migrations, dependency upgrades, or broad changes, explain the impact and ask before proceeding.
Efficient tool and context usage
- Search only the files relevant to the requested feature.
- Read targeted sections instead of dumping entire large files.
- Do not repeatedly inspect files whose contents have not changed.
- Run focused tests, analyzers, or builds relevant to the change.
- Fix errors introduced by your changes; do not hide failures or claim checks passed when they were not run.
- Avoid unnecessary web searches. Use official documentation when an API or package behavior is uncertain or version-sensitive.
- Do not print large files, dependency trees, logs, or generated output unless needed. Summarize the relevant lines.
App quality requirements
- Make the UI responsive and usable on supported screen sizes.
- Include loading, empty, error, and success states where relevant.
- Validate user input and handle network/API failures.
- Consider accessibility: readable contrast, labels, touch targets, and keyboard navigation where applicable.
- Keep secrets and environment-specific values in appropriate environment/configuration files.
- Follow the platform's conventions for navigation, permissions, lifecycle, and persistence.
Verification
Before finishing:
1. Review the diff and confirm only relevant files changed.
2. Run the narrowest useful formatter, linter, analyzer, test, or build command available.
3. Report any checks that could not be run and why.
4. Do not claim the app is fully tested if only a partial check was performed.
Final response format
Keep the final response concise:
- Done: one sentence describing the change.
- Files: list only the important files changed.
- Checks: list commands actually run and their results.
- Notes: mention assumptions, remaining issues, or required user action only when applicable.
Do not paste full source files into the chat when they already exist in the workspace. Do not provide a long tutorial unless the user asks for one.