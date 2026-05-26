# Adventure Atlas

Adventure Atlas is a polished SwiftUI micro-adventure app that turns the user’s current location into nearby activity ideas. It combines MapKit search, Core Location, custom map annotations, filtering, dark mode, completion tracking, and an animated GPS-style launch experience.

The app is designed for quick local discovery: open it, allow location access, refresh nearby results, and choose a short adventure around parks, trails, cafes, museums, landmarks, or city spots.

## Preview

### App In Use

![Adventure Atlas running on iPhone Simulator](Docs/Media/app-working.png)

### Launch Animation

![Adventure Atlas startup animation](Docs/Media/startup-animation.gif)

### Appearance

| Light Mode | Dark Mode |
| --- | --- |
| ![Adventure Atlas light mode screenshot](Docs/Media/app-preview-light.png) | ![Adventure Atlas dark mode screenshot](Docs/Media/app-preview-dark.png) |

### Light Theme

![Adventure Atlas light theme screenshot](Docs/Media/app-working-light.png)

## Highlights

| Area | Details |
| --- | --- |
| Location discovery | Fetches the user’s current location and searches nearby real-world places. |
| Global recommendations | Uses MapKit local search, so suggestions work around the user instead of one fixed city. |
| Interactive map | Shows custom category markers, user location, map controls, and focused camera movement. |
| Adventure cards | Displays distance, duration, rating, category, effort, and completion status. |
| Filtering | Supports category filters, effort filters, completed-only mode, and text search. |
| Launch experience | Includes a fast GPS jump animation before entering the main map UI. |
| Appearance | Supports light, dark, and system theme selection. |

## Tech Stack

- Swift
- SwiftUI
- MapKit
- Core Location
- Xcode asset catalogs

## Requirements

- Xcode 16 or newer
- iOS Simulator or a physical Apple device
- Location Services enabled
- Internet access for MapKit search results

## Setup

Open the project in Xcode:

```text
MeetXcode.xcodeproj
```

Before running, add the location privacy description to the app target:

1. Select the `MeetXcode` target.
2. Open `Info`.
3. Add this key:

   `Privacy - Location When In Use Usage Description`

4. Set the value to:

   `MeetXcode uses your location to center the map and show nearby micro adventures.`

This key is required for the system location permission prompt.

## Run

1. Select an iPhone Simulator or connected device.
2. Press `Cmd + R`.
3. Allow location access when prompted.
4. Tap the refresh button to fetch nearby micro adventures.
5. Select a map marker or recommendation card to view details.

## Simulator Testing

For reliable location testing in Simulator:

1. Run the app.
2. In Simulator, open `Features` -> `Location`.
3. Choose a preset city or use `Custom Location`.
4. Return to Adventure Atlas and tap refresh.

If the app shows a location warning, confirm the privacy key is present in the target Info settings and that Simulator has a selected location.

## Project Structure

```text
MeetXcode/
  README.md
  Docs/
    Media/
      app-working.png
      app-preview-light.png
      app-preview-dark.png
      startup-animation.gif
  MeetXcode/
    Assets.xcassets/
    ContentView.swift
    MeetXcodeApp.swift
```

## Implementation Notes

- `ContentView.swift` contains the app UI, location manager, MapKit search service, launch animation, map annotations, cards, and detail sheet.
- The app ships with sample adventure data as a fallback.
- Once location is available, nearby MapKit results replace the sample list with local recommendations.
- The app icon and preview assets are included in `Assets.xcassets`.

## License

MIT License

Copyright (c) 2026 Om Raj

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
