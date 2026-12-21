# Security Policy

## Supported versions

Only the latest release receives security fixes.

## Reporting a vulnerability

Please do not open a public issue. Use GitHub's private reporting: open the **Security** tab of this repository and click **Report a vulnerability**.

Reports are acknowledged as soon as possible. Please include the affected version, steps to reproduce, and the impact you see.

## Design guarantees

- Spyfy is intended for debug builds, and for internal test builds such as TestFlight when you turn it on with `Spyfy.enableOutsideDebug()`. It never runs in an app installed from the App Store.
- It only watches which screens your app shows. It does not read what is on them.
- It sends no telemetry and makes no network calls of its own.
- Everything it records stays in memory on the device.
