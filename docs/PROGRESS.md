# Progress: what to test on the iPhone

Each finished step adds 3 lines here. Run `xcodegen generate` after pulling.

## Step 1: project and targets
1. Run the StillBit scheme on your iPhone. Xcode should register the 6 App IDs and sign them (Family Controls Development + App Group) without errors.
2. The app opens and shows a placeholder "StillBit" screen.
3. Nothing to test for Screen Time yet.

## Step 2: README and privacy
1. Nothing to run. Read README.md › "Requesting the Family Controls (Distribution) entitlement".
2. Add your contact email to docs/PRIVACY.md. Done: hello@yourwebsquad.com.
3. Once step 1 has signed on your device, you can submit the 5 Distribution requests at any time, since approval takes a while.

## Step 3: core logic
1. Nothing new on screen. Core logic only: BlockingEngine, schedule, limit and strict-mode rules (47 unit tests, `swift test`).
2. Optional: run `cd Packages/StillBitKit && swift test` on the Mac.
3. Note: one DeviceActivity per schedule (repeating daily, weekdays filtered in code), at most 16 schedules + limits combined.

## Step 4: onboarding and authorization
1. Fresh install: go through Welcome → How it works → Allow access. The Screen Time prompt appears; approve with Face ID.
2. Refusal: delete the app, reinstall, tap "Don't Allow". You should see the refusal card, "Try again" and "Open Settings". Then try again and approve.
3. Tracking step: choose "Choose what to track", select every category, Finish. The app lands on the 5 tabs. Switch the iPhone to French and check the texts.

## Step 5: block lists
1. Lists tab: create "Social media" (use a suggestion chip), pick 2–3 apps and a website, Save. The card shows icons and "3 apps · 1 website".
2. Create a second list, edit it (change the selection, rename), then delete it from the editor (confirmation dialog).
3. Check VoiceOver on a list card (reads name, summary, "Edit list") and the largest Dynamic Type size.

## Step 6: focus session
1. Today tab: choose 15 min and a list, Start. The card turns into a countdown ring, and opening a blocked app shows the system shield (custom design comes in step 10).
2. Tap "+ 15 min" (the end time moves), then End → confirm. The apps open again right away.
3. Start a 15-min session and leave it alone: when it ends, the apps unlock even with StillBit closed, and the card is back to "Focus now".

## Step 7: schedules
1. Rules tab: tap the "Work hours" template, set it to start 2 minutes from now and end 17 minutes later, Save. When the start time comes, the apps are blocked, even with StillBit closed.
2. Create an overnight schedule (22:30 → 07:00) on today's weekday only. It shows "Ends the next day" and blocks only from tonight.
3. Turn a schedule off with its switch while it's blocking (strict mode off): the apps open again within seconds.

## Step 8: daily limits
1. Rules tab › Daily limits: add a 5-minute limit on a list with one app you can use freely.
2. Use that app for about 5 minutes. It gets shielded and the card shows "Used up at …" with a Blocking badge (StillBit can be closed).
3. The next morning, the app is free again. On iOS older than 17.4, usage counts only from when the limit was created.

## Step 9: strict mode
1. Settings › Strict mode: the warning screen lists the costs; turn it on by holding the button about 1.5 s (letting go early resets it).
2. Start a 15-min focus: there's no End button, only "+15 min". During a strict schedule, its switch and editor are locked, and the list editor refuses to remove apps.
3. Try to turn strict mode off while something is blocking: you get an explanation. Once the block ends, it turns off normally.

## Step 10: blocking screen
1. Start a non-strict focus, open a blocked app: StillBit's screen shows the brass mark, "<App> is paused", a calm line, "Until hh:mm", "Close app" and "Take a 15-min break".
2. Tap the break button: the app opens; 15 minutes later it's blocked again. Note: if iOS refuses to schedule from the shield, the button does nothing (check Console for "Break refused").
3. Turn strict mode on and start a session: the blocking screen shows only "Close app". Check light/dark mode and a blocked website in Safari.

## Step 11: stats
1. Today tab: the bottom card shows today's screen time and your top 3 apps (with icons) after a few minutes of normal use.
2. Stats tab: "7 days" shows a bar chart (today in full brass), the total, the daily average and top apps; "Today" shows the top 10 and pickups.
3. VoiceOver on the chart reads each day and its duration. Note: the first report can take a few seconds to appear, since iOS computes it.

## Step 12: widget
1. Add the StillBit widget (small and medium) to the Home Screen. With nothing running, it shows the next schedule or "Nothing scheduled".
2. Start a focus session: within a few seconds the widget shows "Focus", the list name and a live countdown (a lock icon in strict mode).
3. With the daily total on (Settings › Widget), the total rises in 15-minute steps as you use the phone ("≈ 1 hr 15 min").

## Step 13: permission health check
1. Settings › Screen Time › (apps with Screen Time access) › turn StillBit off, then return to StillBit: the "Screen Time access is off" screen appears with Try again / Open Settings.
2. Tap Try again and approve: the app returns to the tabs, and schedules and limits are monitored again (check that a schedule still fires).
3. Cold launch with access granted: no permission screen flashes (at most a brief brass mark).

## Step 14: polish
1. Check the new app icon on the Home Screen in light, dark and tinted modes (long-press the Home Screen › Edit › Customize).
2. With Settings › Accessibility › Larger Text at maximum, walk through Today, Lists, Rules and Settings: no clipped text, and the countdown scales down inside its ring.
3. Turn on Reduce Motion: screen changes crossfade and the session ring stops breathing. Switch the iPhone to French and check a few screens.
