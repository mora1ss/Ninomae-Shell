import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.lock
ContentPage {
    id: page
    readonly property var lock: Config.options.lock
    readonly property var battery: Config.options.battery
    // One of hypridle's timeouts
    component IdleRow: ConfigComboBox {
        required property string kind
        required property var choices // Seconds
        readonly property int seconds: IdleTimes[kind]
        visible: seconds > 0
        currentValue: seconds
        fallbackText: page.duration(seconds)
        options: choices.concat(IdleTimes.never).map(s => ({ displayName: page.duration(s), value: s }))
        onSelected: v => IdleTimes.set(kind, v)
    }
    ShellState { id: idle; target: "idle" } // Stay awake
    function duration(seconds) { // "5 min", "1 h"
        if (seconds >= IdleTimes.never) return Translation.tr("Never");
        if (seconds >= 3600 && seconds % 3600 === 0)
            return Translation.tr("%1 h").arg(seconds / 3600);
        if (seconds < 60) return Translation.tr("%1 s").arg(seconds);
        return Translation.tr("%1 min").arg(Math.round(seconds / 60));
    }

    ContentSection {
        title: Translation.tr("Lock and login screen")
        icon: "lock"
        // A little lock screen as yours looks, beside the look, so a change shows right there
        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            // The wallpaper (blurred as set) and the panel on the right
            ClippingRectangle {
                id: lockPreview
                Layout.leftMargin: 16 // Under the section's name
                Layout.preferredWidth: 284 // As tall as the rows beside it, with a little room
                Layout.preferredHeight: Math.round(width * 9 / 16)
                Layout.alignment: Qt.AlignVCenter
                radius: Appearance.rounding.small
                color: Appearance.colors.colLayer2
                StyledImage {
                    id: previewWallpaper
                    anchors.fill: parent
                    source: Config.wallpaperPath
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 560
                    asynchronous: true
                    visible: blurRow.shown === 0
                }
                MultiEffect { // The blur, scaled down to the preview's size
                    anchors.fill: parent
                    visible: blurRow.shown > 0
                    source: previewWallpaper
                    blurEnabled: true
                    blurMax: 32
                    blur: Math.min(1, blurRow.shown * (lockPreview.width / 1920) / 8)
                }
                Rectangle { // Shade
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: ColorUtils.transparentize(Appearance.m3colors.m3background, 0.88) }
                        GradientStop { position: 0.40; color: "transparent" }
                        GradientStop { position: 1.0; color: ColorUtils.transparentize(Appearance.m3colors.m3background, 0.45) }
                    }
                }

                // Scaled 1920x1080 Veil preview (same approach as Nebula's LockPreview)
                Item {
                    id: previewPanel
                    readonly property real designWidth: 1920
                    readonly property real designHeight: 1080
                    readonly property real k: Math.min(lockPreview.width / designWidth, lockPreview.height / designHeight)
                    width: designWidth
                    height: designHeight
                    transformOrigin: Item.TopLeft
                    scale: k
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter

                    // Clock (bottom-left)
                    Item {
                        anchors.left: parent.left
                        anchors.leftMargin: 112
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 104
                        width: clockCol.implicitWidth
                        height: clockCol.implicitHeight

                        Column {
                            id: clockCol
                            spacing: 6
                            StyledText {
                                text: Qt.locale().toString(new Date(), "dddd, d MMMM").toUpperCase()
                                font.family: "Titan One"
                                font.pixelSize: 30
                                font.weight: Font.Medium
                                font.letterSpacing: 4
                                color: Appearance.colors.colSubtext
                            }
                            Row {
                                spacing: 0
                                Text {
                                    id: previewClock
                                    text: DateTime.timeNoAmPm
                                    font.family: "Titan One"
                                    font.pixelSize: 260
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: -10
                                    color: Appearance.colors.colOnLayer0
                                    renderType: Text.NativeRendering
                                }
                                StyledText {
                                    visible: (Config.options.time.showAmPm ?? true) && DateTime.amPm !== ""
                                    anchors.baseline: previewClock.baseline
                                    anchors.baselineOffset: -previewClock.font.pixelSize * 0.08
                                    text: " " + DateTime.amPm
                                    font.family: "Titan One"
                                    font.pixelSize: previewClock.font.pixelSize * 0.18
                                    font.weight: Font.Medium
                                    color: Appearance.colors.colSubtext
                                }
                            }
                        }
                    }

                    // Auth column (bottom-right)
                    Column {
                        anchors.right: parent.right
                        anchors.rightMargin: 112
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 104
                        width: 520
                        spacing: 22

                        Row {
                            anchors.right: parent.right
                            spacing: 14
                            Repeater {
                                model: [
                                    { icon: "dark_mode", danger: false },
                                    { icon: "restart_alt", danger: false },
                                    { icon: "power_settings_new", danger: true }
                                ]
                                Rectangle {
                                    required property var modelData
                                    width: 64; height: 64; radius: 32
                                    color: ColorUtils.transparentize(Appearance.m3colors.m3surface, 0.35)
                                    border { width: 1; color: Appearance.ink(0.08) }
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: modelData.icon
                                        iconSize: 28
                                        color: modelData.danger ? Appearance.colors.colError : Appearance.colors.colOnLayer1
                                    }
                                }
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            spacing: 18
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 0
                                StyledText {
                                    anchors.right: parent.right
                                    text: SystemInfo.username
                                    font.family: "Titan One"
                                    font.pixelSize: 32
                                    font.weight: Font.DemiBold
                                    color: Appearance.colors.colOnLayer0
                                }
                                StyledText {
                                    anchors.right: parent.right
                                    text: {
                                        const h = new Date().getHours();
                                        if (h < 5) return Translation.tr("Still up");
                                        if (h < 12) return Translation.tr("Good morning");
                                        if (h < 17) return Translation.tr("Good afternoon");
                                        if (h < 22) return Translation.tr("Good evening");
                                        return Translation.tr("Still up");
                                    }
                                    font.pixelSize: 19
                                    color: Appearance.colors.colSubtext
                                }
                            }
                            Rectangle {
                                width: 80; height: 80; radius: 40
                                color: "transparent"
                                border { width: 3; color: Appearance.colors.colPrimary }
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 68; height: 68; radius: 34
                                    color: Appearance.colors.colSecondaryContainer
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "person"
                                        iconSize: 34
                                        fill: 1
                                        color: Appearance.colors.colOnSecondaryContainer
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 76
                            radius: 38
                            color: ColorUtils.transparentize(Appearance.m3colors.m3surface, 0.45)
                            border { width: 1.5; color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.35) }

                            MaterialSymbol {
                                id: previewLockIcon
                                x: 24
                                anchors.verticalCenter: parent.verticalCenter
                                text: "lock"
                                iconSize: 20
                                fill: 1
                                color: Appearance.colors.colPrimary
                            }

                            Row {
                                visible: !page.lock.materialShapeChars
                                anchors { left: previewLockIcon.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
                                spacing: 8
                                Repeater {
                                    model: 6
                                    Rectangle {
                                        width: 8; height: 8; radius: 4
                                        color: Appearance.colors.colOnLayer1
                                    }
                                }
                            }
                            Loader {
                                active: page.lock.materialShapeChars
                                anchors {
                                    left: previewLockIcon.right
                                    right: previewUnlock.left
                                    top: parent.top
                                    bottom: parent.bottom
                                    leftMargin: 10
                                    rightMargin: 8
                                }
                                sourceComponent: PasswordChars { length: 6 }
                            }

                            Rectangle {
                                id: previewUnlock
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                width: 56; height: 56; radius: 28
                                color: Appearance.colors.colPrimary
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: "arrow_forward"
                                    iconSize: 21
                                    fill: 1
                                    color: Appearance.colors.colOnPrimary
                                }
                            }
                        }
                    }
                }
            }
            ContentSubsection { // The look: no name, the preview beside says it
                Layout.alignment: Qt.AlignVCenter
                Layout.topMargin: 0
                ConfigSwitch {
                    text: Translation.tr("Shapes instead of dots")
                    description: Translation.tr("What your password looks like as you type")
                    option: "lock.materialShapeChars"
                }
                ConfigSwitch {
                    text: Translation.tr("Your next event")
                    description: Translation.tr("Anyone at the screen can read its name")
                    option: "lock.nextEvent"
                }
                SettingRow { // One slider for lock.blur's switch and amount: 0 is off (then only behind the glass)
                    id: blurRow
                    text: Translation.tr("Wallpaper blur")
                    description: Translation.tr("0 is sharp")
                    property real dragged: -1 // While dragging (saved when let go)
                    readonly property real shown: dragged >= 0 ? dragged : page.lock.blur.enable ? Math.min(60, page.lock.blur.radius) : 0
                    function save(amount) {
                        page.lock.blur.enable = amount > 0;
                        if (amount > 0) page.lock.blur.radius = amount;
                    }
                    CapsuleSlider {
                        Layout.fillWidth: false
                        Layout.preferredWidth: 200
                        level: blurRow.shown
                        to: 60 // The lock screen's blur is at its strongest there
                        stepSize: 5
                        unit: "px"
                        onMoved: value => blurRow.dragged = Math.round(value)
                        onPressedChanged: if (!pressed) {
                            if (blurRow.dragged >= 0) blurRow.save(blurRow.dragged);
                            blurRow.dragged = -1;
                        }
                        onAccepted: figure => blurRow.save(Math.round(figure))
                    }
                }
            }
        }
        SettingRow { // The login screen, the lock screen's twin: only when it has to be set up or updated (your password, once)
            id: login
            readonly property bool old: LoginScreen.state === "old"
            visible: old || LoginScreen.state === "missing"
            text: Translation.tr("Login screen")
            description: Translation.tr("To look like this one. Opens a terminal, which asks for your password once")
            RippleButtonWithIcon {
                materialIcon: login.old ? "sync" : "login"
                mainText: login.old ? Translation.tr("Update") : Translation.tr("Set up")
                onClicked: LoginScreen.setUp()
            }
        }
    }
    ContentSection { // hypridle's timeouts (services/IdleTimes.qml), in the order they happen
        visible: IdleTimes.loaded
        title: Translation.tr("When you're away")
        icon: "timer"
        IdleRow {
            kind: "lock"
            text: Translation.tr("Lock after")
            icon: "lock_clock"
            description: Translation.tr("Super+L locks straight away")
            choices: [60, 120, 180, 300, 600, 900, 1800, 3600]
        }
        IdleRow {
            kind: "screenOff"
            text: Translation.tr("Screen off after")
            icon: "desktop_access_disabled"
            description: Translation.tr("Any key or the mouse wakes it")
            choices: [120, 300, 600, 900, 1800, 3600]
        }
        ConfigComboBox {
            text: Translation.tr("Screen off when locked")
            icon: "lock"
            description: Translation.tr("Sooner, so the lock screen doesn't stand still for long")
            currentValue: page.lock.screenOffAfter
            fallbackText: page.duration(page.lock.screenOffAfter)
            options: [10, 30, 60, 120, 300].map(s => ({ displayName: page.duration(s), value: s }))
                .concat({ displayName: Translation.tr("As above"), value: 0 })
            onSelected: v => page.lock.screenOffAfter = v
        }
        IdleRow {
            kind: "sleep"
            text: Translation.tr("Sleep after")
            icon: "bedtime"
            description: Translation.tr("Nothing runs while it sleeps")
            choices: [300, 600, 900, 1800, 3600, 7200]
        }
        ConfigSwitch {
            text: Translation.tr("Wait for downloads")
            description: Translation.tr("It sleeps once Steam is done. The screen still locks and turns off")
            option: "power.awakeForDownloads"
        }
        ConfigSwitch {
            visible: idle.value.awake !== undefined
            text: Translation.tr("Stay awake")
            description: Translation.tr("None of these happen until you turn it off or restart")
            checked: idle.value.awake ?? false
            onClicked: {
                idle.tell("setAwake", !(idle.value.awake ?? false));
                checked = Qt.binding(() => idle.value.awake ?? false);
            }
        }
    }
    ContentSection {
        title: Translation.tr("Power")
        icon: "bolt"
        ConfigChoiceRow { // The control centre's
            text: Translation.tr("Power mode")
            description: PowerProfiles.profile === PowerProfile.PowerSaver ? Translation.tr("Quieter and cooler, but slower")
                : PowerProfiles.profile === PowerProfile.Performance ? Translation.tr("Full speed for games, louder fans")
                : Translation.tr("Fast when it needs to be")
            currentValue: PowerProfiles.profile
            options: [
                { displayName: Translation.tr("Power saver"), icon: "eco", value: PowerProfile.PowerSaver },
                { displayName: Translation.tr("Balanced"), icon: "balance", value: PowerProfile.Balanced },
                { displayName: Translation.tr("Performance"), icon: "bolt", value: PowerProfile.Performance }
            ].filter(m => m.value !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
            onSelected: value => PowerProfiles.profile = value
        }
    }
    ContentSection {
        title: Translation.tr("Security")
        icon: "shield"
        ConfigSwitch {
            text: Translation.tr("Lock at login")
            description: Translation.tr("For logins that skip the password, like auto-login")
            option: "lock.launchOnStartup"
        }
        ConfigSwitch {
            text: Translation.tr("Unlock the keyring too")
            description: Translation.tr("Where apps keep your passwords. Off, they ask for it")
            option: "lock.security.unlockKeyring"
        }
        ConfigSwitch {
            text: Translation.tr("Password to power off")
            description: Translation.tr("For the power buttons on the lock screen")
            option: "lock.security.requirePasswordToPower"
        }
    }

    ContentSection {
        title: Translation.tr("Battery")
        icon: "battery_full"
        visible: Battery.available // Only on machines with one
        // The battery as a slim bar filled to its level, each threshold a tick on it with its name under
        SettingsCard {
            Item {
                id: batteryBar
                Layout.fillWidth: true
                implicitHeight: 44
                readonly property real level: Math.max(0, Math.min(1, Battery.percentage))
                readonly property real trackHeight: 14
                readonly property real trackY: 6
                function at(percent) { return Math.round(Math.max(0, Math.min(1, percent / 100)) * width); }
                // Shown thresholds, lowest first
                readonly property var marks: [
                    { on: page.battery.automaticSuspend, at: page.battery.suspend, text: Translation.tr("Shuts down %1 %").arg(page.battery.suspend), tone: Appearance.colors.colError },
                    { on: true, at: page.battery.critical, text: Translation.tr("Critical %1 %").arg(page.battery.critical), tone: Appearance.colors.colError },
                    { on: true, at: page.battery.low, text: Translation.tr("Low %1 %").arg(page.battery.low), tone: Appearance.colors.colTertiary },
                    { on: page.battery.full <= 100, at: page.battery.full, text: Translation.tr("Charged %1 %").arg(page.battery.full), tone: Appearance.colors.colPrimary }
                ].filter(m => m.on).sort((a, b) => a.at - b.at)
                // Where each name goes: centred on its tick, pushed right clear of the one before, kept inside
                readonly property var labelX: {
                    const xs = [];
                    let end = -Infinity;
                    for (const m of marks) {
                        const w = labelMetrics.advanceWidth(m.text);
                        const x = Math.min(width - w, Math.max(0, at(m.at) - w / 2, end + 10));
                        xs.push(x);
                        end = x + w;
                    }
                    return xs;
                }
                FontMetrics { id: labelMetrics; font.family: Appearance.font.family.main; font.pixelSize: Appearance.font.pixelSize.smallest }
                Rectangle { // The track
                    y: batteryBar.trackY
                    width: parent.width
                    height: batteryBar.trackHeight
                    radius: height / 2
                    color: Appearance.ink(0.09)
                }
                Rectangle { // Filled to the level
                    id: batteryFill
                    y: batteryBar.trackY
                    width: Math.max(height, batteryBar.width * batteryBar.level)
                    height: batteryBar.trackHeight
                    radius: height / 2
                    color: Appearance.colors.colPrimary
                }
                Repeater {
                    model: batteryBar.marks
                    delegate: Item {
                        id: mark
                        required property var modelData
                        required property int index
                        Rectangle { // The tick
                            x: Math.min(batteryBar.width - width, Math.max(0, batteryBar.at(mark.modelData.at) - 1))
                            y: batteryBar.trackY - 3
                            width: 2
                            height: batteryBar.trackHeight + 6
                            radius: 1
                            color: mark.modelData.tone
                        }
                        StyledText { // Its name and level
                            x: batteryBar.labelX[mark.index] ?? 0
                            y: batteryBar.trackY + batteryBar.trackHeight + 6
                            text: mark.modelData.text
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            color: Appearance.colors.colSubtext
                        }
                    }
                }
                StyledText { // The level: on the fill when there's room, else just after it
                    readonly property bool onFill: batteryFill.width > implicitWidth + 16
                    x: onFill ? batteryFill.width - implicitWidth - 8 : batteryFill.width + 6
                    y: batteryBar.trackY
                    height: batteryBar.trackHeight
                    verticalAlignment: Text.AlignVCenter
                    text: (Battery.isCharging ? "⚡ " : "") + Math.round(batteryBar.level * 100) + " %"
                    font.family: Appearance.font.family.numbers
                    font.pixelSize: Appearance.font.pixelSize.smallest
                    font.weight: Font.Bold
                    color: onFill ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                }
            }
        }
        ContentSubsection {
            title: Translation.tr("Warnings")
            ConfigSpinBox {
                text: Translation.tr("Low at")
                description: Translation.tr("A notification when it drops to this")
                option: "battery.low"
                suffix: "%"
                from: 1
                to: 50
                stepSize: 1
            }
            ConfigSpinBox {
                text: Translation.tr("Critical at")
                description: Translation.tr("A louder one when it's nearly empty")
                option: "battery.critical"
                suffix: "%"
                from: 1
                to: 25
                stepSize: 1
            }
        }
        ContentSubsection {
            title: Translation.tr("Charging")
            // Off is battery.full at 101 (the level is never reached): the switch writes that, the level shows while it's on
            ConfigSwitch {
                text: Translation.tr("Tell me when it's charged")
                description: Translation.tr("A notification to unplug the charger")
                checked: Config.options.battery.full <= 100
                onClicked: Config.set("battery.full", Config.options.battery.full <= 100 ? 101 : 100)
            }
            ConfigSpinBox {
                visible: Config.options.battery.full <= 100
                text: Translation.tr("Charged at")
                option: "battery.full"
                suffix: "%"
                from: 90
                to: 100
                stepSize: 1
            }
        }
        ContentSubsection {
            title: Translation.tr("When it runs out")
            ConfigSwitch {
                text: Translation.tr("Shut down when it's empty")
                description: Translation.tr("With a notification first, so you can cancel")
                option: "battery.automaticSuspend"
            }
            ConfigSpinBox {
                text: Translation.tr("Shut down at")
                description: Translation.tr("So it doesn't die mid-sleep")
                visible: page.battery.automaticSuspend
                option: "battery.suspend"
                suffix: "%"
                from: 1
                to: 60
                stepSize: 1
            }
        }
    }
}
