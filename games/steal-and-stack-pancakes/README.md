# Steal & Stack Pancakes

A multiplayer Roblox game. Stack pancakes on your head, carry them home to your plate, and take them from other players' plates.

[Play it on Roblox](https://www.roblox.com/games/118236075350771)

![The map: griddles in the middle, the belt around them, and a plate for each player](images/map.jpg)

## How it plays

1. **Collect:** griddles fill with pancakes. A taller stack jumps higher, which opens higher griddles. Stay too long and you burn.
2. **Bank:** your stack becomes coins on your plate.
3. **Buy:** a conveyor belt sells rare pancakes. On your plate they earn coins every second, even while you're away.
4. **Steal:** stand on a pancake on an unlocked plate, then run home with it. Rivals can knock it off your head on the way.
5. **Rebirth:** trade coins and certain pancakes for a permanent slot, stronger pans and new griddles.

![The rebirth window](images/rebirth.jpg)

## How it changed

Decisions I changed my mind about while building and testing.

| Before | After, and why |
|---|---|
| Players could jump on griddles | No jumping while on one. Holding jump let players hop across without heating up |
| Every pancake on your head slowed you down | Only stolen ones do. A buyer gets home at full speed, and a thief can be caught |
| A plate held one growing tower | A plate has slots, one pancake in each, so selling or losing one visibly removes one |
| After a hit, the attacker had to wait | The player who was hit is protected instead. The attacker can go for someone else, and nobody is kept on the floor |
| All nearby pancakes showed their sell buttons | Only the one you stand on does. Slots are close together, so the buttons overlapped |
| Players could start alone in an empty server | A lone player is moved to a server with people, and up to two clearly marked bots fill the gap, because the game needs rivals |

Other changes from the same period:

- Every griddle is hot, not only the higher ones
- You steal the one pancake you stand on, instead of several at once
- You lock your plate by stepping on a pad, instead of it locking after every deposit
- New players can be hit, but every plate starts locked for 60 seconds
- The walking speed upgrade is gone, so only weight changes your speed
- It is always daytime

## Where things are

```
src/
  shared/
    settings/     every price, timing, chance and stage, one file per topic
    logic/        calculations used by both sides
    visuals/      looks shared by both sides
  server/
    Main          starts every system, in order
    world/        builds the map; griddles, server events
    pancakes/     spawning, picking up, carrying, dropping, the belt
    plates/       owning, banking, locking, stealing
    gear/         pans and special items
    shop/         coin shop, purchases with Robux (Roblox money), rebirth
    data/         saves and leaderboards
    quests/  index/  economy/  bots/  servers/  feedback/  players/
  client/
    Main          starts everything on the player's side
    tutorial/     the arrow that guides the first minute
    ui/           what the screen shows, and windows
    input/        gear, stealing, flying, prompts
    effects/      the stack on your head, beacon, camera shake
    audio/  world/
tools/            scripts I run in Studio
```

**Following a player:** `tutorial/GuideArrow` (first minute) → `pancakes/` and `plates/Banking` (early game) → `gear/` and `plates/Stealing` (against others) → `shop/Rebirth` and `index/` (later).

## Worth a look

**Stealing** (`server/plates/Stealing.luau`). The client only says "I'm standing on slot 3". The server checks that the plate is real, the player is close enough and the plate is open, then keeps checking until the pancake comes off.

**The stack on your head** (`client/effects/StackRenderer.luau`). The server sends one short text, such as `1,1,3G`. Each client draws the tower from it and makes it lean and wobble, so the smooth movement costs no network traffic.

**The conveyor belt** (`server/world/ConveyorBuilder.luau`, `server/pancakes/Conveyor.luau`). The belt parts never move; their velocity carries players along. Pancakes follow a point on a circle and disappear inside the oven.

## Devices

Phone, tablet and PC, from one layout that scales to the screen. Stealing has no button: you walk onto a pancake, which works the same everywhere.

## Running it

1. Install [Rojo](https://rojo.space) and run `rojo build -o Pancakes.rbxl` in this folder.
2. Open `Pancakes.rbxl` in Roblox Studio and press Play.

Saving and purchases only work in a published place with API access turned on. In this copy the legendary pancakes have different names from the live game, and their pictures are not included.

Outside models and sounds are listed in the [credits](../../CREDITS.md).
