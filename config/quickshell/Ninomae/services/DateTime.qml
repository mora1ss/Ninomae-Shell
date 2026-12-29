pragma Singleton
pragma ComponentBehavior: Bound
import qs
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
/**
 * A nice wrapper for date and time strings.
 */
Singleton {
    id: root
    readonly property alias clock: clock
    SystemClock {
        id: clock
        precision: {
            if (Config.options.time.secondPrecision || GlobalStates.screenLocked)
                return SystemClock.Seconds;
            return SystemClock.Minutes;
        }
        onDateChanged: root.refresh()
    }
    // Config.options.time.format; with showAmPm off, a 12-hour format ("h:mm AP") drops its AM/PM
    readonly property string timeFormat: Config.options?.time?.format ?? "hh:mm"
    readonly property bool is12Hour: /a/i.test(timeFormat)
    readonly property bool showAmPm: Config.options?.time?.showAmPm ?? true
    readonly property string timeFormatNoAmPm: is12Hour ? formatWithoutAmPm(timeFormat) : timeFormat
    readonly property string effectiveTimeFormat: (is12Hour && !showAmPm) ? timeFormatNoAmPm : timeFormat
    // Set when the clock ticks or the formats change, not bound to the clock: while the shell reloads, the old copy's
    // bindings ran again as its clock went away and came out undefined, which QML warned about at every reload
    property string time: ""
    // The time without its AM/PM, for places that show amPm on its own
    property string timeNoAmPm: ""
    property string amPm: ""
    property string date: ""
    property int hours: 0
    property int minutes: 0
    readonly property var formats: [timeFormat, showAmPm, Config.options?.time?.dateFormat]
    onFormatsChanged: refresh()
    // time.dateFormat says which comes first, the day or the month: "Fri 25 Dec" or "Fri Dec 25"
    function isMonthFirst(format) { return /M.*d/.test(format ?? ""); }
    readonly property bool monthFirst: isMonthFirst(Config.options?.time?.dateFormat)
    function shortDate(day, format) { return Qt.locale().toString(day, isMonthFirst(format) ? "ddd MMM d" : "ddd d MMM"); }
    function formatWithoutAmPm(format) {
        return (format ?? "").replace(/\s*AP\b/gi, "").replace(/\bAP\s*/gi, "").trim() || "h:mm";
    }
    function refresh() {
        const d = clock.date;
        if (!d) return; // None for a moment at startup
        // Format the clock itself without the AM/PM token so locales that spell it out
        // (e.g. pt_BR "da manhã") don't leak it when AM/PM is hidden.
        timeNoAmPm = Qt.locale().toString(d, timeFormatNoAmPm) ?? "";
        amPm = is12Hour ? (Qt.locale().toString(d, "AP") ?? "") : "";
        time = (is12Hour && showAmPm) ? (Qt.locale().toString(d, timeFormat) ?? "") : timeNoAmPm;
        date = shortDate(d, Config.options?.time?.dateFormat) ?? "";
        hours = clock.hours;
        minutes = clock.minutes;
    }
    property string uptime: "0h 0m"
    function updateUptime() {
        fileUptime.reload();
        const textUptime = fileUptime.text();
        const uptimeSeconds = Number(textUptime.split(" ")[0] ?? 0);
        // Convert seconds to days, hours, and minutes
        const days = Math.floor(uptimeSeconds / 86400);
        const hours = Math.floor((uptimeSeconds % 86400) / 3600);
        const minutes = Math.floor((uptimeSeconds % 3600) / 60);
        // Build the formatted uptime string
        let formatted = "";
        if (days > 0)
            formatted += `${days}d`;
        if (hours > 0)
            formatted += `${formatted ? " " : ""}${hours}h`;
        if (minutes > 0 || !formatted)
            formatted += `${formatted ? " " : ""}${minutes}m`;
        uptime = formatted;
    }
    Component.onCompleted: { refresh(); updateUptime(); }
    // Uptime only shows minutes, so refresh it on the clock's own tick instead of a separate timer
    Connections {
        target: clock
        function onDateChanged() {
            root.updateUptime();
        }
    }
    FileView {
        id: fileUptime
        path: "/proc/uptime"
        blockAllReads: true
    }
}
