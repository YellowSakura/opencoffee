#!/bin/sh
# Applies the container defaults to the OPENCOFFEE_* variables and runs the
# action scheduled for today, in the $TZ timezone (default Europe/Rome).
set -eu

: "${OPENCOFFEE_SLACK_API_TOKEN:?OPENCOFFEE_SLACK_API_TOKEN is required}"
: "${OPENCOFFEE_SLACK_CHANNEL_ID:?OPENCOFFEE_SLACK_CHANNEL_ID is required}"

DATA_DIR="${DATA_DIR:-/data}"
mkdir -p "$DATA_DIR/history"

export OPENCOFFEE_TEST_MODE="${OPENCOFFEE_TEST_MODE:-False}"
export OPENCOFFEE_HISTORY_PATH="${DATA_DIR}/history/"
export OPENCOFFEE_LOG_TO_FILE=False
export OPENCOFFEE_LOG_PATH="${DATA_DIR}/"
export OPENCOFFEE_LOG_LEVEL="${OPENCOFFEE_LOG_LEVEL:-20}"
export OPENCOFFEE_SLACK_IGNORE_USERS="${OPENCOFFEE_SLACK_IGNORE_USERS:-[]}"
export OPENCOFFEE_SLACK_BACKTRACK_DAYS="${OPENCOFFEE_SLACK_BACKTRACK_DAYS:-180}"
export OPENCOFFEE_SLACK_BACKTRACK_MAX_ATTEMPTS="${OPENCOFFEE_SLACK_BACKTRACK_MAX_ATTEMPTS:-3}"

# ACTION forces an action; otherwise it is chosen from the weekday (1 = Monday).
#
# The Railway cron is UTC only, so it fires at both UTC hours matching
# RUN_HOUR in winter and summer time: only the run at RUN_HOUR in $TZ goes on.
ACTION="${ACTION:-}"
if [ -z "$ACTION" ]; then
    if [ "$(date +%-H)" -ne "${RUN_HOUR:-8}" ]; then
        echo "Not hour ${RUN_HOUR:-8} in ${TZ:-UTC} (now $(date +%H:%M)), skipping"
        exit 0
    fi

    TODAY=$(date +%u)
    if [ "$TODAY" = "${INVITATION_WEEKDAY:-1}" ]; then
        ACTION=invitation
    elif [ "$TODAY" = "${REMINDER_WEEKDAY:-4}" ]; then
        ACTION=reminder
    else
        echo "Nothing scheduled for weekday $TODAY (invitation=${INVITATION_WEEKDAY:-1}, reminder=${REMINDER_WEEKDAY:-4})"
        exit 0
    fi
fi

# Run OpenCoffee as the unprivileged user: the volume is mounted as root,
# so its ownership is fixed first.
if [ "$(id -u)" = "0" ]; then
    chown -R opencoffee:opencoffee "$DATA_DIR"
    exec setpriv --reuid=opencoffee --regid=opencoffee --init-groups main -a "$ACTION"
fi

exec main -a "$ACTION"
