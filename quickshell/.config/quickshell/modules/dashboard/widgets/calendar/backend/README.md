# Google Calendar backend

`google_calendar.py` is a command-line backend used by the QuickShell calendar
widget. It reads events from the calendars available to the authorized Google
account and can create events. Commands print JSON to standard output; errors
are printed to standard error and return a non-zero exit status.

## Requirements

- Python 3.9 or newer
- A Google account with access to the calendars you want to use
- The Google Calendar API Python dependencies:

```sh
python3 -m pip install google-api-python-client google-auth-httplib2 google-auth-oauthlib
```

Install these packages into the same Python environment that will run the
script. From this directory, the script can be run with:

```sh
python3 google_calendar.py --help
```

## Google API credentials

The script expects an OAuth desktop-app client file named `credentials.json` in
the same directory as `google_calendar.py`.

1. Open the [Google Cloud Console](https://console.cloud.google.com/) and
   create or select a project.
2. In **APIs & Services → Library**, find and enable **Google Calendar API**.
3. Configure the project's OAuth consent screen (also called Google Auth
   Platform in some Console layouts). Choose an audience appropriate for your
   account. If the app is in testing mode, add your Google account as a test
   user.
4. In **APIs & Services → Credentials**, choose **Create Credentials →
   OAuth client ID**, then select **Desktop app** as the application type.
5. Download the client JSON file and save it as `credentials.json` beside
   `google_calendar.py`.

`credentials.json` contains OAuth client configuration, including a client
secret. Keep it private; do not publish it, share it, or add it to version
control. The repository currently ignores JSON files, but do not force-add
these credentials.

## Authorize the account and create `token.json`

You do not create `token.json` by hand. After saving `credentials.json`, run:

```sh
python3 google_calendar.py auth
```

The script opens a browser for Google sign-in and consent, then receives the
OAuth response through a temporary local callback. Complete the flow using the
Google account whose calendars the widget should access. On success, the
script writes `token.json` beside itself and prints a success response.

`token.json` is generated authentication data for that account. It includes
tokens that let the script access Google Calendar within the granted scopes,
so keep it private as well. The script restricts its file permissions to the
current user (`0600`). Do not share it or add it to version control.

The requested scopes allow the script to list calendars and read/write
calendar events. If you revoke the app's access in your Google Account or need
to authorize a different account, run the `auth` command again. It starts a
fresh sign-in without trying to use the cached token and replaces `token.json`
after authorization succeeds.

If a calendar command reports `invalid_grant`, Google has rejected the saved
refresh token even if the local JSON file is present and readable. Run
`python3 google_calendar.py auth` from this directory and complete the browser
sign-in. No client secret or token contents need to be edited manually.

## Commands

Run commands from this directory, or provide the script's full path. The
credential and token paths are resolved relative to the script, not the
current working directory.

### Display settings

The backend reads `settings.json` beside `google_calendar.py` when fetching
events. Calendar IDs in `hidden_calendars` are excluded. Cancelled events and
events where the current user has declined are excluded unless
`show_cancelled_events` or `show_declined_events`, respectively, is set to
`true`.

### List calendars

```sh
python3 google_calendar.py calendars
```

Prints calendar IDs, names, colours, time zones, and access roles. Use an
appropriate calendar ID with `add`; `primary` is the default.

### Get a month's events

```sh
python3 google_calendar.py month --year 2026 --month 12
```

`--month` must be between 1 and 12. The result includes the month metadata and
events from the calendars returned by the Google Calendar API.

### Get upcoming events

```sh
python3 google_calendar.py upcoming
python3 google_calendar.py upcoming --limit 10
```

Returns events over the next 30 days. `--limit` defaults to 5 and must be
between 1 and 100.

### Create an event

```sh
python3 google_calendar.py add \
  --title "Project check-in" \
  --start "2026-12-10T14:00:00-05:00" \
  --end "2026-12-10T14:30:00-05:00" \
  --calendar primary \
  --description "Review project status" \
  --location "Online"
```

`--title`, `--start`, and `--end` are required. `--calendar` defaults to
`primary`; description and location are optional. Supply either two
date-times or two dates:

- Timed events accept ISO 8601 date-times. Include a UTC offset (as in the
  example) to make the intended time zone explicit. A date-time without an
  offset is interpreted in the machine's local time zone.
- All-day events use `YYYY-MM-DD` for both values, for example
  `--start "2026-12-10" --end "2026-12-11"`. The end date is exclusive, as in
  Google Calendar's all-day event format.

The start and end must be the same kind (both dates or both date-times), and
the end must be later than the start.