# Mrox

Mrox is a Slack bot that watches [Prox2 / Owl] confession activity and DMs the
submitter when their confession's status changes (approved, approved for meta,
denied, or unapproved). It is the Rust bot in `rust/`.

## What it does

- **`/mrox {id}`**: start tracking a confession by its numeric ID (or
  `/mrox untrack {id}`). Only `ALLOWED_USER_ID` can call it while
  `RESTRICT_TO_USER` is on.
- **App Home box**: paste or type a confession ID and press Enter. Tracked
  confessions are listed with Untrack buttons.
- Watches the confession **logs** channel for status updates like
  `Confession #40289 was approved`.
- **DMs the submitter** with the result:
  - Approved: link to the post in `#confessions`
  - Approved for meta: link in `#meta`
  - Denied: includes the reason pulled from the log thread
  - Unapproved: thread-nuked notice
- Marks confessions resolved and purges them 2 days later.

## Setup

1. Create the Slack app from `app_manifest.yaml` (api.slack.com → Create New App
   → From manifest).
2. Add tokens to `.env` (see `.env.example`):
   - `SLACK_BOT_TOKEN` (`xoxb-*`): Bot User OAuth Token
   - `SLACK_APP_TOKEN` (`xapp-*`): App-Level Token with `connections:write`
   - `ALLOWED_USER_ID`: the only user who may use `/mrox`. Unset means nobody can.
3. Invite the bot to `#confessions`, `#meta`, and the confession logs channel.

## Configuration

Defaults are in `rust/src/config.rs`. Override them with env vars (see `.env.example`):

| Variable | Default | Purpose |
| --- | --- | --- |
| `CHANNEL_CONFESSIONS` | `CNMU9L92Q` | `#confessions` |
| `CHANNEL_CONFESSION_LOGS` | `C08R8LE6DDG` | logs / status channel |
| `CHANNEL_META` | `C0188CY57PZ` | `#meta` |
| `OWL_BOT_ID` | `B0C6JPG4W0G` | Prox2/Owl bot id |
| `WORKSPACE_DOMAIN` | `hackclub.enterprise.slack.com` | permalink building |
| `RESTRICT_TO_USER` | `true` | only `ALLOWED_USER_ID` may use `/mrox` (`false` opens it to everyone) |
| `ALLOWED_USER_ID` | none | the allowed user |
| `VERIFY_ID_IN_STATUS` | `false` | require status to reference the id |
| `DEBUG` | `false` | verbose logging |

To test without touching the real flow, override the `CHANNEL_*` variables to
point at throwaway channels.

## Data

- `confessions.json`: tracked confessions (`id`, `userId`, `resolved`, `date`,
  `postTs`, `status`). Writes are atomic. Pending rejections are stored here too.

## Build and deploy

- The release binary is built by `.github/workflows/build-mrox-rust.yml` on every
  push that touches `rust/`, and published to the `rust-latest` GitHub release
  with a sha256 file.
- `deploy/fetch-binary.sh` downloads that release and verifies it. The unit runs it
  before each start, and `deploy/update.sh` runs it on the daily timer.
- Nothing is compiled on the server.
- One-time install on the server, as root: `deploy/install.sh`.

## Notes

- Mrox cannot read other users' DMs with Prox2; Slack does not allow bots to
  read DMs they aren't part of. Track via `/mrox {id}` or the App Home box.
- The bot only acts on status messages from the Owl bot (`OWL_BOT_ID`) in the
  logs channel.
- The bot needs `channels:history` and to be a member of the channels it scans.
