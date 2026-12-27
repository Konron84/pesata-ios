# Pesata

**English** | [Italiano](README.it.md)

Unofficial iPhone app (iOS 18+) that receives weighings from Laica/YoHealth Bluetooth scales and saves them to Apple
Health automatically. Free, open source, no account, no ads, no server. Available in English and Italian.

> **Hobby project, 100% vibe coded.** All the code was written by an AI (Claude Opus 5.6). It works with the scale it was
> tested on, a Laica PS7003, but it has had no professional review. Use it at your own risk, with no warranty: see
> [Disclaimer](#disclaimer).

## Why it exists
I own a Laica PS7003. The official app was not for me and, in the version I used (December 2026), I found no Apple Health sync.
So I made Pesata for my own use, and I share it for free in case it helps others. This is personal experience and taste, not
a judgement on the quality of Laica's products or services.

## We need your help
Pesata has only really been tested with **one Laica PS7003 and an iPhone 13 on iOS 27**. Other screen sizes have only been checked
in the simulator. We want to hear about **both successes and failures**:
- **other scales**: for example Laica PS7002, PS7004 and PS7020, or any scale that shows up as `YoHealth` over Bluetooth, even
  under another brand. They might work, but we do not know;
- **other iPhones and iOS versions**, from iOS 18 on;
- **suggestions** about features, design and translations.

[**Open a report**](../../issues/new/choose): scale model, iPhone, iOS and how it went are enough.
You can also start from the app, in **Profile › Write on GitHub**: it opens the form already filled in. A free GitHub account is
required.

### How to send a log
Mostly useful if the scale is not detected or the values are wrong:
1. In Pesata open **Profile › Scale diagnostics › Record a log for a report** and weigh yourself.
2. Review the log: it contains your weight and the names of nearby Bluetooth devices. Remove anything you do not want to show.
3. Paste it into the report. **Reports are public.**

If you do not want to publish your weight, record the log while weighing an object. Do not attach apps, firmware, manuals or
other material from Laica or other manufacturers: the log is enough.

## Structure
- `App/`: interface, Bluetooth, Apple Health
- `ScaleCore/`: packet decoding, calculations and weighing logic. Tests: `cd ScaleCore && swift test`

Code comments are in Italian.

## Installation
**With Xcode (recommended)**
1. Create `Local.xcconfig` next to `Config.xcconfig` with one line: `DEVELOPMENT_TEAM = YOUR_TEAM_ID`.
2. Open `Pesata.xcodeproj`, connect your iPhone and press Run.

**With the IPA**
The file in [Releases](../../releases) is not signed by a developer, so iOS will not install it directly. You need to sign
it with your own Apple ID using a tool such as AltStore or SideStore. **This route has not been tested**, and Apple Health
sync may not work if the tool drops the HealthKit permission.

With a free Apple ID the app expires after 7 days and has to be renewed.

## Backup
In Profile you choose a folder, usually in iCloud Drive: Pesata saves `Pesata backup.json` there after every weighing. After
reinstalling, choose the same folder again to get your history back. The file is not encrypted. It is a backup, not a sync:
do not use the same folder with two iPhones.

## Limitations
- The app must be open while you weigh yourself: iOS does not deliver this kind of broadcast in the background.
- Apple Health receives weight, BMI, body fat and lean mass. Water, muscle, bone, visceral fat and body age have no matching type.
  Basal metabolism stays in the app because it would add to the resting energy already recorded by iPhone and Apple Watch.
- Tested with a Laica PS7003; the protocol and formulas were documented by their authors on the PS7002.
- One profile only; a weight more than 5 kg away from the previous one asks for confirmation. Kilograms only.

## Privacy
Pesata does not send data to anyone. Weighings stay on your iPhone, in Apple Health and in the backup folder, if you turn
them on. The log is shared only if you share it.

## Disclaimer
- **Not a medical device.** Do not use it for diagnosis, treatment or health decisions: ask a doctor.
- Body composition is an estimate. People with a pacemaker or other implanted devices must not use impedance measurement;
  always follow the scale's manual.
- **No warranty.** The software is provided "as is". To the extent permitted by law, the authors are not liable for damage,
  data loss, wrong values, malfunctions or any other consequence of its use: see [LICENSE](LICENSE).

### Relationship with Laica and YoHealth
- **Independent, non-commercial project, not affiliated with, sponsored or endorsed by Laica S.p.A. or YoHealth.** This is not
  an official app. Please do not contact Laica for support with Pesata: they have nothing to do with it.
- The names belong to their respective owners and are used only to indicate compatibility.
- The purpose is interoperability: reading the data your own scale broadcasts over Bluetooth. Pesata only receives, does not
  modify the scale and does not connect to Laica servers or accounts.
- This repository contains no logos, images, apps, code or firmware from those companies. The protocol and formulas come from
  independent research published under the MIT license: see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- Do you own rights and see a problem? [Open an issue](../../issues/new/choose): we will look at it in good faith and fix or
  remove whatever is needed.

## License
Copyright (C) 2026 Konron84. Free software under the [GNU GPL v3](LICENSE) or later: you may use, modify and redistribute it,
but anyone who redistributes it, modified or not, must keep the copyright notice, provide the source code and use the same
license. Third-party parts remain under their MIT license: see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Credits
Pesata started from these two projects and would not exist without them. Thanks to their authors:
- [**piggei/laica-ps7002-ble-research**](https://github.com/piggei/laica-ps7002-ble-research): documentation of the Bluetooth
  protocol and the body composition formulas used by Pesata (MIT license, see
  [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
- [**giazack/Laica-BLE-Scale**](https://github.com/giazack/Laica-BLE-Scale): Home Assistant integration for the Laica PS7002L,
  consulted as a protocol reference. Pesata does not include its code.

Both projects are independent of Pesata: for problems with this app, write here, not to them.

App made entirely with Claude Opus 5.6 (Anthropic), using Claude Code.
