# Navigator — first playable preview

Select **Navigator · Flamingo Land** in Ride Sim 0.6.0. The 3D preview runs offline and has orbit and Platform view. If WebGL2 cannot start, a side-on 2D view shows the same motion. Practice, Peak and Operator Shift track boarding, restraint checks, a 120-second illustrative spin cycle, parking and unload. Manual operation checks all occupied seats independently, including seats 33–40. Pause is a simulation pause, not a reconstruction of a real stop system.

The blue half-pipe, braced steel supports, turquoise/yellow disc with 40 outward-facing seats, turquoise public railing and boarding area are original procedural art based on visible references. The queue has a provisional short approach and a separate ramp, not a copy of Stealth. Exact site geometry, the actual cycle controller, timings at Flamingo Land, the ride envelope and queue routing are not verified. No reference footage or photos are bundled.

* [Flamingo Land ride page](https://www.flamingoland.co.uk/theme-park/thrill-rides/the-navigator/): site-specific claims, including 40 seats, 32 m track and 18.29 m height.
* [Zamperla Mega Disk’O 40](https://www.zamperla.com/product/mega-disko40): supplier's generic model and example timing, not a site survey. Generic listed height is 15.5 m, not 18.29 m.
* [Park accessibility guide](https://www.flamingoland.co.uk/plan-your-visit/accessibility-guide/): exit ramp.
* [Ground-level photographs](https://coasterpedia.net/wiki/Navigator) and [Theme Park Worldwide off-ride video](https://www.youtube.com/watch?v=YrHtaTB9h78): external rider silhouettes and finishes.

Run `node test.js`: checks every existing ride, the 40-seat upper bits, pause/restore, full shift and the sampled disc pose. A phone-sized browser run does not establish physical Android device performance.

The debug APK installs separately as **Ride Sim Navigator Preview** (`com.olly.ridesim.navigatorpreview`). It does not replace existing Ride Sim or Stealth previews, and it starts with its own saves.
