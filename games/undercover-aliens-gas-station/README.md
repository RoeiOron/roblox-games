# Undercover Aliens Gas Station

A co-op game. You and your friends are aliens whose ship crashed on Earth. Run a gas station, fix the ship, and don't let the humans notice.

[Play it on Roblox](https://www.roblox.com/games/135150907094180), where it is called "Run an Undercover Aliens Gas Station".

![Serving customers at the register](images/register.jpg)

## How it plays

1. **Open the store:** serve people at the register and cars at the pumps.
2. **Keep it running:** order stock, carry boxes, fill shelves, clean up.
3. **Stay hidden:** aliens leak goo. If humans see it, suspicion rises, and a full meter means a raid.
4. **Upgrade:** cash improves the store, Alien Points improve the aliens.
5. **Follow the story:** repair the ship, survive an inspector, then spy on the humans.

![Store upgrades on the computer in the back room](images/upgrades.jpg)

## How it changed

The first three rows come from Roblox analytics, which show at which step new players stop.

| What I saw | What changed |
|---|---|
| **35%** of new players never got from the lobby to a station | After the intro, a five-second countdown starts your game by itself. You can cancel it |
| **62%** left between the intro and their first stock order | The first minute is now serving customers. A shelf starts stocked, and ordering comes after |
| **42%** quit at the first order, and one player told me they had no money | If a new station can't afford that first order, the server tops up its cash |
| Too much happened on day two | The first days start calm and get busier until day five |
| The game was far too long | A day is half as long. About twelve upgrades are shown, with something new every few minutes |
| The delivery truck took 11 seconds, so players walked out to an empty road | It now parks about three seconds after the order |
| Only the owner of a station kept progress | Every player has their own level, and part of what they earn while helping goes to their own station |

The first three changes were made to fix the steps where players stopped. `server/analytics/Funnel.luau` records those steps.

## Where things are

```
src/
  shared/
    settings/       every number, one file per topic
    logic/          money and change; whether this server is the lobby or a station
    Looks           every disguise
    halloween/      settings of the Halloween event
  server/
    Main            starts everything
    lobby/          parties, matchmaking, the intro
    station/        opening and closing, saving, what players may ask for
    store/  register/  fuel/  customers/  cleaning/
    alien/          goo, the trash analyzer, photos
    crew/           carrying, looks, each player's own level
    story/          arrival, ship repair, inspector, spy missions, lab raid
    gadgets/  rewards/  shop/  tutorial/  analytics/  feedback/  data/
    events/halloween/
    util/  dev/     small helpers; test panel
  client/
    Main            starts everything on the player's side
    ui/hud/         the screen during a shift
    ui/computer/    the computer in the back room, one file per app
    ui/             register, pumps, camera, price tags
    lobby/  story/  tutorial/  input/  character/  audio/  events/halloween/  dev/
```

**Following a player:** `lobby/LobbyIntro` and `lobby/Matchmaker` → `story/Arrival` → `tutorial/` (the first day) → `station/` (every day after) → `story/` (ship, inspector, lab).

## Worth a look

**One place, two jobs** (`shared/logic/Mode.luau`). The lobby and the station are the same Roblox place. Each server decides once which one it is, and every file starts only where it belongs.

**Saving a shared station** (`server/station/Saving.luau`, `server/data/StationData.luau`). A station belongs to one player but several work in it. Only one server may hold it at a time, saves never overlap, and the last save lets go of it.

**Suspicion** (`server/alien/GooAndRecycler.luau`, `server/station/StationState.luau`). A human only notices goo that is close, in front of them and not behind a shelf. The meter has a permanent part from alien upgrades and a part that fades.

## Devices

Phone and PC. The buttons and hints on screen change with what you hold and what you look at.

## Running it

The world, the 3D models and some of the screens are not in this repo, so this copy is for reading. To see it run, [play the live game](https://www.roblox.com/games/135150907094180). `default.project.json` shows where each folder goes in the game.

Outside models and sounds are listed in the [credits](../../CREDITS.md).
