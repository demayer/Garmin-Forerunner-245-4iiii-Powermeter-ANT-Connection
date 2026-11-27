# Working on Power Ride

Power Ride targets the Garmin Forerunner 245 (`fr245`) and a 4iiii ANT+ cycling power meter. Use Monkey C, the Garmin Connect IQ SDK, and the VS Code Monkey C extension. The [README](README.md) has installation, features, and build commands.

| Build | Project | Role |
| --- | --- | --- |
| `release/PWRRIDE.prg` | `monkey.jungle` | Standalone Power and Stats dashboards, activity recording, auto-start, and save/discard |
| `release/PWRPOWER.prg` | `data-fields/power/monkey.jungle` | Garmin Bike data field for ANT+ power and cadence, including FIT developer fields |
| `release/PWRSTATS.prg` | `data-fields/stats/monkey.jungle` | Garmin Bike data field for speed, heart rate, distance, and time |

## Shared code and device behavior

- Keep ANT+ channel setup and Bicycle Power page `0x10` parsing in `shared/ant/PowerMeter.mc`. The standalone app and Power data field share it. Each app has its own persisted `AntSensorId` setting. Keep the resource default and the validation fallback aligned at `21173` unless asked to change them.
- Reuse `shared/source/RideDashboard.mc` and `RollingAverage.mc` for the dashboards and five-second averages. Data fields receive Garmin activity samples once a second. The standalone app samples power every 250 ms.
- The standalone app owns its recording, alerts, and dialogs. In Bike, Garmin owns recording controls and course navigation. Keep native navigation in Bike and the standalone app focused on its two dashboards.
- Preserve the manifest IDs and release filenames when updating existing builds. Use the simulator for layout, settings, timer behavior, and FIT checks. Actual ANT+ reception and Garmin Connect sync need a physical watch.
- Build the Power data field with a current SDK and the Forerunner 245 device profile so `AppBase.getSettingsView()` is recognized. The legacy 3.1.9 toolchain can build the standalone app and Stats field.

## Signing and releases

- Keep the signing key outside the checkout and reuse it to sign updates. Pass its local path to `monkeyc -y` or select it in VS Code. The original Windows development setup stores it in `%LOCALAPPDATA%\GarminPowermeterDev\signing`.
- Keep private keys and local settings files out of Git. Use `bin/` for compiler output and copy the verified, signed `.prg` files to `release/`.
