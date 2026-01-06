import Darwin
import CalendarsLibrary

switch Calendars.requestAccess() {
case (true, _):
    CLI.main()
case (false, let error):
    print("error: you need to grant calendar access")
    if let error {
        print("error: \(error.localizedDescription)")
    }
    exit(1)
}
