# Progress: what to test on the iPhone

Each finished step adds 3 lines here. Run `xcodegen generate` after pulling.

## Step 1: project and targets
1. Run the StillBit scheme on your iPhone. Xcode should register the 6 App IDs and sign them (Family Controls Development + App Group) without errors.
2. The app opens and shows a placeholder "StillBit" screen.
3. Nothing to test for Screen Time yet.

## Step 2: README and privacy
1. Nothing to run. Read README.md › "Requesting the Family Controls (Distribution) entitlement".
2. Add your contact email to docs/PRIVACY.md (look for ‹contact email›).
3. Once step 1 has signed on your device, you can submit the 5 Distribution requests at any time, since approval takes a while.

## Step 3: core logic
1. Nothing new on screen. Core logic only: BlockingEngine, schedule, limit and strict-mode rules (47 unit tests, `swift test`).
2. Optional: run `cd Packages/StillBitKit && swift test` on the Mac.
3. Note: one DeviceActivity per schedule (repeating daily, weekdays filtered in code), at most 16 schedules + limits combined.
