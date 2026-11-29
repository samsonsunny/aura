# Aura

Aura is a personal life management app for iOS. The first workflow is Today: see what is due, capture a new item inline, and mark items complete. The repository is preconfigured for OpenSpec, Ralph, and OpenCode development workflows.

## Product

- Today view lists active items due today in creation order, with completed items in a separate section.
- Quick capture saves a trimmed, non-empty title due today when the user presses Return.
- Items persist locally with SwiftData using `AuraSchemaV1`; CloudKit is not enabled yet.

## Stack

- SwiftUI, SwiftData, iOS 17+
- Xcode project: `Aura.xcodeproj` with a shared `Aura` scheme
- No third-party dependencies

## Repository Layout

- `Aura/App` — app entry point and root view
- `Aura/Features/Today` — Today view and ViewModel
- `Aura/Models` — SwiftData models and versioned schemas
- `Aura/DesignSystem` — shared styling
- `Aura/Views/Components` — reusable views
- `AuraTests` — unit tests
- `ai/manifest.json` — machine-readable index of live paths and commands
- `openspec` — spec-driven change proposals and specs
- `.agents/ralph` — autonomous build loop templates
- `.agents/tasks` — PRD JSON files for Ralph
- `.opencode/agents/aura-dev.md` — primary OpenCode development agent
- `ci_scripts` — Xcode Cloud release hooks

## Getting Started

1. Open `Aura.xcodeproj` in Xcode.
2. Select the `Aura` scheme and an iOS simulator.
3. Build and run, or use the commands below.

```bash
xcodebuild -project Aura.xcodeproj -scheme Aura -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild test -project Aura.xcodeproj -scheme Aura -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' CODE_SIGNING_ALLOWED=NO
```

## Agent Workflow

`AGENTS.md` is the only agent guidance doc. `ai/manifest.json` is the source of truth for live paths and verification commands.

- **OpenSpec:** use `/opsx:propose "idea"`, then `/opsx:apply <change-name>`, then `/opsx:archive <change-name>`.
- **Ralph:** generate a PRD with `ralph prd "feature idea"` and run one story with `ralph build 1`. Use `--no-commit` for a dry run.
- **OpenCode:** use the `aura-dev` agent for focused implementation requests; it cannot commit, push, or edit agent configuration. Ralph runs through the `aura-build` agent, which may commit locally but never pushes.

Generated PRD JSON in `.agents/tasks/prd-*.json` is ignored by git because Ralph writes live status into it.

## Email Agent

`scripts/email_agent.py` polls a mailbox, sends prefixed requests to the `email-dev` agent, verifies the Xcode build, commits, and pushes to `origin/main`. State, tokens, logs, and the virtualenv live in the gitignored `.email-agent/` directory.

Required `.env` values:

- `EMAIL_AGENT_IMAP_HOST`
- `EMAIL_AGENT_SMTP_HOST`
- `EMAIL_AGENT_USERNAME`
- `EMAIL_AGENT_ALLOWED_FROM` (comma-separated addresses)

OAuth2 is the default. Override `EMAIL_AGENT_OAUTH_CLIENT_ID` and `EMAIL_AGENT_OAUTH_AUTHORITY` only if needed, or use `EMAIL_AGENT_AUTH_MODE=basic` with `EMAIL_AGENT_PASSWORD`. Other optional settings include `EMAIL_AGENT_IMAP_PORT`, `EMAIL_AGENT_SMTP_PORT`, `EMAIL_AGENT_MAILBOX`, `EMAIL_AGENT_SUBJECT_PREFIX`, `EMAIL_AGENT_BASE_BRANCH`, `EMAIL_AGENT_REMOTE`, and `EMAIL_AGENT_MODEL`.

```bash
./scripts/email-agent --auth
./scripts/email-agent --check
./scripts/email-agent --once
./scripts/email-agent
```

For launchd, load `scripts/com.aura.email-agent.plist` after editing its absolute paths if the repo moves. Configure an `origin` remote before enabling it; the wrapper pushes verified commits itself.

## CI

`.github/workflows/ios.yml` builds and tests on pushes and pull requests to `main`. It does not mutate versioning or push changes.

## Release

Release uses Xcode Cloud scripts in `ci_scripts`:

1. Create an Xcode Cloud workflow named `CI` with an archive action and a schedule.
2. Set the product bundle identifier to your App Store Connect bundle ID (default: `com.samson.aura`).
3. Set the development team in the Xcode project target signing settings.
4. Add secret environment variables to the workflow: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_API_KEY_BASE64` (single-line base64 of the `.p8` key).
5. `ci_post_clone.sh` is a no-op. `ci_post_xcodebuild.sh` submits the archived build after a successful scheduled archive.

`MARKETING_VERSION` uses `YY.M.DD`. Any SwiftData schema change requires a higher `CURRENT_PROJECT_VERSION`.

## Configuration to Finalize

- Confirm or replace `com.samson.aura` in the app target and release scripts.
- Set your Apple development team for distribution signing.
- Replace the placeholder `AppIcon.png` with the final app icon.
- Add CloudKit sync in a later change if cross-device data is needed.
