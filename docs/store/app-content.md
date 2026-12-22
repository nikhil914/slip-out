# App content answers

Answers for the App content page in Play Console, checked against the code of 1.2.1. The order in the console may differ. Check them again before shipping ads, analytics, accounts, purchases or anything online.

## Privacy policy

https://nikhil914.github.io/slip-out/privacy/

The page is served from the public repo `nikhil914/nikhil914.github.io`. The game links to it from Settings > Privacy policy.

## Ads

**No**, the app does not contain ads. There is no ad SDK or other third-party SDK in the project.

## Sign-in details (app access)

**All functionality is available without special access.** There is no login. Later levels and looks open by playing.

## Content rating (IARC questionnaire)

- Email for the certificate: your contact email
- Category: Game

| Question | Answer | Basis |
| --- | --- | --- |
| Violence | No | Wooden blocks slide off a tray. A blocked block bumps and squints. |
| Fear or horror | No | |
| Sexual content or nudity | No | |
| Bad language | No | Every text is in `kit/strings.gd`. |
| Alcohol, tobacco or drugs | No | |
| Gambling, real or simulated | No | Looks and trophies come from fixed goals. Nothing is won by chance. |
| Buying digital goods | No | There is nothing to buy and no billing library. |
| Users interact or share content | No | Single player, no chat. Copy result only puts a short text on the clipboard. |
| Shares location | No | No location permission. |

The questionnaire works out the rating. The lowest one, such as PEGI 3 or ESRB Everyone, is likely, but that is a guess.

## Target audience and content

Suggested age groups: **13-15, 16-17 and 18 and over**.

This one is your call. The blocks have cartoon eyes and bright colours, and one is the app icon, so the art could look aimed at children. Google can reject a 13+ app when its listing does, and names "youthful animation" as an example ([source](https://support.google.com/googleplay/android-developer/answer/9867159)). If that happens, first swap the icon and feature graphic for ones without eyes. In favour of 13 and over: the game is a logic puzzle, and neither the store text nor the game speaks to children. If the form asks whether the listing could unintentionally appeal to children, "Yes" is the cautious answer.

Adding any group under 13 brings in the Families policy. The game has no ads, tracking or data collection, but the extra review isn't worth taking on for a first release.

## Data safety

- Does your app collect or share any of the required user data types? **No**. Data that stays on the device does not count as collected ([source](https://support.google.com/googleplay/android-developer/answer/10787469)).

Basis:

- The exported app asks for one permission, `VIBRATE`. There is no internet permission.
- Progress and settings are written only to `user://save.json` in the app's own storage (`kit/save.gd`). Android backup is off (`allowBackup` is false).
- The daily tray and goals read the phone's date on the device and send nothing.
- Copy result writes to the clipboard when the player taps it. The game never reads the clipboard.
- Settings > Privacy policy opens the page in the phone's browser. The game passes no data along.

The form must be filled in even though nothing is collected.

## Advertising ID

**No.** The app does not use it: no ad or analytics SDK, and no `AD_ID` permission.

## Government apps, financial features, health, news

**No** or **none** to all four.
