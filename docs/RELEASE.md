# Releasing StillBit 1.0

The steps in order. **Step 1 blocks everything else:** without the Family Controls (Distribution) entitlement, Apple refuses the upload (TestFlight included).

## 1. Family Controls (Distribution) entitlement

One request for the whole team: open the form, read the terms, click **Get Entitlement**, then turn the capability on for the 5 App IDs once Apple grants it. Details: [README › Requesting the Family Controls (Distribution) entitlement](../README.md#requesting-the-family-controls-distribution-entitlement). You can do steps 2 to 5 while you wait.

## 2. Business setup (App Store Connect › Business)

- Sign the **Paid Applications Agreement**, and fill in banking and tax details (Canadian tax forms). Apple can't sell an in-app purchase until this is active.
- Join the **App Store Small Business Program**, so Apple takes 15% instead of 30%: <https://developer.apple.com/app-store/small-business-program/>.

## 3. Web pages (yourwebsquad.com)

App Store Connect requires a privacy policy URL and a support URL. The app also links to the apps page. Every page lives under `/{locale}/apps/`, in English (`en`) and French (`fr`).

| Page | English | French | Content |
|---|---|---|---|
| StillBit (support) | `https://yourwebsquad.com/en/apps/stillbit/` | `https://yourwebsquad.com/fr/apps/stillbit/` | A short page about the app with the contact email, hello@yourwebsquad.com. You can link the in-app user guide topics. |
| Privacy policy (all our apps) | `https://yourwebsquad.com/en/apps/privacy/` | `https://yourwebsquad.com/fr/apps/confidentialite/` | [PRIVACY.md](PRIVACY.md): one page for StillBit and Sleepknoiz, in both languages. |
| Apps | `https://yourwebsquad.com/en/apps/` | `https://yourwebsquad.com/fr/apps/` | Linked from the unlock screen ("Our other apps"), in the app's language. It must exist before release. |

In App Store Connect, the privacy policy URL (*App Information*) and the support URL (*version page*) are set per language: give the English URLs in English (U.S.) and the French ones in each French localization.

## 4. App record (App Store Connect › Apps › +)

- Platform iOS, name **StillBit: Screen Time Blocker**, primary language English (U.S.), bundle ID `com.yourwebsquad.stillbit`, SKU `stillbit`.
- Add the **French (Canada)** localization, and **French (France)** too if you want to sell in France. The texts below work for both.
- **Category:** Productivity. Secondary: Health & Fitness.
- **Price:** Free. **Availability:** every country except **China mainland**. China requires an ICP filing number, which needs a local company or partner; Hong Kong, Macau and Taiwan are fine.
- **Age rating:** answer "None" everywhere. Result: 4+.
- **App Privacy:** "Data Not Collected".
- **In-app purchases:** create the two products listed in [README › App Store notes](../README.md#app-store-notes). For each one, add an English and a French display name, a short description and a review screenshot of the unlock screen.
- **Family Sharing:** turn it on for the unlock only.

## 5. Screenshots

Only iPhone screenshots are required, because the app is iPhone only. Take 4 to 6 at **6.9"** (1320 × 2868, an iPhone 16/17 Pro Max), in English and in French:

1. Today with a photo and the Focus card ("Calm focus, one tap away").
2. A running focus session (the ring).
3. Rules with a schedule and a daily limit.
4. The blocking screen.
5. Stats for the week.
6. The unlock screen, or the widget on the Home Screen.

In the Simulator, ⌘S saves a screenshot. Shields, stats and the app picker only work on a real iPhone, so take those on the device. Put the test lists on screen before you capture.

## 6. Upload

1. Raise the build number when needed: `CURRENT_PROJECT_VERSION` in `project.yml`, then `xcodegen generate`.
2. In Xcode: select **Any iOS Device**, then *Product › Archive*. The scheme archives in Release. The local `StillBit.storekit` file isn't in the build: real purchases come from App Store Connect.
3. In the Organizer: *Distribute App › App Store Connect › Upload*. Automatic signing creates the distribution profiles with Family Controls (Distribution) once step 1 is approved.
4. Test the build on TestFlight first, including a sandbox purchase of the trial and the unlock.
5. Attach the build to version 1.0, attach both in-app purchases to the version, and submit for review.

## App Store texts

### English (U.S.)

**Name** (29/30): StillBit: Screen Time Blocker

**Subtitle** (30/30): Block apps. Take back your day

**Promotional text** (166/170):
Block distracting apps with focus sessions, schedules and daily limits. Try everything free for 7 days, then unlock it once. No subscription, no account, no tracking.

**Keywords** (97/100):
`focus,distraction,detox,productivity,limit,social media,timer,study,habits,phone,dopamine,offline`

**Description:**

StillBit helps you put your phone down and get back to what matters. Pick the apps and websites that pull you in, then block them when you need to focus.

FOCUS NOW
Start a focus session in one tap. Your lists are blocked until the timer ends, even if you close StillBit.

SCHEDULES
Block social media during work hours, games in the evening, everything at night. Schedules start and stop by themselves.

DAILY LIMITS
Give a list a daily budget, like 30 minutes of social media. Once it's used up, the apps are blocked until midnight.

STRICT MODE
For the days when willpower isn't enough: no ending sessions early, no turning off a block while it runs.

A CALM BLOCKING SCREEN
Open a blocked app and StillBit shows a quiet screen instead, with when the block ends.

YOUR DAY AT A GLANCE
See your screen time today and over the week, with a widget on your Home Screen.

PRIVATE BY DESIGN
No account. No ads. No analytics. No tracking. Everything stays on your iPhone. StillBit uses Apple's Screen Time, and the apps you pick are stored as private tokens that even StillBit can't read.

FREE TO TRY, PAID ONCE
One list and focus sessions are free forever. Try the full version free for 7 days, then unlock it with a single purchase. No subscription. Shared with your family through Family Sharing.

Made by Your Web Squad, a small studio in Canada.

**What's new:** First release.

### French (Canada and France)

**Name** (26/30): StillBit : bloqueur d'apps

**Subtitle** (29/30): Bloquez les apps, vivez mieux

**Promotional text** (165/170):
Bloquez les apps qui vous distraient avec des sessions focus, des horaires et des limites. Essai gratuit de 7 jours, puis achat unique. Sans abonnement, sans compte.

**Keywords** (98/100):
`focus,temps d'écran,distraction,détox,productivité,limite,réseaux sociaux,minuteur,habitude,mobile`

**Description:**

StillBit vous aide à poser votre téléphone et à revenir à l'essentiel. Choisissez les apps et les sites qui vous happent, puis bloquez-les quand vous avez besoin de vous concentrer.

FOCUS MAINTENANT
Lancez une session focus d'un geste. Vos listes restent bloquées jusqu'à la fin du minuteur, même si vous fermez StillBit.

HORAIRES
Bloquez les réseaux sociaux pendant le travail, les jeux le soir, tout la nuit. Les horaires commencent et finissent tout seuls.

LIMITES QUOTIDIENNES
Donnez à une liste un temps par jour, par exemple 30 minutes de réseaux sociaux. Une fois ce temps écoulé, les apps sont bloquées jusqu'à minuit.

MODE STRICT
Pour les jours où la volonté ne suffit pas : impossible de terminer une session plus tôt ou de désactiver un blocage en cours.

UN ÉCRAN DE BLOCAGE APAISANT
Ouvrez une app bloquée : StillBit affiche à la place un écran calme, avec l'heure de fin du blocage.

VOTRE JOURNÉE D'UN COUP D'ŒIL
Voyez votre temps d'écran du jour et de la semaine, avec un widget sur l'écran d'accueil.

PRIVÉ PAR CONCEPTION
Pas de compte. Pas de pub. Pas de statistiques d'usage. Pas de pistage. Tout reste sur votre iPhone. StillBit utilise Temps d'écran d'Apple, et les apps choisies sont enregistrées sous forme de jetons privés que même StillBit ne peut pas lire.

GRATUIT À L'ESSAI, PAYÉ UNE FOIS
Une liste et les sessions focus sont gratuites pour toujours. Essayez la version complète gratuitement pendant 7 jours, puis débloquez-la en un seul achat. Sans abonnement. Partagé avec votre famille grâce au Partage familial.

Créé par Your Web Squad, un petit studio au Canada.

**Nouveautés :** Première version.

## Notes for App Review

Paste into *App Review Information › Notes*:

> StillBit is a personal Screen Time blocker. It uses FamilyControls with individual authorization (`AuthorizationCenter.requestAuthorization(for: .individual)`), ManagedSettings to apply shields, DeviceActivity to start and stop schedules and daily limits, and a DeviceActivityReport extension for statistics. No data leaves the device. There is no account, no server, no analytics and no advertising.
>
> How to test:
> 1. Open the app, go through the onboarding screens and allow Screen Time access (Face ID or passcode). The last screen (widget tracking) is optional: tap "Skip for now".
> 2. In Lists, create a list and pick one or more apps (for example Safari).
> 3. In Today, start a 15-minute focus session, then open the blocked app: StillBit's blocking screen appears.
> 4. Purchases: in the Settings tab, tap the "Try the full version" card at the top. "Try everything free for 7 days" buys the free non-consumable "7-Day Trial", which starts the trial (Guideline 3.1.1). "Unlock for …" buys "StillBit for life", the one-time unlock. "Restore purchase" is on the same screen.
>
> The free version includes one list and focus sessions. Schedules, daily limits, strict mode and the widget's daily total need the trial or the unlock.

No demo account is needed.
