# .NET Mobile Devices for OpenIDEA

Chooses the device a .NET for iOS or Android app runs on. With a run configuration selected
whose command line targets `net*-ios` or `net*-android` (for example
`dotnet run --project App.iOS.csproj --framework net10.0-ios`), OpenIDEA shows a device
chooser in the title bar:

- **iOS Simulators**: the available simulators from `xcrun simctl`, grouped by runtime.
- **Android Devices**: the emulators (AVDs) you created, running or not, and the phones
  `adb` sees. Choosing a shut-down emulator boots it before the run and waits for it.

Run and Debug pass the chosen device to the run as `--device <id>` and set
`SIMULATOR_UDID` / `SIMULATOR_NAME` (iOS) or `ANDROID_SERIAL` (Android).

## Requirements

- iOS simulators: macOS. Android: macOS or Linux (the scripts run with `sh`; Windows is not supported).
- The .NET 10 SDK or later (`dotnet run --device`), with the `ios` and/or `android` workloads.
- iOS: Xcode with its simulators (`xcrun simctl`).
- Android: the Android SDK in `$ANDROID_HOME`, `$ANDROID_SDK_ROOT`, `~/Library/Android/sdk` (macOS) or `~/Android/Sdk` (Linux),
  with `platform-tools` (`adb`) and `emulator`.
- OpenIDEA 0.1.58 or later (plugin API 1.21).

Tested with .NET for iOS and Android apps (formerly Xamarin.iOS / Xamarin.Android). .NET MAUI
apps use the same target frameworks but have not been tested yet; Mac Catalyst and Windows
targets get no chooser.

## Permissions

| Capability   | Why                                                                                                                                                                                                                                  |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `process:sh` | Runs `devices/ios-simulators.sh` and `devices/android.sh` from this package. They call `xcrun simctl list devices`, `adb devices`, `emulator -list-avds`, and, to boot the emulator you chose, `emulator -avd <name>`. Nothing else is started. |

The plugin is data only, like the official `android-devices` example: no WebAssembly, no runtime to install (the scripts use `sh` and `awk`), and no network requests.

## Install

From the marketplace in **Settings › Plugins**, or build the package from this repository:

```sh
openidea-plugin pack .
```

and install the `.oiplugin` with **Settings › Plugins** › gear menu › **Install Plugin from Package File…**.

## License

MIT
