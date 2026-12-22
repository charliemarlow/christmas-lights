# The Holly Line

![The train slows down at Frost Junction](arrival.png)

Choose **The Holly Line** in **Workshop**. Look for a locomotive with a wreath on its boiler, an occupied coach, a stack of parcels and the last three Christmas trees from the farm. The clock above the snowy platform reads 10:10.

Select **Railway** in the section menu. **Call train** brings the next train to the platform. The signal turns red as the engine brakes. Watch the drive wheels stop together while the chimney keeps steaming. Press **All aboard** to leave early. You can call the next train from the opposite direction.

![Workshop with the 10:10 stopped at a red signal](holly-line-workshop.png)

The live controls only affect your preview. **Apply to desktop** saves your draft. Desktop trains pass clicks through to your windows. The passive saver follows the timetable without buttons, pointer tools or sound. The train starts off. To turn the layer off, uncheck **Railway → Holiday railway** and apply the change, or run `lights set railway false`. As with other pack settings, applying a different pack leaves unmentioned keys alone.

## On the desktop

Side-by-side displays share a route with a station on each display. The track rises over the estimated footprint of a bottom Dock. Choose mixed cargo to see a different load on each trip.

Open **Events** in the menu bar popover to call a train or trigger a breakdown, a conductor visit, a crash or station repairs. **Passenger train** brings a coach to the first stop. Waiting riders board, and arriving riders fill empty windows. It requires a station, at least one car and a positive boarding time.

On regular trips, mixed trains sometimes include a passenger coach. Watch the station windows before and after a stop. Some passengers wait inside, walk out with luggage and take a seat. Others step off and appear inside the station. Windows can stay empty for several trips. Changing cargo, rerouting around the Dock and recovering from crashes preserve each station’s occupants.

Hold the pointer on the track ahead of the engine to make it brake. The headlight flashes first. After three seconds at a standstill the conductor climbs down to complain. Move the pointer away and the train waits for him to walk back before setting off.

With snowfall enabled, the station sign shows current weather on the left and the outlook two and five minutes ahead. Orange-red streaks warn of a blizzard. **Dynamic weather** in the menu bar app’s **Snow** tab varies wind and snowfall over time. **Trigger blizzard** in **Events** starts a burst of fast accumulation up to your drift limit.

The engine occasionally coughs black smoke and sputters to a stop. The conductor climbs down with a wrench, fixes it and climbs back aboard. The next breakdown is scheduled after 45–75 minutes with the railway powered on and waits for a clear stretch of track.

An occasional derailment scatters the cargo and clears nearby snow. **Trigger crash** in **Events** starts one at the train’s current position. If the train is completely offscreen, the effect waits for its return.

A blast within 245 points of a station closes its platform. Look for an amber signal, boarded windows and a cracked clock. Two elves arrive after six seconds and the station reopens 45 seconds after impact. A train skips the stop if the platform is still closed when braking would begin.

## Take the local

Try **Gingerbread Local** for a five-car westbound train on timber trestles below the village. There is no scheduled stop on this run. **Call train** skips to the middle of a pass. In **Mix scenes…**, borrow just the Railway layer from one of the two packs and set the sky, lights and village separately.

![An evergreen engine in front of Bell Street](gingerbread-workshop.png)

| Change | Controls |
| --- | --- |
| Plan the service | `railway`, `trainSpeed`, `trainDirection`, `trainInterval` |
| Load the cars | `trainCars` from 0 to 7, `trainScale`, `trainCargo` for passengers, parcels, a tree farm or a mixture |
| Paint the engine | `trainPaint`, `trainTrim`, `trainGlow`, `trainLights` for bulbs in the current palette, `trainSteam` for a wind-blown plume |
| Lay track | `railHeight` at each end, `railRise` for an arch or dip, `railBridge` for stone or timber |
| Choose a stop | `trainStation`, `stationPosition` from the left, `stationWait` in seconds. Zero means express service. |

The track follows a smooth curve. Axles rotate by distance travelled divided by the wheel radius. The brass coupling rod follows the crank pins. The distance between the centers of adjacent cars is measured along the track. Platforms and trains shrink to fit short previews. Steam is limited to 48 puffs. Train controls never enable audio.

## Catch it on camera

This example works with just the installed app. The preview, movie and timetable read the same pack. The commands write new files in an empty folder and never apply a look.

```bash
(
  set -eu
  lights="$HOME/Applications/Christmas Lights.app/Contents/MacOS/lights"
  work="$(mktemp -d)"
  export CHRISTMAS_LIGHTS_HOME="$work/fixture"
  "$lights" railway sample --pack holly-line --width 604 --height 266 --at 6.6
  "$lights" preview "$work/platform.png" --pack holly-line --width 604 --height 266 --scale 2 --at 6.6
  "$lights" film "$work/arrival.png" --pack holly-line --width 384 --height 196 --duration 4 --fps 10 --at 0.8
  "$lights" railway sample --pack gingerbread-local --at 4 trainCargo Parcels trainCars 4
  printf '%s\n' "$work"
)
```

At 604 × 266 points the 10:10 arrives at about 5.65 seconds and leaves at 9.95. The same trip takes longer across a wide display. The album shows the 6.6-second station stop. The moving picture above uses a smaller canvas, so the stop comes earlier.

`lights railway sample` accepts one of `--pack`, `--file` or `--preset`. A file can be an appearance pack, a profile or a [mix recipe](Mixer.md). Leave the source out to read the current settings. Use the same final key-value overrides for the picture and the timetable. Both commands default to 880 × 456 points at three seconds. Image scale changes the exported pixel count only.

- Time is measured in seconds from a fresh start of the scene. `braking`, `arrival`, `departure`, `ends` and `nextTrain` use that clock. Express runs omit the three stop times.
- `phase` is one of `rolling`, `braking`, `boarding`, `departing` or `waiting`. `trip` starts at one. Alternate service starts eastbound.
- Vehicle coordinates are points from the lower left of the scene, measured at the rail beneath each car’s center. A negative or out-of-range x coordinate places a car beyond the frame. `angle` is track slope in radians. `axleRadians` is drive-wheel rotation in the car’s local coordinates.
- `inactive` means there is no train in the chosen look. Set `railway true` at the end of the sample command to try one without editing your profile.
