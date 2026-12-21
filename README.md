# Baly Groceries Tracker

[![License](https://img.shields.io/badge/license-AGPL%20v3-4CAF50.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)](android/)
[![Flutter](https://img.shields.io/badge/flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![State](https://img.shields.io/badge/state-Riverpod-00599C)](https://riverpod.dev)
[![Database](https://img.shields.io/badge/database-SQLite-003B57?logo=sqlite&logoColor=white)](https://www.sqlite.org)
![100% Local First](https://img.shields.io/badge/privacy-100%25%20Local--First-2E7D32?logo=shield&logoColor=white)
![No Ads](https://img.shields.io/badge/ads-Free%20%26%20No%20Ads-FF9800)
[![Languages](https://img.shields.io/badge/languages-Arabic%20%7C%20English-7952B3)](lib/l10n/)

A free, open-source app that frees your mind from constantly worrying about essential household needs.

At a quick glance, you can see how much you have left of eggs, flour, rice, and other daily essentials — so you always know what's about to run out and what's still in stock.

Stay organized and enjoy peace of mind by tracking your groceries and receiving alerts before essential items run out.

The app helps you prioritize what truly needs to be bought, making it easier to spend your budget on necessities first rather than on impulse purchases.

This reduces waste, lowers the risk of financial strain caused by poor planning, and gives you greater peace of mind in your daily life.

Perfect for families and anyone seeking a better, more organized life.

## Fork source release

Version 1.2.0 combines storage locations and depletion forecasts, scheduled
backups, nutrition profiles, and JSON backup/restore. Get the tagged source
from [the fork’s releases](https://github.com/amanfucci/baly_groceries_tracker/releases).
The fork’s release contains source archives. See the [trademark policy](TRADEMARK.md)
for the requirements that apply to distributing a modified Android build.

## Original app downloads

The download links below are for the upstream app.

<div align="center">
  <a href="https://baly-groceries-tracker.en.uptodown.com/android">
    <img src="https://stc.utdstc.com/img/mediakit/download-gio-big.png" alt="Get it on Uptodown" height="49">
  </a><br><br>
  <a href="https://f-droid.org/en/packages/com.baly_groceries_tracker.app/">
    <img src="https://fdroid.gitlab.io/artwork/badge/get-it-on.png" alt="Get it on F-Droid" height="70">
  </a><br><br>
  <a href="https://github.com/rw-account/baly_groceries_tracker/releases/latest">
    <img src="https://raw.githubusercontent.com/Kunzisoft/Github-badge/main/get-it-on-github.png" alt="Get it on GitHub" height="70">
  </a>
</div>

## Key Features

### Expiry Screen

Displays all items that are about to run out, sorted by priority, with clear visual indicators — so you instantly know what needs to be bought first.

Frees you from constant worry and the recurring question: "Is something essential about to run out right now?"

### Smart Alerts

The app sends a notification when any household supply is close to running out, giving you enough time to plan your purchase before it runs out.

You can also manage notifications and disable them for any item as you wish, and choose your preferred time for notifications to arrive.

### Storage Locations and Depletion Forecasts

Assign items to a location to group them on Home. Record the measured stock and daily usage to estimate when each item will run out. The app can infer daily usage from stock measured before a refill. [Location and depletion guide](LOCATION_AND_DEPLETION.md)

### Built-in Shopping List

No need to write your shopping list elsewhere. The app provides a shopping list where you can add items that are about to run out, along with anything else you don't track within the app.

So you buy only what you need and avoid unnecessary impulse purchases — with the option to easily share the list via WhatsApp with anyone who can do the shopping for you.

### Inventory Sharing

Want to let a family member know what's in the house?

No need to explain the state of your supplies manually. You can generate a summary showing all available items and how much is left of each, and easily share it via WhatsApp.

### Change History

Don't worry if you make a mistake updating an item's data or doubt a value you entered previously.

The app lets you review the change history to see what was modified and when, with the ability to easily revert to any previous state.

### Complete Privacy

All your data is stored locally on your device, and the app works fully offline, with the ability to create backups and restore them whenever needed.

### Nutrition Profiles and Intake Estimates

- Enter calories, fat, carbohydrates and protein per tracked unit in an item’s **Nutrition profile**. For example, if one stock unit is a 100 g portion, enter the values for 100 g. Use the same unit for stock quantity and daily usage.
- **Nutrients** shows estimated consumption over time. Scroll the chart and tap a point for kcal and grams. Day, week and month views show period totals. The line uses the entered calories, and the stacked bands show each macronutrient’s share of the energy attributable to the three macros. The conversion uses 4 kcal/g for protein and carbohydrates and 9 kcal/g for fat. [FAO energy conversion factors](https://www.fao.org/4/y5022e/y5022e04.htm)
- **Macros** shows the average grams per calendar day and each item’s percentage of the selected macro for a day, week or month. Weeks start on Monday. The current period includes days through today.
- The model uses a constant daily usage rate between stock measurements and stops when the estimated stock runs out. For a completed interval, it uses the next refill’s recorded rate when available. It uses the rate on the last stock measurement for the current interval. Older measurements can use the item’s latest nutrition profile when the saved history predates profiles. The estimates reflect tracked household stock usage.

### Automatic Daily Backups

1. Open **Settings → Backup & Restore** and turn on **Automatic daily backup**.
2. Choose a writable destination in the Android folder picker. The app saves each daily `.json` snapshot in a **Baly Groceries Tracker Backups** subfolder.
3. Use **Maximum backups to keep** to change the default of **7**. After a successful save, the app removes the oldest automatic backups above the limit in that subfolder. Older automatic `.db` files count toward the same limit.

Android may delay a scheduled backup. Choose the folder again if you move it or revoke the app's access. To restore a snapshot, choose **Restore Backup** in the same settings section and select a `.json` backup or a legacy SQLite `.db` file. Manual and automatic JSON backups include nutrition profiles, stock history, shopping items and the usual backed-up preferences. Older backups restore with empty profiles until you add values.

### No Ads

The app is completely free of ads, so you can use it without any annoyance or distraction.

### Supports Arabic and English

The app supports both Arabic and English.

## Screenshots

<div align="center">
  <table>
    <tr>
      <td align="center"><b>Home Screen</b></td>
      <td align="center"><b>Expiry Screen</b></td>
    </tr>
    <tr>
      <td align="center">
        <img src="assets/screenshots/en/en_not_1080x1920/home_en.png" alt="English home screen" width="260">
      </td>
      <td align="center">
        <img src="assets/screenshots/en/en_not_1080x1920/expiry_en.png" alt="English expiry screen" width="260">
      </td>
    </tr>
    <tr>
      <td align="center"><b>Shopping List</b></td>
      <td align="center"><b>Edit Item</b></td>
    </tr>
    <tr>
      <td align="center">
        <img src="assets/screenshots/en/en_not_1080x1920/shopping_list_en.png" alt="English shopping list screen" width="260">
      </td>
      <td align="center">
        <img src="assets/screenshots/en/en_not_1080x1920/edit_item_en.png" alt="English edit item screen" width="260">
      </td>
    </tr>
    <tr>
      <td align="center"><b>Share Item Details</b></td>
      <td align="center"><b>Share Shopping List</b></td>
    </tr>
    <tr>
      <td align="center">
        <img src="assets/screenshots/en/share_item_details_en.png" alt="English share item details screen" width="260">
      </td>
      <td align="center">
        <img src="assets/screenshots/en/share_shopping_list_en.png" alt="English share shopping list screen" width="260">
      </td>
    </tr>
  </table>
</div>

## Building from Source

### Prerequisites

- **Flutter SDK:** `>= 3.44.8` (Stable Channel)

- **Dart SDK:** `>= 3.12.0`

- **Android SDK**

- **Java Development Kit (JDK):** `17` or later

- **Git**

---

### 1. Set Up the Project

Clone the repository and download the project dependencies:

```bash
git clone https://github.com/rw-account/baly_groceries_tracker.git
cd baly_groceries_tracker
flutter pub get
```

---

### 2. Choose a Build Method

Choose **one** of the following build methods based on your needs.

---

#### Standard Release Build

Suitable for building and testing the app in **Release** mode.

This method does not require any signing keys or secret configuration files. Simply run:

```bash
flutter build apk --release
```

**Output file:**

```text
build/app/outputs/flutter-apk/app-release.apk
```

---

#### Signed Release Build

Suitable for creating an official release signed with your own **Keystore (.jks)**, whether you plan to publish it on an app store or distribute it yourself.

1. Copy the signing configuration template:

```bash
cp android/key.properties.example android/key.properties
```

2. Open `android/key.properties`, then enter the path to your **Keystore (.jks)** file along with its passwords.

3. Build the app:

```bash
flutter build apk --release
```

**Output file:**

```text
build/app/outputs/flutter-apk/app-release.apk
```

---

## Contributing

Contributions are welcome! If you are looking for ideas or planned features to work on, feel free to check out [TODO.md](TODO.md).

To help keep the review process smooth, please keep pull requests focused and include a clear description of the changes.

### Before submitting a pull request

- Run `flutter analyze` and ensure it reports no errors or warnings.

- Regenerate localization and other generated files if you updated their source files:

  ```bash
  dart run build_runner build
  ```

- Keep each pull request focused on a single feature or fix. Avoid combining unrelated changes into the same pull request.

---

## License & Trademark

This modified downstream source is licensed under the [GNU Affero General Public License, version 3](LICENSE) (AGPL-3.0-only) as of 2026-12-21. The inherited upstream source remains available under its original [MIT license and copyright notice](licenses/MIT.txt). The bundled Tajawal fonts retain their separate [SIL Open Font License 1.1](fonts/Tajawal/OFL.txt) terms.

The downstream AGPL grant covers code. Use of the original Baly application name, logo, icon, and other branding assets is governed by the [upstream trademark policy](TRADEMARK.md).
