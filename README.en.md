# AttentionBar

[日本語](README.md)

A Mac menu bar app that shows how much time is left until your next meeting or reminder. It picks the one thing that needs your attention from Calendar and Reminders, shows it in the menu bar, and lists what comes next when you click it.

<img src="docs/images/menu-bar-popup-ja.png" width="308" alt="The menu bar shows a meeting with 28 minutes left. Below it, the popup shows the current item (a weekly meeting from 10:20 to 11:05, followed by a 1on1 at 11:05) and the upcoming items: a 1on1, a reminder to submit expenses, and a document review">

<sub>Example with fictional events, shown in the Japanese UI. The app switches to English when your Mac is set to a language other than Japanese.</sub>

- macOS 13 or later, free (MIT License)
- No network access. Calendar and Reminders are read only on your Mac ([Privacy Policy](PRIVACY.md))
- English and Japanese, following your macOS language setting

## Features

- **Time left, always in the menu bar**: shows `📅 Next in 12m`, or `📅 Weekly sync… 27m left` during a meeting. If another meeting starts right after, the popup tells you
- **Join meetings in one click**: opens Zoom, Google Meet, Microsoft Teams, Webex, Slack huddle links and more. Events without a link open in Calendar
- **Never miss the start**: notifies you 5 minutes before (configurable), and at the start time (or 30 seconds to 2 minutes early) shows a panel on top of other windows or a full-screen alert
- **Handle reminders on the spot**: mark them as done or snooze them (in 1 hour, this evening, or tomorrow morning). Hide events you don't need to see

## Installation

1. Download `AttentionBar-<version>.zip` from [Releases](https://github.com/otaku1123/attention-bar/releases/latest) and double-click it to unzip
2. Move `AttentionBar.app` to your Applications folder and open it
3. Allow access to Calendars and Reminders

The app is notarized by Apple, so it opens without warnings.

## Usage

- Click 📅 in the menu bar to see what's next and what comes after
  - **Open**: opens the meeting link, or the event in Calendar
  - **Hide**: stops showing that event in the menu bar and the list
  - For reminders, use **Mark as Done** and **Later** (snooze)
- Open **Settings…** in the popup to change:
  - What the menu bar shows (title and time, time only, or icon only)
  - Which calendars to show and how far ahead to look
  - When to notify before an event, and how to alert you at the start time (panel, full screen, or off)
  - Launch at Login (move the app to the Applications folder first)

If the menu bar item is not visible, the menu bar is out of space and macOS is hiding it. Hold ⌘ and drag the item to the right, near the clock.

## Feedback

Please report bugs and requests in [Issues](https://github.com/otaku1123/attention-bar/issues).

## For developers

Build, test, and release procedures are in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) (Japanese).

## License

[MIT License](LICENSE)
