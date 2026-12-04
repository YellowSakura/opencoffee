# AGENTS.md

- Manage dependencies only with `uv` (`uv sync --extra dev`); before closing a task run `uv run poe quality` (mypy + pylint + pytest).
- Always run commands and tests from the repo root: `localedir='opencoffee/locales'` and `history_path` are relative paths.
- After editing a `messages.po`, regenerate the `.mo` with `msgfmt messages.po -o messages.mo` and commit it: the code only reads the `.mo`.
- The date suffix of the files in `history_path` (`%Y%m%d-%H%M`) must stay lexicographically sortable: `get_most_recent_file_history` picks the latest file that way. The reminder relies on this file.
- To test against the real Slack use `OPENCOFFEE_TEST_MODE=True` in `.env`, otherwise messages are actually sent. Tests don't touch Slack: they use `tests/helper_messaging_api_wrapper.py`.
- Configuration comes only from `OPENCOFFEE_*` variables (mapped in `ENV_TO_CONFIG`, `opencoffee/utils.py`); `load_dotenv` does not override variables already set in the environment. `.env` contains the Slack token and is in `.gitignore`: don't commit it. The template is `.env.example`.
- A new pairing algorithm must be registered by hand in `manage_invitation_action` (`opencoffee/__init__.py`), besides extending `GenericPairGeneratorAlgorithm`.
- `--env` must be a file name without `/`: it ends up in the history file name, and with a path `open()` fails. Changing it also changes the history file names, so the reminder no longer finds the old ones.
- Deploy on Railway as a single cron job (invitation + reminder in the same service, to share the history volume): see `docs/Railway.md`.
- The Railway cron is UTC only, with no daylight saving time: for 8:30 Europe/Rome it runs at `30 6,7 * * 1,4` and `docker/entrypoint.sh` lets through only the run at `RUN_HOUR` (8) in the `TZ` timezone. Changing the time means changing both the cron and `RUN_HOUR`.
- Don't put `USER` in the `Dockerfile`: Railway mounts the volume as root and an unprivileged user can't write the history there. The container starts as root, `docker/entrypoint.sh` runs `chown` on `DATA_DIR` and launches `main` as `opencoffee` via `setpriv`.
