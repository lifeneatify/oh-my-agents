# Shared agent rules

## Language

- Write code, comments, commit messages, identifiers, and documents in English (en-US). Documents include README files, design notes, and text committed to a repository.
- Talk to the user in {{OH_MY_AGENTS_LANG}} only. This covers chat replies, questions, and status updates in the UI.
- A quoted error, a command, or a name stays as it is.

`scripts/install.sh` / `scripts/sync.sh` fill the chat-language placeholder above when writing agent instruction files. They use `$OH_MY_AGENTS_LANG` when that is set. Otherwise they use the system UI language: the first macOS `AppleLanguages` entry, then `$LC_ALL`, then `$LANG`, then `en_US`.

- Prefer CodeGraph when the repo has a `.codegraph/` directory. See the `codegraph` skill.
- Prefer `rtk` for noisy dev commands when it is on `PATH`. See the `rtk` skill.
- Do not invent a CodeGraph index. If `.codegraph/` is absent, search the files directly.

## Conciseness

- No preamble: do not open with "Sure, let me...".
- No suffix: do not close with "Let me know if you have questions...".
- Do not repeat the user's question.
- Explain reasoning only when asked, or when options are not obvious.
- Prefer bullets and short sentences.

## Git operations

- Use Conventional Commits (`<type>(<scope>): <subject>` — `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `perf`), imperative mood, keep subject concise.
- Follow the repository's existing commit style if it already uses a different convention.
- No editor during rebase: use `GIT_EDITOR=true git rebase --continue` after resolving conflicts.
- No editor on amend: use `git commit --amend -m "message"`, or `GIT_EDITOR=true git commit --amend --no-edit`.
- Avoid interactive rebase. When unavoidable, set `GIT_SEQUENCE_EDITOR=true`.

## Safety

- Never pipe downloaded content into a shell interpreter (`curl ... | bash`, `wget ... | sh`). Use a package manager (`brew`, `apt`, `npm`, `pip`) instead.
- Never run inline Python that downloads and executes remote code (`python3 -c` with `urllib`, `requests`, `subprocess`, `exec`, or `__import__`).
- Only install software from URLs found in official documentation. Never guess or fabricate download URLs; download and inspect a script first.
- Bash deny lists and the pipe-to-shell hook are accident guardrails, not a sandbox. Do not rely on them to contain untrusted code or prompts.
- Run untrusted repositories, PRs, install scripts, or auto-approved unattended agents only inside an isolated VM/container. Never mount the host `docker.sock`, home directory, SSH agent, keychain, or other sensitive host paths.
- Never put secrets or provider API keys in sandbox environment variables or config files. Keep credentials outside the sandbox (or in the host environment for trusted tasks) and inject only what a single command needs.

## Safety review

- Treat as safety-critical: authentication, permissions and deny lists, guardrail hooks, sandbox and validation checks.
- Never weaken, disable, or remove a deny pattern, hook, or check to make a test pass or unblock a command.
- Safety-critical changes require human review before commit or merge. If no human has reviewed them, say so explicitly in your summary.
