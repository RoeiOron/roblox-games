# State Wars

A strategy game on real maps. Drag from your bases to send troops, take every state on the map, then move on to the next part of the world.

[Play it on Roblox](https://www.roblox.com/games/131215425533526)

![A battle over Japan and Korea, with three armies on the move](images/battle.jpg)

## How it plays

1. **Attack:** every base makes troops. Drag from one base, or across several, to send them to a target.
2. **Win:** take the whole map before the other armies do. Each level is a small part of a real continent.
3. **Collect:** battles pay coins and card packs with generals, units and bases.
4. **Upgrade:** generals add an ability to your battles, and coins buy permanent upgrades.
5. **Play others:** four-player free-for-all, or teams of three with friends. Bots fill empty seats.

![The menu, with the part of the world you are fighting for](images/world-map.jpg)

## How it changed

Changes made while building and testing, taken from the notes I kept in the code.

| Before | After |
|---|---|
| The first maps did not suit a phone held upright | Every map was cut again for an upright screen. Wide or crowded regions became two levels, so a trip around the world went from 26 levels to 32 |
| On the smaller maps, troops crossed too fast | Troops march more than a third slower, which makes a trip to the next base about two seconds |
| In 3v3, one team could look like two | Your team is always blue and the enemy always red, whatever colour you picked |
| The client guessed how two armies would clash before the server answered, and the guess was buggy | The guess was switched off. The client shows what the server says |
| Bots filled the empty seats after 10 seconds | The game waits up to 30 seconds for real players first |
| A lost level was just as hard on the next try | Each loss in a row makes the next try a little easier |
| Shapes and unit styles were sold for coins, then squad bases and units took over how an army looks | They were removed, and players got their coins back |

## Where things are

```
src/
  shared/
    Campaign        the order of the levels around the world
    settings/       every number, one file per topic
    maps/           campaign levels, multiplayer maps, and the land drawn around them
  server/
    Main            starts every system, then runs the battle loop
    Remotes         every message between server and client
    battle/         the battle itself, bots, results, and what a player may ask for
    matchmaking/    queues and teams of friends
    squad/  shop/  rewards/  players/  tutorial/  analytics/  world/
  client/
    Main            builds the screens
    map/            draws real countries as flat shapes; the world map in the menu
    battle/         what a battle looks like
    input/          drag with mouse or finger; controller
    menu/           lobby, tabs, shop, squad, stats, card packs
    tutorial/  audio/  ui/
tools/              Studio scripts that turn border data into maps, and build the statues
```

**Following a player:** `tutorial/Tutorial` (the guided first battle) → `battle/PlayFlow` and `battle/BattleView` → `battle/BattleEnd` and `menu/PackOpening` → `menu/SquadPage` → `matchmaking/` (against others).

## Worth a look

**The battle** (`server/battle/Match.luau`). The server runs the battle ten times a second and sends a small summary. The client draws every marching soldier from it. Both sides use the same formation code (`shared/settings/Battle.luau`), so they agree on where each soldier is without sending each one.

**Checking requests** (`server/battle/BattleRequests.luau`). A player can only ask to send troops. The server checks how often they ask, that the numbers are real bases, and that the match is still running.

**Maps from data** (`tools/MapBuilder.luau`, `client/map/MapDrawing.luau`). Border points from Natural Earth become small Luau files, and the client draws them as flat triangles.

## Devices

Phone, PC and controller. Phones play upright and larger screens sideways, from the same code.

## Running it

The maps are code, so they are all here, but some of the 3D statues are not, so this copy is for reading. To see it run, [play the live game](https://www.roblox.com/games/131215425533526). `default.project.json` shows where each folder goes in the game.

Outside models and sounds are listed in the [credits](../../CREDITS.md).
