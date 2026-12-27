# Fruit Tree to Space

Grow a fruit tree, climb it, pick what's on it, and keep growing until it reaches space.

[Play it on Roblox](https://www.roblox.com/games/113509007241502), where it is called "Grow a Fruit Tree to Space".

![Different trees growing on the plots around the big one](images/trees.jpg)

## How it plays

1. **Pick and sell:** climb your tree. Fruit higher up is worth more.
2. **Grow:** coins grow the tree. After five levels it becomes a new kind of tree, ten in all, from an apple tree to a galaxy tree.
3. **Go up:** the trees pass through three floors: Earth, Sky and Space.
4. **Jump:** dive off the top through rings and get paid for the height.
5. **Protect it:** bugs and fruit thieves come for the tree.
6. **Start over:** replant at the biggest tree for permanent bonuses.

![The market next to a galaxy tree, the last of the ten](images/galaxy-tree.jpg)

## How it changed

The first five rows come from Roblox analytics after release.

| What I saw | What changed |
|---|---|
| **58%** of new players sold fruit once and left before their tree reached level 2 | The first upgrade costs 40 coins instead of 500, so it comes right after the first sale, and the arrow stays on the Grow button |
| **54%** quit between levels 2 and 3, which is only about three fruits. A half-full basket left them with no goal | An arrow now says to go and sell, the first bug attack comes right after the first upgrade, and I now track that step separately |
| **28%** left in the first minute, with about nine offers for Robux (Roblox money) on their screen | Offers stay hidden until the first tree is finished. The shop still sells everything |
| **96%** played only one session | Three small daily quests, with new ones the next day |
| Only **2%** came back the next day | A welcome-back message shows what your pets earned while you were away |
| A normal jump could drop you through the floor | Only a dive passes through floors. Any other fall lands |
| A knocked-down player was stunned for too long | Players get up faster than dummies do |
| Nobody noticed the bugs on their tree | They are twice as big, and an alert says they are coming |
| Climbing boosts could make you too fast to control | A climbing speed limit in the settings |

`server/analytics/FunnelService.luau` records the steps, and `client/tutorial/NextStep.luau` decides where the arrow points.

## Where things are

```
src/
  shared/
    settings/       every number, one file per topic
    logic/          the path bugs follow, key names
    visuals/        looks both sides draw: windows, baskets, pets
  server/
    Main            starts every service in order
    tree/  fruit/  plots/  world/  pets/  gear/
    ragdoll/        falling, punching, grabbing; brain/ gives the dummies a personality
    bugs/  thieves/  weapons/
    events/  rewards/  shop/  social/  data/  analytics/  feedback/
    dev/            admin commands
  client/
    Main            starts everything on the player's side
    ClientEvents    messages between client files
    hud/            money, basket, big buttons, goals
    menu/           every window behind the Menu button
    movement/       climbing, picking, sky steps; dive/
    pets/           eggs, hatching, index
    ragdoll/  weapons/  shop/  rewards/  tree/  effects/  events/  tutorial/  audio/  ui/
tools/              Studio scripts that build stalls, elevators and scenery
```

**Following a player:** `tutorial/Guide` (the first minutes) → `tree/` and `fruit/` → `pets/` and `gear/` → `world/` (sky and space) → `tree/ReplantService` (starting over).

## Worth a look

**Pay for a fall** (`server/ragdoll/FallPay.luau`, `server/world/DiveService.luau`). The client says "I landed". The server keeps its own history of the player's heights and pays only for a fall that really happened.

**Dummies with a mind** (`server/ragdoll/brain/`). Each training dummy has a name, a mood and a type: fighters hit back, cowards run, medics help the others. Hits change how much it trusts you.

**Ragdolls** (`server/ragdoll/`), bodies that go limp and fall. Going limp, getting up, grabbing and throwing are separate files that share one small state file.

## Devices

Phone, PC and controller. Bars and windows measure the free space on the screen and move out of the way of the phone's jump button.

## Running it

The world, the 3D models and some of the screens are not in this repo, so this copy is for reading. To see it run, [play the live game](https://www.roblox.com/games/113509007241502). `default.project.json` shows where each folder goes in the game.

Outside models and sounds are listed in the [credits](../../CREDITS.md).
