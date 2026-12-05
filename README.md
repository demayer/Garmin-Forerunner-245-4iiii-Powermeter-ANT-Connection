# Power Ride for Garmin Forerunner 245

Power Ride brings live cycling power from a 4iiii PRECISION 3+ to the Forerunner 245. **Turn the cranks to wake the meter and Power Ride automatically connects over ANT+.** Use the standalone app for hands-free recording, or add the Power and Stats data fields to Garmin’s Bike activity to ride with its built-in course navigation.

## Screenshots

| Power | Stats |
| :---: | :---: |
| ![Power dashboard with five-second power, ride average and cadence](docs/screenshots/power.png) | ![Stats dashboard with speed, five-second heart rate and ride distance](docs/screenshots/stats.png) |

Captured in the Forerunner 245 simulator with sample ride data.

## Features

- **Power dashboard** with connection status, five-second power, ride average power, cadence, and recording time. The status shows **Searching**, **Connected**, or **Disconnected**.
- **Stats dashboard** with the current time, GPS speed, five-second heart rate, ride distance, and recording time.
- **Auto Start in the standalone app** with a beep and vibration when the meter connects, a cancellable 10-second countdown, and a double beep when recording starts. If the meter drops out during a ride, a second countdown offers to save. You can also pause, resume, save, or discard yourself.
- **Garmin course navigation in Bike** with the two Power Ride data screens alongside Garmin’s course map and pan/zoom. Courses sync through Garmin Connect.
- **FIT recording** with the GPS track and ride metrics for Garmin Connect. The ANT+ receiver contributes power, cadence, average power, and average cadence to the FIT file.

## ANT+ sensor ID

The default is **21173**. The standalone app and the Power data field each save their own setting.

- **Standalone app** — Hold **UP** on either dashboard to edit **ANT+ sensor ID**.
- **Bike data field** — With **Power Ride Power** added to Bike, hold **UP** and open **Connect IQ Settings → Power Ride Power**. This menu uses Garmin's on-device data field settings, available on Forerunner 245 firmware with Connect IQ 3.2 or newer. [Garmin data field settings](https://developer.garmin.com/connect-iq/articles/user-experience-guidelines/Entry_Points.html)

Use **UP/DOWN** to change the highlighted digit and **START** to advance. Press **START** on the last digit to save, or **BACK** to cancel. The setting accepts ANT+ device numbers from 1 through 65534. For a Connect IQ Store installation, you can also edit the **ANT+ sensor ID** in the Connect IQ phone app. [Garmin settings](https://developer.garmin.com/connect-iq/articles/core-topics/Persisting_Data.html)

## Standalone Power Ride

1. Connect the watch to your computer by USB. Copy `release/PWRRIDE.prg` to the watch's `GARMIN/APPS` folder, then eject the watch. [Garmin sideloading instructions](https://developer.garmin.com/connect-iq/connect-iq-basics/your-first-app/)
2. Press **START** to open the watch's activity list, then select **Power Ride**. Turn the crank a few times to wake the sensor. [4iiii pairing instructions](https://4iiii.com/blog/precision-3-plus-complete-guide/)
3. With Power Ride open, the meter's first ANT+ power packet opens **Auto Start** with a beep, vibration, and a 10-second countdown. A double beep confirms that recording has started at zero. Press **START** to select **Cancel**, or press **BACK**. Cancel applies to the current connection. If the connection drops during the countdown, the prompt closes and reopens when the meter reconnects. Press **START** from a ride screen to start manually. Feedback uses the watch's tone and vibration settings.
4. Press **UP** or **DOWN** to switch between Power and Stats. GPS turns on when you open Stats or start a ride. Speed appears once the watch has a usable GPS fix. Heart rate uses the watch's active heart-rate sensor.
5. Press **START** during a ride to open the finish dialog with **Save** selected. Use **UP/DOWN** to choose **Save** or **Discard**, and press **START** to apply the choice immediately. Press **BACK** to resume the same ride.
6. If an established power-meter connection goes more than 10 seconds without a power packet during recording, the finish dialog opens with a 10-second auto-save countdown. **BACK** cancels the countdown and resumes recording. The alert re-arms on the next power packet. After saving or discarding, the power screen is ready for the next ride.

Open Power Ride from the activity list to use **Auto Start**. The Forerunner 245 has no Connect IQ background event for an ANT+ power meter waking up. [Garmin background events](https://developer.garmin.com/connect-iq/articles/core-topics/Backgrounding.html)

The cycling FIT activity contains the GPS points Garmin Connect uses to draw the route map, along with speed and distance. To capture the route from the start, open the stats screen outdoors and wait for a GPS fix before pressing **START**. The app also records power, cadence, heart rate, average power, and average cadence as FIT developer fields. See [Power and cadence in Garmin Connect](#power-and-cadence-in-garmin-connect) for the installation that enables these charts and summaries.

Power Ride saves to the watch's activity history for automatic Bluetooth upload to the paired Garmin Connect phone app. The watch manages upload timing. To request an immediate sync, hold **LIGHT** and choose **Sync**. [Automatic activity uploads](https://www8.garmin.com/manuals/webhelp/forerunner245/EN-US/GUID-908FCEC2-5661-48A9-BD34-4556635D70CC.html), [manual sync instructions](https://www8.garmin.com/manuals/webhelp/forerunner245/EN-US/GUID-02C19E1D-6E2D-465A-8177-460918E7DB5C.html)

## Garmin Bike with native course navigation

1. Copy `release/PWRPOWER.prg` and `release/PWRSTATS.prg` into `GARMIN/APPS` by USB, then eject the watch.
2. Open the watch's built-in **Bike** activity. You can also copy Bike and name the profile **Power Ride Bike**. [Creating a custom activity](https://www8.garmin.com/manuals/webhelp/forerunner245/EN-US/GUID-7B574BD8-05BB-410D-9A2A-7646D0B037B6.html)
3. Hold **UP**, open the activity settings, and create two **Data Screens** with a **1 Field** layout. Select **Connect IQ Fields → Power Ride Power** on one screen and **Connect IQ Fields → Power Ride Stats** on the other. [Customizing the Forerunner 245 data screens](https://www8.garmin.com/manuals/webhelp/forerunner245/EN-US/GUID-638CD68D-11B0-4D9C-B8B7-E28D15EC4566.html)
4. Sync a course through Garmin Connect. In **Bike**, hold **UP** and choose **Navigation → Courses → your course → Do Course**, then press **START**. Use **UP/DOWN** to change screens. On Garmin's map, hold **UP** for **Pan/Zoom**. [Following a course](https://www8.garmin.com/manuals/webhelp/forerunner245/EN-US/GUID-674C66B5-0784-4441-B456-E0313B5902D9.html), [panning and zooming](https://www8.garmin.com/manuals/webhelp/forerunner245/EN-US/GUID-C404537E-A4F1-419D-84FB-995BAF3C9591.html)

Garmin controls start, pause, save, and discard in Bike. Bike records GPS, speed, distance, and heart rate and syncs the saved ride through Garmin Connect. The Power field adds power, cadence, average power, and average cadence as FIT developer fields.

The Power field uses the watch's tone and vibration settings to signal when the meter connects before a ride and when it goes quiet for more than ten seconds during a ride. The full-screen field shows **Press START** or **Power meter lost** as appropriate. If you pick a multi-field layout, Power shows five-second watts and Stats shows speed in the space assigned by Garmin.

## Power and cadence in Garmin Connect

Both recording modes write power and cadence samples and session averages to the original FIT file. Average power includes coasting at zero watts. Average cadence uses samples taken while pedalling. Recording pauses and missing readings are excluded.

Garmin Connect gets the chart and summary definitions for these developer fields from the Connect IQ Store. USB sideloading records the data in the FIT file. For the charts and summaries to appear after syncing, install the corresponding app or Power data field through the Store before recording a new ride. [Garmin guide to FIT developer fields](https://developer.garmin.com/downloads/connect-iq/wearable-programming-for-the-active-lifestyle.pdf#page=53)

For personal testing, export the standalone app and the Power data field as two signed `.iq` packages with separate beta manifest IDs, then submit them as beta apps in the Connect IQ developer dashboard. Download the beta builds from Garmin's Store website using that account. For Bike, select the beta Power field in the activity's Data Screens. The Stats field can be installed by USB. [Garmin beta app instructions](https://developer.garmin.com/connect-iq/core-topics/beta-apps/)

## Build in Visual Studio Code

The release files are signed for `fr245`. The standalone app and Stats field were built with Connect IQ SDK 3.1.9. The Power field uses SDK 9.3.0 so Garmin can find its on-watch settings entry point.

1. Install the [Garmin Connect IQ SDK and Monkey C extension](https://developer.garmin.com/connect-iq/sdk/). In SDK Manager, install and activate an SDK and download the **Forerunner 245** device profile.
2. Open the project root for the standalone app, or open `data-fields/power` or `data-fields/stats` for the corresponding data field. Run **Monkey C: Verify Installation** and select a developer key stored outside the project.
3. Run **Monkey C: Build for Device**, select **Forerunner 245**, and choose a destination for the signed `.prg`. To simulate the standalone app, use the **Power Ride on Forerunner 245** launch configuration. To simulate a data field, run it from its project folder for Forerunner 245.

Run these commands from the project root with the SDK's `bin` on your PATH.

```powershell
New-Item -ItemType Directory -Force bin | Out-Null
monkeyc -d fr245 -f monkey.jungle -y 'C:\path\to\developer_key.der' -r -w -o bin\PWRRIDE.prg
monkeyc -d fr245 -f data-fields\power\monkey.jungle -y 'C:\path\to\developer_key.der' -r -w -l 0 -o bin\PWRPOWER.prg
monkeyc -d fr245 -f data-fields\stats\monkey.jungle -y 'C:\path\to\developer_key.der' -r -w -o bin\PWRSTATS.prg
```

The standalone app and Power field share the ANT+ receiver in `shared/ant/PowerMeter.mc`. It uses the standard Bicycle Power page `0x10`. [ANT+ Bicycle Power receiver reference](https://www.thisisant.com/APIassets/1.1.0_ANTnRFConnectDoc/samples/ant_plus/ant_bpwr/bpwr_rx/README.html)
