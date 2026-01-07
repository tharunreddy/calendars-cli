# calendars-cli

A powerful command-line interface for interacting with macOS Calendar. Manage your events, calendars, and schedules directly from your terminal.

## Installation

### From Source

```bash
make install
```

This will build the release version and install it to `/usr/local/bin/calendars-cli`.

### Manual Build

```bash
swift build -c release
```

The binary will be located at `.build/release/calendars-cli`.

## Usage

### List Calendars

List all available calendars on your system.

```bash
# List all calendars
calendars-cli show-calendars

# Output as JSON
calendars-cli show-calendars --format json
```

### Show Events

List events within a specific date range. Defaults to today's events if no date range is specified.

```bash
# Show today's events
calendars-cli show

# Show events for a specific calendar
calendars-cli show --calendar "Work"

# Show events in a specific date range
calendars-cli show --start-date "tomorrow" --end-date "next friday"

# Sort events
calendars-cli show --sort start-date --sort-order ascending

# Output as JSON
calendars-cli show --format json
```

**Options:**
- `--calendar`: Filter by calendar name.
- `--start-date`: Start date for search (natural language supported).
- `--end-date`: End date for search (natural language supported).
- `--sort`: Sort field (`start-date`, `end-date`, `title`, `location`, `notes`).
- `--sort-order`: Sort order (`ascending`, `descending`).
- `--format`: Output format (`plain`, `json`).

### Add Events

Create new events with various options like attendees, alarms, and recurrence rules.

```bash
# Basic event
calendars-cli add "Team Meeting" --start "tomorrow 2pm" --end "tomorrow 3pm"

# Add to specific calendar
calendars-cli add "Lunch" --calendar "Personal" --start "today 12pm" --end "today 1pm"

# All-day event
calendars-cli add "Vacation" --all-day --start "next monday"

# Detailed event
calendars-cli add "Doctor Appointment" \
    --start "friday 10am" --end "friday 11am" \
    --location "123 Medical Center" \
    --notes "Bring insurance card" \
    --url "https://hospital.com"

# Add attendees and alarms
calendars-cli add "Interview" \
    --start "tomorrow 3pm" --end "tomorrow 4pm" \
    --attendee "interviewer@company.com" \
    --alarm 15 \
    --alarm 60

# Recurring event
calendars-cli add "Weekly Standup" \
    --start "monday 9am" --end "monday 9:30am" \
    --recurrence "every week"
```

**Options:**
- `--calendar`: Target calendar.
- `--start`, `--end`: Event timing (natural language).
- `--all-day`: Mark as an all-day event.
- `--location`: Event location.
- `--notes`: Event notes/description.
- `--url`: Associated URL.
- `--attendee`: Email address of attendee (can be used multiple times).
- `--alarm`: Alarm in minutes before the event (can be used multiple times).
- `--recurrence`: Recurrence rule (e.g., "every week").

### Edit Events

Modify existing events. You'll need the event ID, which can be retrieved using the `show` command (with JSON format or plain text output).

```bash
calendars-cli edit <event-id> --title "New Title"
calendars-cli edit <event-id> --start "tomorrow 4pm" --end "tomorrow 5pm"
calendars-cli edit <event-id> --location "Conference Room B"
calendars-cli edit <event-id> --recurrence "every month"
```

**Note:** You can only add or update attendees for events where you are the organizer.

### Delete Events

Remove an event by its identifier.

```bash
calendars-cli delete <event-id>
```

### Create New Calendar

Create a new calendar in your default or specified source (e.g., iCloud, Local).

```bash
calendars-cli new-calendar "Project X"
calendars-cli new-calendar "Project X" --source "iCloud"
```

## Natural Language Dates

The CLI uses a powerful natural language parser for dates and times. You can use phrases like:

- **Relative dates:** `today`, `tomorrow`, `yesterday`, `in 3 days`, `next friday`
- **Times:** `2pm`, `14:00`, `9:30am`, `noon`, `midnight`
- **Combined:** `tomorrow 2pm`, `next monday at 10am`, `friday evening`
- **Explicit:** `2023-12-25`, `Jan 15 2024`

## Recurrence Rules

Define repeating events using natural language patterns:

- `every day` / `daily`
- `every week` / `weekly`
- `every 2 weeks`
- `every month` / `monthly`
- `every year` / `yearly`
- `daily for 10 times` (limit by occurrence count)
- `weekly until Dec 2025` (limit by end date)

## Output Formats

- **Plain (Default):** Human-readable text format.
- **JSON:** Machine-readable JSON, useful for scripting and integration with other tools.

## Calendar Access

On the first run, macOS will ask for permission to access your calendars. If you need to change this later, go to:

**System Settings > Privacy & Security > Calendars**

## Credits

This project was inspired by and/or utilizes concepts from:

- [reminders-cli](https://github.com/keith/reminders-cli) by Keith Smiley
- [mcp-ical](https://github.com/Omar-V2/mcp-ical) by Omar Al-Walaie

## License

MIT
