# Security Policy

## Privacy First

NotchSprout is designed to run **locally** on macOS:

- No telemetry, analytics SDKs, or cloud accounts.
- No API keys, tokens, or secrets stored in the repository.
- No Google Sheets or external database synchronization.
- Browser focus checks use macOS Automation (`osascript`) with an explicit browser allowlist and escaped URLs.

## Supported Versions

Only the latest commit on `main` is actively maintained.

## Reporting a Vulnerability

Please **do not** open a public issue for security vulnerabilities.
Instead, use GitHub's **Private Vulnerability Reporting** feature on the repository's **Security** tab (`Security → Advisories → Report a vulnerability`).

Include steps to reproduce, affected file paths, and impact. Reports will be reviewed as promptly as possible.
