<p align="center">
  <img src=".github/images/icon.png" width="144" alt="Spyfy's icon: a spy hat over three connected screens that look like a face">
</p>

<h1 align="center">Spyfy</h1>

<p align="center">
  <b>A live map of every screen your iOS app shows, and a check for screens that never really left.</b>
</p>

<p align="center">
  <a href="https://github.com/BachoOnn/spyfy/actions/workflows/tests.yml"><img alt="Tests" src="https://github.com/BachoOnn/spyfy/actions/workflows/tests.yml/badge.svg"></a>
  <img alt="Platform" src="https://img.shields.io/badge/platform-iOS%2016%2B-lightgrey">
  <img alt="Swift" src="https://img.shields.io/badge/swift-5.9%2B-orange">
  <a href="https://github.com/BachoOnn/spyfy/blob/main/LICENSE"><img alt="License" src="https://img.shields.io/badge/license-Apache%202.0-blue"></a>
</p>

<p align="center">
  <img src=".github/images/spyfy.gif" width="320" alt="Moving around a shop app, then opening Spyfy's map: a screen that didn't close is marked red, tapping it shows what to check, and the Shop tab shows every screen that was opened in it">
</p>

<p align="center">
  <a href="https://github.com/BachoOnn/snitch">Snitch</a> tells you what your app sent. Spyfy shows you where it went.
</p>

## What it is

Spyfy is an in-app debugging tool for iOS, made for anyone still learning how navigation works. It watches every screen your app shows and how it got there, in SwiftUI and UIKit, without changes to your screens.

## Screenshots

<table>
  <tr>
    <td align="center" valign="top" width="25%">
      <img src=".github/images/map.png" alt="The map of the Shop tab: five screens joined by lines for pushed, sheet and full screen"><br>
      <b>The map</b><br>
      <sub>Every screen you opened in a tab, and how</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src=".github/images/details.png" alt="Details of the size guide: Tab bar, Shop tab, ShopVC, ProductVC, SizeGuideVC"><br>
      <b>Where it lives</b><br>
      <sub>The path to a screen, in plain words</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src=".github/images/leak.png" alt="Details of a leaked screen with the usual causes: closures, delegates and timers"><br>
      <b>Leaks</b><br>
      <sub>A screen that stayed in memory, and what to check</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src=".github/images/search.png" alt="Searching for pro finds ProductVC in the Shop tab and ProfileVC in the Profile tab"><br>
      <b>Search</b><br>
      <sub>Find a screen in any tab</sub>
    </td>
  </tr>
</table>

## What it is not

- **Not for production.** It runs in debug builds only, unless you turn it on for a QA build.
- **No telemetry.** Nothing leaves the device. Spyfy makes no network calls.
- **Not a crawler.** It only knows the screens you actually open.
- **Not a memory profiler.** It says which screen leaked, not what is holding it. For that, use Xcode's Memory Graph.

## Installation

In Xcode: **File > Add Package Dependencies**, paste `https://github.com/BachoOnn/spyfy` and add it to your app.

Or in a `Package.swift`:

```swift
.package(url: "https://github.com/BachoOnn/spyfy", from: "1.0.0")
```

## Quick start

Start Spyfy once, in your app's entry point. It works the same whether your app starts in SwiftUI or UIKit.

SwiftUI:

```swift
import Spyfy

@main
struct MyApp: App {
    init() {
        Spyfy.start()
    }

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
```

UIKit:

```swift
import Spyfy
import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        Spyfy.start()
        return true
    }
}
```

Call it before your first screen appears. If you start it later, Spyfy treats the first screen it sees as the starting one.

Run the app and move around. A small round button floats above your app: tap it to open the screen map, or drag it to either side. The map shows your app's tab bar on top; tap a tab to see every screen you opened in it, and how each one was opened. The white screen is where you are now. Tap any screen to see where it lives and how you got there, in plain words. Use the search button to find a screen in any tab, and the **i** button explains the rest. Shaking the device opens the map too.

### What the colors mean

| On the map | What it means |
|---|---|
| ⚪️ White box, "you" | The screen your app is showing right now |
| 🔴 Red outline and **!** | You left this screen, but it is still in memory. A red dot marks its tab. See [Finding leaks](#finding-leaks) |
| 🩶 Grey line, **→** | Pushed onto a navigation stack |
| 🟣 Purple dashed line, **▁** | Opened as a sheet |
| 🩷 Thick pink line, **⤢** | Opened full screen |
| Dotted line, **◉** | The first screen of the tab. Each tab has its own color, only to tell them apart |
| Dimmed tab | You haven't opened this tab yet |
| **2×** | How many times you opened the screen. Coming back to it doesn't count |
| Dashed box, **↑** | A screen from further up, shown again on top of the screens it opened |
| **VC** | Short for ViewController, so long names fit |

### In the console

Every screen change also shows up in Xcode's console:

```
🕵️ Spyfy  🏁 root       HomeView
🕵️ Spyfy  ➡️ push       ArticleView
🕵️ Spyfy  ⬅️ pop        ArticleView
🕵️ Spyfy  ↩️ reappear   HomeView
🕵️ Spyfy  ⬆️ sheet      ComposeView
🕵️ Spyfy  ⬇️ dismiss    ComposeView
🕵️ Spyfy  ⏫ fullScreen PlayerView
🕵️ Spyfy  🔀 tab        InboxViewController
```

### Finding leaks

When you leave a screen, it should be removed from memory. Spyfy checks 2 seconds after every pop and dismiss. If the screen is still there, it turns red on the map, its tab gets a red dot, and the console says so:

```
🕵️ Spyfy  🔴 leak       ChatViewController left the screen but is still in memory. Tap it on the map for what to check.
```

Tap the red screen for the usual causes and how to fix them. If the screen is released later, or shown again because your app kept it on purpose, the red mark goes away.

The check watches view controllers. In SwiftUI, a leaked view model can stay in memory after its screen is gone, and Spyfy doesn't see that.

### Sharing the map

The share button on the map gives you a picture of every tab, or [Mermaid](https://mermaid.js.org) text that GitHub draws as a diagram in a README or pull request. Nothing is shared until you pick where to send it.

### Naming SwiftUI screens

UIKit screens are named after their class. SwiftUI often hides a screen's real type, so give each screen a name on its root view:

```swift
struct ProfileView: View {
    var body: some View {
        List { ... }
            .spyfy("ProfileView")
    }
}
```

A sheet container shared by your whole app, such as `BottomSheet<Content>`, is named after its content when that content is one of your views.

If one view switches between several pages, or a shared sheet between several contents, they all get the same name. Put `.spyfy("Name")` on each one to tell them apart.

Screens without a name show up as `Unnamed SwiftUI screen`, and Spyfy prints a hint the first time it sees one.

### Reading events in code

```swift
Spyfy.events                  // every event so far, oldest first
Spyfy.onEvent = { event in    // called on the main thread for each new event
    print(event.screen, event.kind)
}
Spyfy.logsToConsole = false   // turn off the console lines
```

## What each kind means

| Kind | What happened |
|---|---|
| `root` | The first screen the app showed, or a new start, such as after signing in |
| `push` | Pushed onto a navigation stack (it has a back button) |
| `pop` | Popped off a navigation stack |
| `sheet` | Opened as a sheet that slides up from the bottom |
| `fullScreen` | Opened full screen, covering everything |
| `dismiss` | A sheet or full screen was closed |
| `tab` | Shown by switching tabs |
| `reappear` | Shown again because the screen on top of it went away |

## TestFlight and QA builds

Spyfy does nothing in builds without `DEBUG`. To use it in an internal test build, turn it on before starting it:

```swift
#if QA
Spyfy.enableOutsideDebug()
#endif
Spyfy.start()
```

Never ship this to the App Store. As a safety net, Spyfy stays off in an app installed from there, even if the call runs.

## Demo apps

Open [`Examples/SpyfyDemo/SpyfyDemo.xcodeproj`](Examples/SpyfyDemo) and pick one of its two apps. Both have a screen that leaks on purpose.

- **ShopDemo** is the app in the video and screenshots above: a small UIKit shop where coordinators own the navigation. Its leak is under **Profile > Track my order**.
- **SpyfyDemo** has a SwiftUI tab and a UIKit tab with every kind of screen change. To have it go through everything on its own, add `-autoplay` under **Edit Scheme > Run > Arguments**.

## Roadmap

- [x] Record pushes, pops, sheets, full screen covers, dismissals and tab switches, in SwiftUI and UIKit
- [x] A map of the screens you visited, one tab at a time
- [x] A floating button that opens the map
- [x] Shake to open the map
- [x] Search for a screen in any tab
- [x] Tap a screen to see where it lives and how you got there, in plain English
- [x] A leak check: flag screens that stay in memory after you leave them
- [x] Share the map as a picture or Mermaid text
- [x] First tagged release

## Requirements

- iOS 16 or later
- Swift 5.9 or later
- No third-party dependencies

## License

Apache 2.0. See [LICENSE](LICENSE).
