# Pesata

**English** | [Italiano](README.it.md)

Unofficial iPhone app (iOS 18+) that receives weighings from Laica/YoHealth Bluetooth scales and saves them to Apple
Health automatically. Free, open source, no account, no ads, no server. Available in English and Italian.

> **Hobby project, 100% vibe coded.** All the code was written by an AI (Claude Opus 5.6). It works with the scale it was
> tested on, a Laica PS7003, but it has had no professional review. Use it at your own risk, with no warranty: see
> [Disclaimer](#disclaimer).

## Have a different scale? Try it
So far it has only been tested with a **Laica PS7003**. Other scales that broadcast under the Bluetooth name `YoHealth` might
work too, even if sold under another brand. Tell us how yours does, even if it works:
1. In Pesata open **Profile › Scale diagnostics › Record a log for a report** and weigh yourself.
2. Review the log: it contains your weight and the names of nearby Bluetooth devices.
3. [Open a report](../../issues/new/choose) with brand, model and log. Reports are public.

If you do not want to publish your weight, record the log while weighing an object.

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
- Health receives weight, BMI, body fat and lean mass. Water, muscle, bone, visceral fat and body age have no matching type.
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
- The software is provided "as is", without warranty and without liability of the authors, to the extent permitted by law:
  see [LICENSE](LICENSE).
- **Independent project, not affiliated with, sponsored or endorsed by Laica S.p.A. or YoHealth.** The names belong to their
  respective owners and are used only to indicate compatibility. This repository contains no logos, images, software or
  firmware from those companies. If you own rights and see a problem, please open an issue.

## License
Copyright (C) 2026 Konron84. Free software under the [GNU GPL v3](LICENSE) or later: you may use, modify and redistribute it,
but anyone who redistributes it, modified or not, must keep the copyright notice, provide the source code and use the same
license. Third-party parts remain under their MIT license: see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Credits
App made entirely with Claude Opus 5.6 (Anthropic), using Claude Code.

Protocol and formulas: https://github.com/piggei/laica-ps7002-ble-research (MIT, see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)). Other reference: https://github.com/giazack/Laica-BLE-Scale
