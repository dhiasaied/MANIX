# MANIX

**Hand over a task. Get it back finished.**

![Flutter](https://img.shields.io/badge/Flutter-3.27-6A1B4D) ![Dart](https://img.shields.io/badge/Dart-3.6-6A1B4D) ![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web-6A1B4D)

## Overview

MANIX is a Flutter application built around a single idea: you describe a task, watch it being worked through step by step, and receive a finished piece that you can open, edit and share. It produces slide decks, one-page websites, documents, spreadsheets, posters, small games and research briefs.

The concept and screen flow are inspired by the public presentation of the [Manus](https://manus.im) mobile app. The name, mark, palette, typography, wording, artwork and code of MANIX are original, and the project is not affiliated with Manus.

> **How the agent works in this version.** MANIX ships with an on-device agent made of deterministic rules, not a language model. It structures, calculates and lays out what you give it. It does not browse the web, and it never invents facts: places that only you can fill are marked "Add". A piece is composed immediately, and the visible steps are a timed presentation of that work. The `Agent` interface is the point where a hosted model can be connected later.

## Project Objectives

- Turn one sentence into a real, editable result instead of a wall of chat text.
- Keep the person in control: follow, annotate, stop, restart, revise and restore.
- Offer a proper editor for each kind of result, not a generic preview.
- Let people recolour the entire application while text always stays readable.
- Keep domain rules free of user-interface code, so they can be tested and replaced.

## Features

### Tasks

| Feature | Description |
| --- | --- |
| Composer | Free-text prompt, seven capability tags, example prompts and three depth levels |
| Attachments | Paste notes, an outline with `#` headings, or rows copied from a spreadsheet |
| Task thread | Each step appears as a knot tied on a thread that leads to the result |
| Live view | Shows the text and layout of the piece, with a slider to replay any moment |
| Notes while working | A message sent during a run changes the brief and the result |
| Revisions | Requests such as "add a slide about safety" or "sort by amount" start a new round |
| Versions | Earlier results stay in the thread and can be restored |
| Continuity | Progress follows the clock, so a task moves on while the app is closed |
| Schedules | Daily, weekday or weekly tasks. They start while the app is open; a missed run starts at the next opening |

### Results and editors

| Result | Editor | Export |
| --- | --- | --- |
| Slides | Edit, add, duplicate, reorder, three styles, full-screen presenting | HTML |
| Website | Phone and desktop views, section editing, source view | HTML |
| Docs and Research | Reading view, reorderable parts, three styles | Markdown |
| Sheet | Cell editing, formulas, sorting, totals, bar chart | CSV |
| Design | Layers that can be dragged, resized, turned, recoloured and reordered | SVG |
| Game | Playable collecting game with four worlds and adjustable rules | JSON |

All editors save instantly and support undo and redo.

Spreadsheet formulas support `+ - * /`, parentheses, cell references and `SUM`, `AVERAGE`, `MIN`, `MAX` and `COUNT`.

### Around the tasks

- **Templates:** twelve starting points whose previews are drawn from the actual result.
- **Files:** a gallery of all finished work, filterable by kind.
- **Colour studio:** colour wheel, brightness, hex input, six ready-made sets, a random set, shareable colour codes, and light, dark or automatic mode.
- **Connections:** nine destinations (Email, Gmail, Outlook, Google Calendar, WhatsApp, Telegram, Messages, X, Reddit). Each opens the service's own compose page with the text filled in.
- **Computer:** a small desktop inside the app with Files, Notes and Calculator, driven by a trackpad, mouse buttons, a scroll wheel and the phone keyboard. It does not control an external computer.
- **Usage:** counts of tasks and steps, calculated from local data.

## Technologies Used

| Technology | Version | Purpose |
| --- | --- | --- |
| [Flutter](https://flutter.dev) | 3.27 | User interface for Android, iOS and the web |
| [Dart](https://dart.dev) | 3.6 | Application language |
| [go_router](https://pub.dev/packages/go_router) | ^14.8.1 | Declarative navigation with persistent tabs |
| [provider](https://pub.dev/packages/provider) | ^6.1.2 | State management |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | ^2.3.3 | Local storage |
| [share_plus](https://pub.dev/packages/share_plus) | ^10.1.4 | Sharing exported files |
| [url_launcher](https://pub.dev/packages/url_launcher) | ^6.3.1 | Opening compose pages |
| flutter_test, flutter_lints | SDK, ^5.0.0 | Tests and static analysis |

The bundled typefaces are Familjen Grotesk and Onest (SIL Open Font License) and DejaVu Sans Mono. Their licence files are stored in `assets/fonts`.

## UI/UX Design

**The thread.** The mark is one line that ties a knot in the shape of an M and ends in a point. The same line draws itself on the welcome screen, runs while the agent is busy, and ties a knot for every completed step.

**Colour.** The default set, Mulberry, pairs a deep mulberry with a pistachio highlight on a cool, pale ground. The interface uses solid colours; gradients appear only in the colour picker, which has to show the full range.

| Role | Default | Used for |
| --- | --- | --- |
| Thread | `#6A1B4D` | Buttons, selections, the thread |
| Spark | `#CBE36A` | Knots and highlights |
| Ground | `#F3F1F4` | The tint behind every screen |

All remaining colours, including the seven capability tags, are derived from these three. Lightness is adjusted automatically so that text keeps a contrast of about 4.5:1.

**Typography.** Familjen Grotesk is used for titles, Onest for reading text, and DejaVu Sans Mono for source code.

**Motion.** Animation explains state: a step ties off, a deck changes page, tags fall into place on the first visit. When the system asks for reduced motion, decorative animation is removed.

**Accessibility.** Controls carry labels and tooltips, main actions are at least 44 px, and text scaling is supported up to 1.6 times.

## Project Architecture

MANIX is organised in layers. Domain code does not depend on widgets, and screens never contain business rules.

```mermaid
flowchart TD
    UI["features and widgets"] --> STATE["state: Workspace, ThemeController"]
    STATE --> AGENT["domain: Agent interface"]
    AGENT -. implemented by .-> LOCAL["data: OnDeviceAgent"]
    STATE --> MODELS["domain: Task, Work, Schedule"]
    STATE --> STORE["shared_preferences"]
    UI --> EXPORT["data: exporter, connections"]
```

| Decision | Reason |
| --- | --- |
| Progress is a function of the clock | Tasks survive restarts without a background process |
| `Work` is a sealed class | The compiler checks that every kind of result is drawn, edited and exported |
| `Agent` is an interface | The on-device agent can be replaced without changing a screen |
| Colours live in one `ThemeExtension` | A palette change crossfades through the whole application |
| Previews reuse the editors' widgets | A thumbnail always matches the real piece |

## Installation

### Requirements

- Flutter 3.27 or later, with Dart 3.6 or later
- Android Studio and an Android SDK for Android builds
- macOS with Xcode for iOS builds
- Python 3 (optional, for the local web preview script)

### Install the dependencies

From the project folder:

```bash
flutter pub get
```

Check the environment if needed:

```bash
flutter doctor
```

## Getting Started

Run on a connected device or emulator:

```bash
flutter run
```

Run in Chrome:

```bash
flutter run -d chrome
```

Create release builds:

```bash
flutter build apk --release
flutter build web --release
```

Serve the web build at `http://localhost:5380`:

```bash
python tool/serve_web.py
```

Check the code and run the tests:

```bash
flutter analyze
flutter test
```

### Prompts to try

```text
Create 5 slides on how tides work for my class
Make a budget for a camping trip: tent 320, food 140, fuel 90
Make a game about a diver collecting 12 pearls
Design a poster for Open Air Cinema: Friday 9 pm, bring a blanket
```

## Project Structure

```text
manix/
├── android/  ios/  web/      Platform projects
├── assets/fonts/             Bundled typefaces and their licences
├── docs/screenshots/         Images used in this document
├── lib/
│   ├── core/                 Palette derivation and theme
│   ├── domain/               Tasks, results, schedules, agent interface, game rules
│   ├── data/                 On-device agent, templates, formulas, exports, connections
│   ├── state/                Workspace and theme controllers
│   ├── widgets/              Shared components and result renderers
│   ├── features/             Screens
│   │   └── editors/          One editor per kind of result
│   ├── app.dart              Application root and providers
│   ├── router.dart           Routes
│   └── main.dart             Entry point
├── test/                     Rules, agent, user flows and layout tests
└── tool/                     Screen captures, icons, fonts and web preview
```

## Configuration

MANIX needs no environment variables, API keys or server.

| What | Where |
| --- | --- |
| Default palette and ready-made sets | `lib/core/palette.dart` |
| Templates and example prompts | `lib/data/templates.dart` |
| Section plans used for drafts | `lib/data/frameworks.dart` |
| Share destinations | `lib/data/connections.dart` |
| Agent implementation | `agent` parameter of `ManixApp` in `lib/app.dart` |
| Android application ID | `android/app/build.gradle` |

To connect a different agent, implement the `Agent` interface from `lib/domain/agent.dart` and pass it to the app. `MyAgent` below stands for your own class:

```dart
runApp(ManixApp(prefs: prefs, agent: MyAgent()));
```

Credentials for a hosted model belong on a server, not in the application.

The Android release build is currently signed with the debug key. Replace it with your own upload key before publishing.

## Screenshots & Preview

These images are rendered from the application by `tool/screens_test.dart`.

| Welcome | New task | Working |
| :---: | :---: | :---: |
| ![Welcome screen](docs/screenshots/welcome.png) | ![New task screen](docs/screenshots/home.png) | ![Task in progress](docs/screenshots/thread_live.png) |

| Live view | Finished task | Slides |
| :---: | :---: | :---: |
| ![Live view](docs/screenshots/live.png) | ![Finished task](docs/screenshots/thread_done.png) | ![Slide editor](docs/screenshots/deck.png) |

| Website | Sheet | Design |
| :---: | :---: | :---: |
| ![Website editor](docs/screenshots/site.png) | ![Spreadsheet editor](docs/screenshots/sheet.png) | ![Poster editor](docs/screenshots/poster.png) |

| Docs | Game | Templates |
| :---: | :---: | :---: |
| ![Document editor](docs/screenshots/doc.png) | ![Game editor](docs/screenshots/game.png) | ![Templates](docs/screenshots/templates.png) |

| Colours | Computer | Dark mode |
| :---: | :---: | :---: |
| ![Colour studio](docs/screenshots/colours.png) | ![Computer](docs/screenshots/computer.png) | ![Dark mode](docs/screenshots/dark_home.png) |

**Wide layout**

![Wide layout](docs/screenshots/wide_home.png)

## Video Presentation

No video presentation is included in the project at this time.

## Performance & Optimization

- The progress timer runs only while a task is working.
- Lists and galleries build their items on demand.
- The game and the colour wheel are isolated with repaint boundaries, and the game redraws its canvas without rebuilding the screen around it.
- Shapes, game artwork and the mark are drawn in code, so the only bundled assets are fonts.
- Release builds keep only the icons that are used.

## Responsive Design

| Width | Layout |
| --- | --- |
| Below 840 px | Bottom navigation and single-column pages |
| 840 px and above | Side navigation, wider galleries and a two-column colour studio |

Content keeps a readable maximum width on large screens. The layout tests open the app's screens on five configurations, from a 320 x 568 phone to a 1024 x 1366 tablet, including landscape and enlarged text, and fail on any overflow.

## Security

- No account, analytics or advertising code is included, and your tasks are never sent anywhere on their own.
- On the web, Flutter's default build downloads its rendering engine, and fallback fonts when needed, from Google servers.
- Tasks are stored on the device with `shared_preferences`. This storage is not encrypted, so it is not suitable for secrets.
- Work leaves the device only when it is shared. Compose links place the text in the address of the chosen service.
- User text is escaped in HTML and SVG exports.
- Unreadable saved data is set aside instead of being overwritten.
- "Erase everything" in Settings removes the stored workspace after confirmation.

## Future Improvements

- Connect a hosted language model through a secure server.
- Add system notifications and true background scheduling.
- Import files directly, in addition to pasted text.
- Add voice input.
- Export to PDF, PPTX and XLSX.
- Offer more interface languages.
- Move storage to an encrypted database.

## Author

Dhia Eddine Saied - Full Stack Developer and UI/UX Designer

* GitHub: [@dhiasaied](https://github.com/dhiasaied)
* LinkedIn: [saied-dhia](https://www.linkedin.com/in/saied-dhia)
* TikTok: [@devdhia](https://www.tiktok.com/@devdhia)

## License

© Dhia Eddine Saied — All Rights Reserved.
