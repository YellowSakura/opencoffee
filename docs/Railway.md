# Deploy on Railway

How to install OpenCoffee on [Railway](https://railway.com).  
Follow the steps in order.

The project has **a single service**, `opencoffee`, run as a **cron job**: Railway starts the container at the scheduled time, OpenCoffee sends the messages and the container exits.  
There is no always-on process, no port and no domain.

Invitation and reminder run in the **same service** because the reminder reads the pairs history written by the invitation, and on Railway a volume can be attached to a single service only.  
The entrypoint (`docker/entrypoint.sh`) picks the action based on the day of the week.

## Prerequisites

- A Railway account with the GitHub repository connected to Railway.
- The Slack app already configured, with its `xoxb-…` token and the channel ID: see [Step by step configuration](../README.md#step-by-step-configuration) in the README.
- The bot added to the channel, otherwise `conversations.members` returns `not_in_channel`.

## 1. Project

*New Project* → *Empty Project*.

Set the region in Settings → *Region & Replicas*.  
For a cron job the region matters little: pick the one where you want to keep the volume, since it can't be moved later.

## 2. Service

*+ Create* → **GitHub Repo** → the repository.  
Rename the service to `opencoffee`.

**Settings → Build:**

| Field | Value |
|---|---|
| Builder | **Dockerfile** |
| Root Directory | empty (the build context is the repo root) |
| Dockerfile Path | `Dockerfile` |
| Watch Paths | `Dockerfile`, `docker/**`, `opencoffee/**`, `pyproject.toml`, `uv.lock` |

Without Watch Paths every push, even a documentation-only one, triggers a new build.  
The build doesn't run OpenCoffee: messages are sent only at the cron time.

The Dockerfile must not contain the `VOLUME` instruction: Railway rejects it at build time.

## 3. Variables

```
OPENCOFFEE_SLACK_API_TOKEN=xoxb-XXXXXXXXXXXXX-XXXXXXXXXXXXX-XXXXXXXXXXXXXXXXXXXXXXXX
OPENCOFFEE_SLACK_CHANNEL_ID=CXXXXXXXXXX
OPENCOFFEE_TEST_MODE=True
```

These are the same variables as the local `.env` (see `.env.example`): on Railway you set them in the *Variables* tab.

The other variables are optional: if unset, the defaults below apply.

| Variable | Default | Notes |
|---|---|---|
| `OPENCOFFEE_LANGUAGE` | `en` | `en`, `it` |
| `OPENCOFFEE_TEST_MODE` | `False` | |
| `OPENCOFFEE_GENERATOR_ALGORITHM_TYPE` | `simple` | `simple`, `max-distance` |
| `OPENCOFFEE_LOG_LEVEL` | `20` | |
| `OPENCOFFEE_SLACK_IGNORE_USERS` | `[]` | e.g. `[U0000000001, U0000000002]` |
| `OPENCOFFEE_SLACK_BACKTRACK_DAYS` | `180` | |
| `OPENCOFFEE_SLACK_BACKTRACK_MAX_ATTEMPTS` | `3` | |
| `INVITATION_WEEKDAY` | `1` (Monday) | entrypoint only: invitation day, `1`–`7` |
| `REMINDER_WEEKDAY` | `4` (Thursday) | entrypoint only: reminder day, `1`–`7` |
| `ACTION` | empty | entrypoint only: forces `invitation` or `reminder`, ignoring day and hour |
| `RUN_HOUR` | `8` | entrypoint only: hour (in the `TZ` timezone) at which the cron run goes on, see section 5 |
| `TZ` | `Europe/Rome` | timezone of `RUN_HOUR`, of the weekdays and of the logs |
| `DATA_DIR` | `/data` | entrypoint only: history folder, must match the volume mount path |

- The entrypoint applies the defaults above and derives `OPENCOFFEE_HISTORY_PATH` and `OPENCOFFEE_LOG_PATH` from `DATA_DIR`: don't set them on Railway. **Don't** copy the local `.env`, which contains the token, into the image: it's already excluded by `.dockerignore`.
- Keep `OPENCOFFEE_TEST_MODE=True` until the check (section 6) has passed, then set it to `False`. In test mode the flow is the same, but no message is sent.
- History files in test mode end with `-TESTMODE.json`: a real reminder doesn't see them and vice versa.
- `max-distance` requires the `channels:read` scope in the Slack app.
- Logs go to stdout only (`OPENCOFFEE_LOG_TO_FILE=False`): you find them in the Railway deploy logs.

## 4. Volume

Settings → *Volumes*, mount path: `/data`.

Add it **after** the first deploy in the final region: a volume inherits the region of the active deployment, not the one from the settings.

**The volume is mandatory.** The invitation saves the pairs in `/data/history/`, and the reminder reads them back days later.  
Without a volume the filesystem is wiped at every run and the reminder always finds `No valid file history found!`.

## 5. Cron and restart

**Settings → Deploy:**

| Field | Value |
|---|---|
| Cron Schedule | `30 6,7 * * 1,4` |
| Restart Policy | **Never** |

The goal is Monday (invitation) and Thursday (reminder) at **8:30 Europe/Rome**.

- The Railway cron is **UTC** only and knows nothing about daylight saving time: 8:30 in Italy is 7:30 UTC in winter and 6:30 UTC in summer.  
  That's why the cron fires at **both** times, and the entrypoint lets through only the run that falls at 8 in the `TZ` timezone (`Europe/Rome`, set in the Dockerfile).  
  The other one prints `Not hour 8 in Europe/Rome (now HH:MM), skipping` and exits without doing anything.
- To change the time, change the cron (the two UTC hours) and `RUN_HOUR` together.
- The cron days must match `INVITATION_WEEKDAY` and `REMINDER_WEEKDAY`, which the entrypoint also evaluates in the `TZ` timezone.  
  If you change the days, change both. On the other days the entrypoint prints `Nothing scheduled for weekday N` and exits without doing anything.
- **Restart Policy set to Never.** If the invitation stops halfway, a restart generates new pairs and sends the messages again to people who already received them.
- If a run is still in progress at the next scheduled time, Railway skips the new one.

## 6. Check

With `OPENCOFFEE_TEST_MODE=True`, temporarily set `ACTION=invitation` and trigger a deploy (*Deployments* → *Deploy*).  
In the deploy logs:

```
INFO: OpenCoffee BEGIN: ['-a', 'invitation']
WARNING: Test mode: ON - NO MESSAGES WILL BE SENT
INFO: The users [...] have been excluded from this round!
INFO: Generated N pairs
INFO: OpenCoffee END: ['-a', 'invitation']
```

Then `ACTION=reminder` and another deploy:

```
INFO: Working on: 20261130-0830-.env-TESTMODE.json
INFO: Sent N reminders, X% of total
```

Finally **delete `ACTION`**, set `OPENCOFFEE_TEST_MODE=False` and let the cron do its job.

### Common errors

- `OPENCOFFEE_SLACK_API_TOKEN is required` or `OPENCOFFEE_SLACK_CHANNEL_ID is required`: the variable is missing.
- `invalid_auth`: wrong or revoked token. The token must be the bot one (`xoxb-`), not the user one (`xoxp-`).
- `not_in_channel` or `channel_not_found`: the bot isn't in the channel, or `OPENCOFFEE_SLACK_CHANNEL_ID` is the channel name instead of its ID (`C…`).
- `missing_scope`: a scope is missing in the Slack app, the error message says which one.
- `No valid file history found!` on the reminder: no invitation was run before with the same `OPENCOFFEE_TEST_MODE`, or the volume is missing or mounted on a path other than `DATA_DIR`.

## Sizing

| Service | vCPU | RAM |
|---|---|---|
| `opencoffee` | 0.5 | 0.5 GB |

The container runs for a few seconds twice a week: you pay only for that time.  
With `max-distance` on large channels it needs more CPU time, not more RAM.

## Serverless

Not needed: a cron job doesn't stay up between one run and the next.
