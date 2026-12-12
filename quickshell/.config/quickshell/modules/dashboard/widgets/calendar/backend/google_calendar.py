#!/usr/bin/env python3


import argparse
import calendar as pycalendar
import json
import sys
from datetime import date, datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

from google.auth.exceptions import RefreshError
from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from googleapiclient.discovery import build

# Config

BASE_DIR = Path(__file__).resolve().parent

CREDENTIALS_FILE = BASE_DIR / "credentials.json"
TOKEN_FILE = BASE_DIR / "token.json"
SETTINGS_FILE = BASE_DIR / "settings.json"

SCOPES = [
    "https://www.googleapis.com/auth/calendar.events",
    "https://www.googleapis.com/auth/calendar.calendarlist.readonly",
]

# Auth


def get_service(force_auth=False):
    creds = None
    if not force_auth and TOKEN_FILE.exists():
        creds = Credentials.from_authorized_user_file(TOKEN_FILE, SCOPES)
    if not creds or not creds.valid:
        if creds and creds.expired and creds.refresh_token:
            try:
                creds.refresh(Request())
            except RefreshError as error:
                if "invalid_grant" in str(error):
                    raise RuntimeError(
                        "Google rejected the saved authorization. Run "
                        "`python3 google_calendar.py auth` to sign in again."
                    ) from error
                raise
        else:
            if not CREDENTIALS_FILE.exists():
                raise FileNotFoundError(
                    f"Credentials file not found: {CREDENTIALS_FILE}"
                )
            flow = InstalledAppFlow.from_client_secrets_file(CREDENTIALS_FILE, SCOPES)
            creds = flow.run_local_server(port=0)
        TOKEN_FILE.write_text(creds.to_json())
        TOKEN_FILE.chmod(0o600)
    return build("calendar", "v3", credentials=creds, cache_discovery=False)


# Time helpers

local_timezone = lambda: datetime.now(ZoneInfo("UTC")).astimezone().tzinfo


def parse_datetime(value):
    # YYYY-MM-DD means an all day event
    if len(value) == 10:
        return date.fromisoformat(value)

    result = datetime.fromisoformat(value)
    if result.tzinfo is None:
        result = result.replace(tzinfo=local_timezone())
    return result


def format_datetime(value):
    if isinstance(value, date) and not isinstance(value, datetime):
        return {"date": value.isoformat()}
    return {"dateTime": value.astimezone(local_timezone()).isoformat()}


# Calendar info and colours


def get_calendars(service):
    result = service.calendarList().list(maxResults=250, showHidden=False).execute()
    palette_result = service.colors().get().execute()
    palette = palette_result.get("calendar", {})
    calendars = []
    for cal in result.get("items", []):
        calendar_id = cal.get("id")
        if not calendar_id:
            continue

        name = cal.get("summary") or cal.get("summaryOverride") or "Untitled"
        colour = cal.get("backgroundColor")
        if not colour:
            colour_id = cal.get("colorId")
            colour = palette.get(colour_id, {}).get("background", "#818cf8")
        calendars.append(
            {
                "id": calendar_id,
                "name": name,
                "colour": colour,
                "foregroundColour": cal.get("foregroundColor", "#ffffff"),
                "primary": cal.get("primary", False),
                "timeZone": cal.get("timeZone"),
                "accessRole": cal.get("accessRole"),
            }
        )
    return calendars


# Filtering events


def load_settings():
    settings = json.loads(SETTINGS_FILE.read_text(encoding="utf-8"))
    if not isinstance(settings, dict):
        raise TypeError(f"Settings must be a JSON object: {SETTINGS_FILE}")

    hidden_calendars = settings.get("hidden_calendars", [])
    if not isinstance(hidden_calendars, list) or not all(
        isinstance(calendar_id, str) for calendar_id in hidden_calendars
    ):
        raise ValueError("'hidden_calendars' must be a list of calendar IDs")

    for key in ("show_declined_events", "show_cancelled_events"):
        if key in settings and not isinstance(settings[key], bool):
            raise ValueError(f"'{key}' must be a boolean")

    return settings


def filter_calendars(calendars, settings):
    hidden = set(settings.get("hidden_calendars", []))
    return [cal for cal in calendars if cal["id"] not in hidden]


def should_display_event(event, settings):
    if event.get("status") == "cancelled" and not settings.get(
        "show_cancelled_events", False
    ):
        return False
    if not settings.get("show_declined_events", False):
        for attendee in event.get("attendees", []):
            if attendee.get("self") and attendee.get("responseStatus") == "declined":
                return False
    return True


# Event formatting


def format_event(event, calendar_info):
    start = event.get("start", {})
    end = event.get("end", {})

    return {
        "id": event.get("id"),
        "title": event.get("summary", "(No title)"),
        "description": event.get("description", ""),
        "location": event.get("location", ""),
        "start": start.get("dateTime", start.get("date")),
        "end": end.get("dateTime", end.get("date")),
        "allDay": "date" in start and "dateTime" not in start,
        "calendarId": calendar_info["id"],
        "calendarName": calendar_info["name"],
        "colour": calendar_info["colour"],
        "htmlLink": event.get("htmlLink"),
        "status": event.get("status", "confirmed"),
    }


# Fetch events across calendars


def fetch_events(service, time_min, time_max):
    settings = load_settings()
    calendars = filter_calendars(get_calendars(service), settings)
    events = []
    for cal in calendars:
        page_token = None
        while True:
            result = (
                service.events()
                .list(
                    calendarId=cal["id"],
                    timeMin=time_min.isoformat(),
                    timeMax=time_max.isoformat(),
                    singleEvents=True,
                    orderBy="startTime",
                    maxResults=250,
                    pageToken=page_token,
                )
                .execute()
            )
            for event in result.get("items", []):
                if not should_display_event(event, settings):
                    continue
                events.append(format_event(event, cal))
            page_token = result.get("nextPageToken")
            if not page_token:
                break
    events.sort(key=lambda e: e["start"])
    return events


# Monthly calendar


def month_events(service, year, month):
    first_day = datetime(year, month, 1, tzinfo=local_timezone())
    if month == 12:
        next_month = datetime(year + 1, 1, 1, tzinfo=local_timezone())
    else:
        next_month = datetime(year, month + 1, 1, tzinfo=local_timezone())

    events = fetch_events(service, first_day, next_month)
    return {
        "year": year,
        "month": month,
        "monthName": pycalendar.month_name[month],
        "daysInMonth": pycalendar.monthrange(year, month)[1],
        "firstWeekday": pycalendar.monthrange(year, month)[0],
        "events": events,
    }


# Upcoming events


def upcoming_events(service, limit=5):
    now = datetime.now().astimezone()
    end = now + timedelta(days=30)

    events = fetch_events(service, now, end)
    return {"events": events[:limit]}


# Create event


def create_event(
    service, title, start, end, calendar_id="primary", description="", location=""
):
    start_value = parse_datetime(start)
    end_value = parse_datetime(end)

    if type(start_value) is not type(end_value):
        raise ValueError(
            "Start and end must be of the same type (both date or both datetime)"
        )
    if end_value <= start_value:
        raise ValueError("End time must be after start time")
    if isinstance(start_value, datetime) and (
        start_value.tzinfo is None or end_value.tzinfo is None
    ):
        raise ValueError("Datetime values must be timezone-aware")

    event = {
        "summary": title,
        "description": description,
        "location": location,
        "start": format_datetime(start_value),
        "end": format_datetime(end_value),
    }
    created = service.events().insert(calendarId=calendar_id, body=event).execute()
    return {
        "success": True,
        "id": created.get("id"),
        "title": created.get("summary"),
        "htmlLink": created.get("htmlLink"),
    }


# JSON output

output = lambda data: print(json.dumps(data, indent=2))

# CLI


def main():
    parser = argparse.ArgumentParser(
        description="Google Calendar backend for QuickShell"
    )
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("auth")
    sub.add_parser("calendars")

    month_parser = sub.add_parser("month")
    month_parser.add_argument("--year", type=int, required=True)
    month_parser.add_argument("--month", type=int, required=True)

    upcoming_parser = sub.add_parser("upcoming")
    upcoming_parser.add_argument("--limit", type=int, default=5)

    add_parser = sub.add_parser("add")
    add_parser.add_argument("--title", required=True)
    add_parser.add_argument("--start", required=True)
    add_parser.add_argument("--end", required=True)
    add_parser.add_argument("--calendar", default="primary")
    add_parser.add_argument("--description", default="")
    add_parser.add_argument("--location", default="")

    args = parser.parse_args()

    try:
        service = get_service(force_auth=args.command == "auth")

        if args.command == "auth":
            output({"success": True, "message": "Authenticated!"})
        elif args.command == "calendars":
            output({"calendars": get_calendars(service)})
        elif args.command == "month":
            if not 1 <= args.month <= 12:
                raise ValueError("Month must be between 1 and 12")
            output(month_events(service, args.year, args.month))
        elif args.command == "upcoming":
            if args.limit < 1 or args.limit > 100:
                raise ValueError("Limit must be between 1 and 100")
            output(upcoming_events(service, args.limit))
        elif args.command == "add":
            output(
                create_event(
                    service,
                    args.title,
                    args.start,
                    args.end,
                    args.calendar,
                    args.description,
                    args.location,
                )
            )
    except Exception as error:
        print(json.dumps({"success": False, "error": str(error)}), file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
