# calendars-cli

A command-line interface for interacting with macOS Calendar from the terminal.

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

The binary will be at `.build/release/calendars-cli`.

## Usage

### List Calendars

```bash
# List all available calendars
calendars-cli show-calendars

# Output as JSON
calendars-cli show-calendars --format json
```

### Show Events

```bash
# Show today's events (default)
calendars-cli show

# Show events for a specific calendar
calendars-cli show --calendar "Work"

# Show events in a date range
calendars-cli show --start-date "tomorrow" --end-date "next friday"

# Show events sorted by start time
calendars-cli show --sort start-date

# Output as JSON
calendars-cli show --format json
```

### Add Events

```bash
# Add an event with start and end times
calendars-cli add "Team Meeting" --start "tomorrow 2pm" --end "tomorrow 3pm"

# Add to a specific calendar
calendars-cli add "Lunch" --start "today 12pm" --end "today 1pm" --calendar "Personal"

# Add an all-day event
calendars-cli add "Vacation" --all-day --start "next monday"

# Add with location and notes
calendars-cli add "Doctor Appointment" --start "friday 10am" --end "friday 11am" \
    --location "123 Medical Center" --notes "Annual checkup"

# Add with alarm (15 minutes before)
calendars-cli add "Interview" --start "tomorrow 3pm" --end "tomorrow 4pm" --alarm 15

# Add recurring event
calendars-cli add "Weekly Standup" --start "monday 9am" --end "monday 9:30am" \
    --recurrence "every week"
```

### Edit Events

```bash
# Edit event title
calendars-cli edit <event-id> --title "New Title"

# Change event time
calendars-cli edit <event-id> --start "tomorrow 3pm" --end "tomorrow 4pm"

# Move to different calendar
calendars-cli edit <event-id> --calendar "Work"

# Add/update location
calendars-cli edit <event-id> --location "Conference Room A"
```

### Delete Events

```bash
calendars-cli delete <event-id>
```

### Create New Calendar

```bash
calendars-cli new-calendar "Projects"

# Specify source (iCloud, local, etc.)
calendars-cli new-calendar "Projects" --source "iCloud"
```

## Natural Language Dates

The CLI supports natural language date parsing:

- `today`, `tomorrow`, `yesterday`
- `next monday`, `this friday`
- `in 3 days`, `in 2 weeks`
- `2pm`, `14:00`, `9:30am`
- `tomorrow 2pm`, `next friday 10am`
- `Dec 25`, `2025-01-15`

## Recurrence Rules

Natural language recurrence patterns:

- `every day` - daily
- `every week` - weekly
- `every 2 weeks` - bi-weekly
- `every month` - monthly
- `every year` - yearly
- `daily for 10 times` - daily with occurrence count
- `weekly until Dec 2025` - weekly until specific date

## Output Formats

- `--format plain` (default) - Human-readable output
- `--format json` - JSON output for scripting

## Calendar Access

On first run, macOS will prompt you to grant calendar access. You can also grant access via:

**System Settings > Privacy & Security > Calendar**

## License

MIT
