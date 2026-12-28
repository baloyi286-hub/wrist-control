# WristControl · v0.1.0

Native iPhone and Apple Watch prototype for touchless TV navigation. Physical wrist swipes send directional commands; the system Double Tap (thumb and index finger twice) selects/enters. Digital Crown adjusts volume. **Gesture detection works only while explicitly started in the active watch app.** Gesture sensitivity and direction calibration are experimental and require physical hardware testing.

## Install on your iPhone and Watch (free Personal Team)

Requires a Mac with Xcode supporting your installed iOS/watchOS versions, watchOS 11+, iOS 17+, Python 3 and XcodeGen. Install iOS and watchOS platform support in Xcode if prompted. Accept Xcode's license and select full Xcode as the developer directory if needed.

```sh
git clone https://github.com/baloyi286-hub/wrist-control.git
cd wrist-control
brew install xcodegen
bash setup.sh
open WristControl.xcodeproj
```

1. Xcode Settings → Accounts: add your Apple Account.
2. Open both targets (WristControl and WristControlWatch) → Signing & Capabilities → select Personal Team and enable automatic signing. If bundle IDs are unavailable, modify both in project.yml (the watch ID must begin with the phone ID; also update the companion identifier), regenerate, and select the team again.
3. Connect your paired iPhone to the Mac and trust it; enable Developer Mode on the phone and watch when prompted by Xcode.
4. Select the WristControl scheme and your iPhone, then Run. Install the companion watch app from the Watch app if not automatically installed; alternatively select the WristControlWatch scheme and your paired Watch and Run.
5. Free personal signing expires after seven days; reinstall from Xcode.

## Test gestures before connecting a TV

Open WristControl on your watch. Test Mode is enabled initially. Tap play to start; swipe in the air with your hand, not on the screen. The detected direction appears with a haptic tick. With the watch in a comfortable orientation, open settings and record each direction in turn. After saving each direction, recording stops; select another to continue. Tap Done and start listening. Adjust sensitivity if needed. Keep the watch awake and foregrounded. Double Tap fingers for Select; the on-screen Select button also works. Crown rotation sends volume commands. Test Mode never forwards commands.

## First TV integration: temporary ADB bridge

The native Android TV pairing protocol is not implemented yet. To test your actual Android/Google TV, use a Mac or PC on the same trusted Wi-Fi as your iPhone and TV, with Android platform-tools (adb) available. Enable developer options and debugging on your own TV only. Connect/pair using its documented ADB procedure. Verify the exact serial:

```sh
adb devices
python3 bridge/server.py --bind YOUR_COMPUTER_LAN_IP --serial EXACT_TV_SERIAL
```

On Windows, use `py` instead of `python3` if needed. Replace placeholders with your actual values. The server prints its address and a randomly generated token; enter both on iPhone and press Test connection, accepting the local network permission. Use the iPhone manual remote first. Then disable Test Mode on the watch, return to the main screen and tap play. Keep iPhone companion reachable. Commands are sent through WatchConnectivity → iPhone → local bridge → ADB keyevents. Volume and navigation behavior depend on TV apps and audio setup. No cloud server needed.

To test transport without a TV:

```sh
python3 bridge/server.py --bind YOUR_COMPUTER_LAN_IP --dry-run
```

The bridge listen address must be a private LAN address; allow only trusted local network access through your firewall. HTTP is unencrypted; never forward the port to the internet or use on shared/untrusted Wi-Fi. Token is regenerated each run and kept locally on the iPhone. Stop the bridge and turn off TV debugging when done. The bridge accepts only fixed remote commands and rejects unauthorized requests; it does not run arbitrary shell input.

## Verification

GitHub Actions builds both targets without signing, checks synthetic motion vectors, and runs local bridge tests. This is a development prototype, not an installable signed IPA. Xcode can sign on your Mac; real gesture accuracy, Digital Crown focus and device pairing require physical testing.

Next milestone: direct Android TV pairing (remove PC bridge), then Samsung/Tizen support. No custom single-pinch API or always-on gestures are promised.
