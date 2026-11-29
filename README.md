# Aura: Daily Space

Aura: Daily Space is a personal life management app for iOS. The App Store product name is `Aura: Daily Space`; the on-device display name is `Aura`. The first workflow is Today: see what is due, capture a new item inline, and mark items complete. The repository is preconfigured for OpenSpec, Ralph, and OpenCode development workflows. The internal target, scheme, and repository name remain `Aura`; the bundle ID remains `com.samson.aura`.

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

## Xcode Cloud and TestFlight

Xcode Cloud workflows are configured in Xcode or App Store Connect, not in this repository. The repository provides the shared `Aura` scheme, bundle ID `com.samson.aura`, and `ci_scripts` hooks. `ci_post_clone.sh` is a no-op.

### Recommended workflows

| Workflow | Trigger | Actions | Distribution |
|---|---|---|---|
| `Aura CI` | Branch changes and pull requests to `main` | Build, Test | None |
| `Aura TestFlight` | Manual start and a weekly schedule on `main` | Test, Archive | TestFlight Internal Testing |

Configure `Aura TestFlight` as follows:

1. In Xcode, open Report Navigator > Cloud > Get Started, select product `Aura Daily Space`, and connect `samsonsunny/aura`.
2. Confirm the app record is named `Aura: Daily Space`, the on-device display name is `Aura`, and the bundle ID is `com.samson.aura`, then set the development team in the app target signing settings.
3. In App Store Connect, create an internal TestFlight tester group.
4. Set the workflow environment to a current release Xcode version. Use Clean only if you later add external TestFlight distribution.
5. Add a Test action for scheme `Aura` with `AuraTests` required to pass.
6. Add an Archive action for scheme `Aura` on iOS with Deployment Preparation set to `TestFlight (Internal Testing Only)`.
7. Add a TestFlight Internal Testing post-action using the `Archive - iOS` artifact and the internal tester group. Leave automatic tester notification off until the build is reviewed.
8. Start the workflow manually, confirm the build appears in App Store Connect > TestFlight, and install it on a tester device.

For external testing later, change Deployment Preparation to `TestFlight and App Store`, enable Clean, select an external tester group, and complete beta app review.

Do not name the TestFlight workflow `CI`: `ci_scripts/ci_post_xcodebuild.sh` matches that name and submits successful scheduled archives to App Store review.

### App Store submission hook

The separate scheduled `CI` workflow still supports App Store submission. Add these secret environment variables to that workflow only:

- `ASC_KEY_ID`
- `ASC_ISSUER_ID`
- `ASC_API_KEY_BASE64` (single-line base64 of the `.p8` key)

The key needs App Manager access. Never commit it or `.env` to this repository; rotate it if exposed.

`MARKETING_VERSION` uses `YY.M.DD`. Bump it before a release or TestFlight build. Any SwiftData schema change requires a higher `CURRENT_PROJECT_VERSION`.

## Configuration to Finalize

- Confirm the App Store product name `Aura: Daily Space`, on-device display name `Aura`, and bundle ID `com.samson.aura` in the app target, App Store Connect app record, and release scripts.
- Set your Apple development team for distribution signing.
- Create the internal TestFlight tester group and select it in the `Aura TestFlight` post-action.
- Replace the placeholder `AppIcon.png` with the final app icon.
- Add CloudKit sync in a later change if cross-device data is needed.
