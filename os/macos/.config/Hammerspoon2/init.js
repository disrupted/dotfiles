const plexamp = 'tv.plex.plexamp'
const plexampSize = { w: 235, h: 490 }

function secondaryScreen() {
    const primary = hs.screen.primary()
    return hs.screen.all().find((screen) => screen.id !== primary.id)
}

function placePlexamp() {
    const win = hs.application.matchingBundleID(plexamp)?.mainWindow
    if (!win) {
        return false
    }
    const secondary = secondaryScreen()
    const screen = secondary ?? hs.screen.primary()
    const visible = screen.frame
    const full = screen.fullFrame
    return win.moveAndResize(
        new HSRect(
            secondary ? visible.x : visible.x + visible.w - plexampSize.w,
            full.y + full.h - plexampSize.h,
            plexampSize.w,
            plexampSize.h,
        ),
    )
}

function applyLayout() {
    const autohide = hs.screen.all().length === 1
    hs.osascript.applescript(
        `tell application "System Events" to set the autohide of the dock preferences to ${autohide}`,
    )
    placePlexamp()
}

let layoutTimer
function scheduleLayout() {
    layoutTimer?.stop()
    layoutTimer = hs.timer.doAfter(0.2, applyLayout)
}

hs.screen.on('change', scheduleLayout)

hs.power.on('systemDidWake', () => {
    const output = hs.audiodevice.defaultOutputDevice()
    if (output) {
        output.muted = true
    }
    scheduleLayout()
})

hs.application.on('didLaunch', (app) => {
    if (app.bundleID !== plexamp) {
        return
    }
    let attempts = 0
    const timer = hs.timer.doEvery(0.5, () => {
        attempts += 1
        if (placePlexamp() || attempts >= 20) {
            timer.stop()
        }
    })
})

hs.hotkey.bind(
    ['alt', 'cmd'],
    'm',
    () => {
        hs.application.launchOrFocus(plexamp).then(placePlexamp)
    },
    null,
    null,
)
