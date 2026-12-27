# Fizz Wings Race

Shake a soda bottle, launch with it, open your wings, and fly through rings to the finish.

[Play it on Roblox](https://www.roblox.com/games/95422995230963), where it is called "Shake Soda and Wings Race".

![Flying through the giant toy room](images/giant-room.jpg)

## How it plays

1. **Shake:** every shake adds Fizz, which gives you levels and fuel.
2. **Launch and fly:** boost with the bottle, then glide. Climbing costs speed and diving gives it back.
3. **Finish:** nine levels in three worlds. You need enough rings, and the later levels need better gear.
4. **Upgrade:** wins buy bottles and wings. Pets multiply what you earn.
5. **Race:** every few minutes everyone can join a race with the same gear.
6. **Rebirth:** start your Fizz again for a permanent multiplier and new worlds.

![The free-fly area, where bombs can knock down the buildings](images/free-fly.jpg)

## How it changed

Changes made while building and testing, taken from the notes I kept. The biggest one: it began as a game about launching yourself down a lane, and flying through levels became the main part.

| Before | After |
|---|---|
| Levels had too many rings, and some needed turns that were too tight | The cave levels keep every second ring, none far to the side, with a limit on how far apart two rings can be |
| The later levels of each world were short | Five of them are now 1.3 to 1.8 times longer, so you need better gear to get through |
| The shared race ran on the hardest levels | The race has its own map, not tied to any level |
| Finishing a race paid wins | Races pay nothing and are just for fun. Only first place gets a prize wheel |
| A race every 15 minutes, even for one player | A race every eight minutes, with at least two players |
| A crash always sent you back to the launch pad | You can also pay to go on from the last ring |
| New players saw the lobby for a second and were then moved | They now appear where the tutorial starts |
| One long line of portals, with many more levels, was planned for the first release | The first release has nine finished levels. Two more portals say "coming soon" |
| One settings file reached Roblox's limit of 200,000 characters | Settings were split up. In this repo there is one file per topic |

## Where things are

```
src/
  shared/
    settings/       every number; worlds/, flight/, shop/ and launch/ have their own folders
    logic/          calculations used by both sides; formulas/ holds the economy
    visuals/        a texture both sides use
  server/
    Main            finds every service, runs Init on all, then Start on all
    flight/         one flight from takeoff to landing, and every check on it
    shaking/  launch/  bottles/  pets/  rebirth/  shop/  rewards/
    race/  meadow/  world/  events/  data/  net/  analytics/  admin/
  client/
    Main            does the same for controllers
    flight/         physics, input, wind, wings, result card
    hud/  ui/  shop/  pets/  bottles/  launch/  shaking/  travel/
    race/  rewards/  rebirth/  world/  events/  tutorial/  input/  audio/  state/  analytics/
tools/              Studio scripts that build the caves, the toy room, the lobby and the wings
```

**Following a player:** `tutorial/` → `shaking/` → `launch/` → `flight/` → `bottles/`, `pets/` and `rebirth/` → `race/`.

## Worth a look

**Flying** (`client/flight/FlightPhysics.luau`). The player's own device flies, so steering feels instant. One function moves the flight one step: engine, gravity, turning, losing speed and hitting walls.

**Checking a flight** (`server/flight/`). Because the client flies, the server doesn't trust it. `Rings.luau` checks that the player really was at each ring, `SpeedCheck.luau` compares the speed with what their gear can do, and `FinishPlatform.luau` pays.

**Starting up** (`server/Main.server.luau`). Every service has the same two steps. `Init` prepares it alone; by `Start`, all of them are ready, so services never wait for each other.

## Devices

Phone, PC and controller. One file (`client/flight/FlightInput.luau`) turns keyboard, mouse, touch and stick into the same steering value.

## Running it

The world, the 3D models and some of the screens are not in this repo, so this copy is for reading. To see it run, [play the live game](https://www.roblox.com/games/95422995230963). `default.project.json` shows where each folder goes in the game.

Outside models and sounds are listed in the [credits](../../CREDITS.md).
