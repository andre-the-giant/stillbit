import Foundation

/// The in-app user guide. Every string is localized (en, fr).
struct GuideTopic: Identifiable, Sendable {
    enum Block: Sendable {
        case paragraph(LocalizedStringResource)
        case steps([LocalizedStringResource])
        case tip(LocalizedStringResource)
        case question(LocalizedStringResource, answer: LocalizedStringResource)
    }

    let id: String
    let icon: String
    let title: LocalizedStringResource
    let summary: LocalizedStringResource
    let blocks: [Block]
}

enum Guide {
    static let topics: [GuideTopic] = [
        GuideTopic(id: "start", icon: "leaf", title: "Getting started", summary: "Set up StillBit in three steps.", blocks: [
            .steps([
                "Create a block list with the apps and websites that distract you.",
                "Start a focus session now, or add a schedule or a daily limit.",
                "Open a blocked app: StillBit's blocking screen appears instead.",
            ]),
            .tip("Everything stays on your iPhone. There's no account to create."),
        ]),
        GuideTopic(id: "lists", icon: "square.stack.3d.up", title: "Block lists", summary: "Group the apps, categories and websites to block.", blocks: [
            .paragraph("A list is a named group, like “Social media” or “Games”. Focus sessions, schedules and limits all block lists, so you set your apps up once and reuse them."),
            .steps([
                "Open Lists and tap +.",
                "Name the list, then tap Choose apps and websites.",
                "Pick apps, whole categories or websites, then tap Save.",
            ]),
            .tip("Choosing a category blocks every app in it, including apps you install later."),
            .paragraph("iOS shows app names and icons on StillBit's screens, but StillBit itself never learns which apps you picked."),
        ]),
        GuideTopic(id: "focus", icon: "timer", title: "Focus now", summary: "Block your lists right away, for a set time.", blocks: [
            .steps([
                "On Today, choose a duration and one or more lists.",
                "Tap Start. The ring shows the time left.",
                "Need more time? Tap + 15 min. Done early? Tap End (not in strict mode).",
            ]),
            .paragraph("The session keeps running and ends on time, even if you close StillBit."),
            .tip("A session lasts at least 15 minutes: that's the shortest timer iOS allows."),
        ]),
        GuideTopic(id: "schedules", icon: "calendar.badge.clock", title: "Schedules", summary: "Recurring blocks on the days and hours you choose.", blocks: [
            .steps([
                "Open Rules and tap a template (Work hours, Evening, Night) or +.",
                "Set the start and end times, the days, and the lists to block.",
                "Tap Save. The block starts and ends by itself, even with StillBit closed.",
            ]),
            .paragraph("If the end time is earlier than the start time, the schedule runs overnight and ends the next day. It counts as the day it starts on."),
            .tip("Use the switch on a schedule to pause it without deleting it."),
        ]),
        GuideTopic(id: "limits", icon: "hourglass", title: "Daily limits", summary: "A daily time budget for a list.", blocks: [
            .steps([
                "In Rules › Daily limits, tap Add a daily limit.",
                "Pick a list and a budget, like 30 minutes.",
                "Once the apps in that list have been used that long today, they're blocked until midnight.",
            ]),
            .paragraph("iOS counts the time, not StillBit, and doesn't share it: StillBit only learns when the budget is used up. Your usage so far appears in Stats."),
            .tip("On iOS versions older than 17.4, time is counted from when you create or change the limit."),
        ]),
        GuideTopic(id: "strict", icon: "lock.fill", title: "Strict mode", summary: "Make your blocks hold when willpower doesn't.", blocks: [
            .paragraph("When strict mode is on, a focus session can't be ended or shortened, a schedule or limit that is blocking can't be turned off or edited, apps can't be removed from a list that is blocking, and the blocking screen has no break button."),
            .paragraph("You can always make a block stronger: extend a session, add apps, or lower a budget."),
            .steps([
                "Open Settings › Strict mode.",
                "Read what you give up, then hold the button to confirm.",
                "To turn it off, wait until nothing is blocking.",
            ]),
            .tip("iOS always lets you remove Screen Time access or delete the app, which lifts every block. Strict mode stops impulses; it can't lock you out."),
        ]),
        GuideTopic(id: "shield", icon: "hand.raised", title: "Blocking screen", summary: "What you see when you open a blocked app.", blocks: [
            .paragraph("Opening a blocked app or website shows StillBit's screen, with the app's name and when the block ends."),
            .steps([
                "Close app takes you back to the Home Screen.",
                "Take a 15-min break lifts your blocks for 15 minutes. They come back by themselves.",
            ]),
            .tip("The break button isn't available in strict mode."),
        ]),
        GuideTopic(id: "stats", icon: "chart.bar.xaxis", title: "Stats", summary: "Your screen time today and over 7 days.", blocks: [
            .paragraph("Today shows your total and your top apps. Stats shows the last 7 days: a bar per day, the total, the daily average and your most used apps, plus today's pickups."),
            .tip("iOS computes these numbers and keeps them private: they're shown inside StillBit but never leave iOS. They can take a few seconds to appear."),
        ]),
        GuideTopic(id: "widget", icon: "apps.iphone", title: "Widget", summary: "Your day at a glance on the Home Screen.", blocks: [
            .steps([
                "Touch and hold the Home Screen, then tap Edit › Add Widget.",
                "Search for StillBit and pick the small or medium size.",
                "The widget shows the current block and its countdown, or your next schedule.",
            ]),
            .paragraph("To show today's approximate screen time, turn on the daily total in Settings › Widget and select every category. It counts in 15-minute steps."),
        ]),
        GuideTopic(id: "access", icon: "exclamationmark.shield", title: "Screen Time access", summary: "StillBit needs it to block anything.", blocks: [
            .paragraph("StillBit uses Apple's Screen Time to block apps. Without access nothing is blocked, but your lists and schedules are kept."),
            .paragraph("iOS sometimes turns this access off, for example after an update. StillBit checks every time it opens and shows a screen to turn it back on."),
            .steps([
                "Tap Allow access and confirm with Face ID or your passcode.",
                "If no prompt appears, open Settings › Screen Time and allow StillBit.",
            ]),
        ]),
        GuideTopic(id: "privacy", icon: "lock.shield", title: "Privacy", summary: "Paid once. Nothing leaves your iPhone.", blocks: [
            .paragraph("No account, no ads, no analytics, no tracking. Your lists, schedules and settings are stored only on this iPhone."),
            .tip("Deleting StillBit erases all of its data and lifts every block."),
        ]),
        GuideTopic(id: "full", icon: "lock.open", title: "Free and full version", summary: "What's free, and what the one-time purchase adds.", blocks: [
            .paragraph("The free version includes one list and focus sessions, for as long as you like."),
            .paragraph("The full version adds unlimited lists, schedules, daily limits, strict mode and the daily total in the widget. It's a one-time purchase, shared with your family through Family Sharing."),
            .steps([
                "Open Settings and find the StillBit card.",
                "Start the free 7-day trial, or unlock the full version right away.",
                "New iPhone? Open the same screen and tap Restore purchase.",
            ]),
            .tip("When the trial ends, nothing is deleted: your schedules and limits pause, and come back as soon as you unlock."),
        ]),
        GuideTopic(id: "faq", icon: "questionmark.circle", title: "Questions", summary: "Short answers to common questions.", blocks: [
            .question("Why at least 15 minutes?", answer: "It's the shortest block iOS can schedule."),
            .question("Why can't I turn on more schedules or limits?", answer: "iOS lets an app watch about 20 activities. StillBit allows up to 16 schedules and limits switched on at once, so that sessions and breaks always work."),
            .question("A block didn't start or end on time.", answer: "Open StillBit: it checks and repairs blocks each time it opens. Also check that Screen Time access is on."),
            .question("Does StillBit work on my other devices?", answer: "Not yet. This version works on this iPhone only."),
        ]),
    ]
}
