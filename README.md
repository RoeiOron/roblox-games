# Roblox Games

Made by [Roei Oron](https://github.com/RoeiOron).

## What is Roblox?

Roblox is a hub for online 3D games made by its users. Creators build them in Roblox Studio, a free 3D editor, and write the code in Luau, a language based on Lua.

## About this repo

Five multiplayer games, each taken from an idea to a live game and changed along the way.

This repo is about the process as much as the code: how to decide what to build, in what order, and what to do once real players arrive.

**Short on time?** Read [what I learned](#what-i-learned), then "How it changed" in one game's README. [Fruit Tree to Space](games/fruit-tree-to-space/README.md#how-it-changed) and [Undercover Aliens](games/undercover-aliens-gas-station/README.md#how-it-changed) have the most data behind them.

## The games

| Game | About |
|---|---|
| <a href="games/steal-and-stack-pancakes"><img src="games/steal-and-stack-pancakes/images/map.jpg" width="260" alt="The map: griddles in the middle, the belt around them, and a plate for each player"></a><br>**[Steal & Stack Pancakes](games/steal-and-stack-pancakes)** | Stack pancakes on your head, bank them, raid other plates.<br><br>Look at: stealing, the conveyor belt |
| <a href="games/state-wars"><img src="games/state-wars/images/battle.jpg" width="260" alt="A battle over Japan and Korea, with three armies on the move"></a><br>**[State Wars](games/state-wars)** | Send troops to take real maps, alone or against others.<br><br>Look at: the battle, maps from data |
| <a href="games/fizz-wings-race"><img src="games/fizz-wings-race/images/giant-room.jpg" width="260" alt="Flying through the giant toy room"></a><br>**[Fizz Wings Race](games/fizz-wings-race)** | Shake, launch and fly through nine levels.<br><br>Look at: flight physics, server checks |
| <a href="games/undercover-aliens-gas-station"><img src="games/undercover-aliens-gas-station/images/register.jpg" width="260" alt="Serving customers at the register"></a><br>**[Undercover Aliens Gas Station](games/undercover-aliens-gas-station)** | Run a gas station with friends without being noticed.<br><br>Look at: how friends share one saved station |
| <a href="games/fruit-tree-to-space"><img src="games/fruit-tree-to-space/images/trees.jpg" width="260" alt="Different trees growing on the plots around the big one"></a><br>**[Fruit Tree to Space](games/fruit-tree-to-space)** | Grow and climb a tree from Earth to space.<br><br>Look at: ragdolls (bodies that go limp and fall), dummies with a personality |

## How I make a game

| Step | What it includes | When |
|---|---|---|
| 1. Goal | Who the game is for, what should be fun, what I want to learn from it | Before anything else |
| 2. Plan | Main loop, features, stages, order of work, what to leave out | Right after the goal |
| 3. Research | Players, trends, what keeps people playing; the plan is adjusted to what I find | Before building |
| 4. First playable | The main loop with simple parts and no polish | First thing built |
| 5. Systems | Saving, movement, rewards, shop, progress | Once the loop works |
| 6. World and models | Maps, 3D models, textures, icons, effects | Once sizes and gameplay are clear |
| 7. Screens (UI and UX) | Buttons, menus, what the screen shows, phone and PC layouts | With the systems, then polished |
| 8. Tutorial and balance | The first minutes, prices, speed of progress | Once a full session can be played |
| 9. Testing | Playing it myself, bugs, saving, performance, different screens | After every system, and again before release |
| 10. Release | Game page, icon, thumbnails, video, data tracking | When the first minutes work well |
| 11. Advertising | Ad pictures, a small budget first, comparing results | After release, when the game is ready for new players |
| 12. Live | Data, feedback, updates, changes, pivots | For as long as the game runs |

Not every game went through every step in the same way. Steps often overlap, and testing sends me back to earlier ones.

## After release

Release is where the main loop of the work starts:

**watch the data → find where players stop → research why → change one thing → check again**

- **Data:** how many players come back, how long they stay, where they leave
- **Feedback:** notes from players and what I see when they play
- **Decision:** improve it, change direction, or stop and take the lessons to the next game

Each game's README has a "How it changed" part with real decisions: what was wrong, and what I did about it.

## One game, three kinds of devices

All five games are built for phone and PC from the same code. Fizz Wings Race, State Wars and Fruit Tree to Space also support a controller for console.

- **Controls:** touch, keyboard and mouse, and controller where supported
- **Screen:** menus and buttons resize to fit small and large screens
- **Layout:** the middle of the screen stays clear, so the game is easy to see on a phone
- **Performance:** models and effects are kept light where possible, so weaker phones can keep up

## How the repo is organized

Every game has the same shape, so once you know one, you know them all:

```
games/<game>/
  README.md              what the game is, how it changed, and where things are
  images/                screenshots
  default.project.json   tells Rojo, a tool that copies code into Roblox Studio, where each folder goes
  src/
    shared/              settings and calculations both sides use
    server/              rules, saving, rewards, purchases
    client/              screens, input, effects, sound, tutorial
  tools/                 scripts used only in Studio, such as map builders (not in Undercover Aliens)
```

- One `Main` on the server and one on the client start everything.
- Inside each side there is one folder per system, named after what it does in the game.
- Prices, timings and chances are in `shared/settings`, one file per topic.
- Outside models and sounds are listed in [CREDITS.md](CREDITS.md).
- The server decides; the client asks and shows. Where the client has to move first, as in flying, the server checks it.

## What I learned

The numbers come from the analytics of two of the games.

1. **The first minute decides.** In Undercover Aliens, 62% of new players left between the intro and their first stock order. Now they serve customers first and learn to order later.
2. **No clear next step means goodbye.** In Fruit Tree, 54% quit between levels 2 and 3, only about three fruits apart. A half-full basket left them without a goal, so an arrow now gives them one.
3. **Don't sell before it's fun.** Also in Fruit Tree, about nine offers were on screen from the start, and 28% left in the first minute. Offers now wait until the first tree is finished.
4. **People need a reason to return.** 96% of Fruit Tree players played only one session, and 2% came back the next day. Daily quests and a welcome-back message are the answer to that.

## How it was made

Built with AI assistance. What to build, how it should feel, the balance and the changes along the way were my decisions, made by playing the games and watching what players did.

This is a copy made for reading. The files are arranged and named more clearly than in the live games, and backups, most unused code and private ids are left out. The 3D models and most of the maps are not included.
