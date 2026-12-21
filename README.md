# Ride Sim: Flamingo Land

An unofficial offline Android coaster-operation game. Version 0.1.0 features **Sik** at Flamingo Land. No accounts, network permission, copied graphics, or official controls. The station UI, artwork, section boundaries and ride timing are game abstractions, not instructions for a real ride.

Sik features a cable lift, 10 inversions, a 33 m height, 875 m of track, and a top speed of 87 km/h. The park describes the loop, cobra roll, corkscrew and heartline rolls. The park operations executive describes the cable lift and 24-rider train in a public interview.

- [Sik, official Flamingo Land page](https://www.flamingoland.co.uk/theme-park/thrill-rides/sik/)
- [Interview with Flamingo Land's operations executive](https://interpark.co.uk/news/exclusive-interview-flamingo-land-takes-flight-with-sik/)

Choose Practice to learn the controls or the 150-second Peak Shift. Board, dispatch, and unload riders to reach the shift goal. Trains wait for the next section. Progress and the best rider count stay on the phone.

## Build and tests

- `node test.js`
- Android: JDK 17, Android SDK 35, Gradle 8.9; `gradle :app:assembleDebug`.
- GitHub Actions packages the debug-signed APK. No private signing keys are used. For an existing Android installation, only install an update with a compatible signing identity. This first build is not a Play Store release.
