# Medic Mike Flutter app

## Scene Assessment alerts

The **Scene Assessment** button opens a screen that watches `../cdss/appdemo.csv`. It checks the file on entry, can be refreshed with the refresh button, and automatically refreshes every 15 seconds with a visible countdown. Keep the `Patient,Intervention,Pred_Proba` columns when editing the CSV.

New eligible rows appear as blocking alerts with the patient name, acuity color, intervention label, and matching icon. Alerts queue and must be cleared in order with **OK**. If a row rises to a higher acuity, the app sends a new alert. Lower acuity updates refresh its card in the cleared-alert grid; rows below the blue band show as having no current alert and do not trigger a popup.

After an alert is cleared, it is added to the Scene Assessment grid so the acknowledged items remain visible while that screen is open.

For desktop development, install Python 3 and run the Flutter app from this workspace. The bridge checks the sibling `cdss/.venv` first, then the system Python command. The script and CSV files remain ordinary files so they can be changed alongside Dart code.

`demo_logic.py` calculates the 25th, 50th, and 75th score percentiles separately for each intervention using the rows in the current CSV. Scores above the 75th percentile are red, above the 50th are yellow, above the 25th are blue, and the rest have no alert. The cutoffs are recalculated when the CSV changes. A single-row intervention group cannot exceed its own percentile cutoffs, so it produces no alert. These relative bands are for demonstration only; they are not clinically validated recommendations.

## Run on an Android emulator from VS Code

1. Install Android Studio with the Android SDK, an Android emulator image, and JDK 17. Install the Flutter and Dart extensions in VS Code.
2. Create and start an Android Virtual Device in Android Studio's Device Manager, or connect an Android device with USB debugging enabled.
3. Open this `medic_mike` folder in VS Code and choose the running Android device from the device picker.
4. Press **F5** and select **Medic Mike (Android)**. The launch task copies `../cdss/demo.csv` and `../percentile.csv` into the app's bundled demo assets before Flutter starts.

Android does not run the workspace Python subprocess. Scene Assessment uses a Dart implementation of the same percentile cutoffs against the CSV snapshot bundled for that launch. If you edit either CSV while the emulator is running, stop and launch again to package the new values. Desktop continues to read the live project CSV and run `decisionModel.py` as before.

From a terminal, run `flutter pub get`, then `flutter run -d <device-id>` from this folder. Before doing so, copy the CSVs into `assets/android_demo.csv` and `assets/android_percentile.csv` (or run `./tool/prepare_android_demo.ps1` in PowerShell).

The Android implementation is for demonstration only. Sound, vibration, randomized banner timing, and optional time-limited banners from the notes remain TODOs; blocking alarms remain queued until acknowledged.
