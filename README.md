# Robot Scorpion: a mock-up

You are a giant robot scorpion. Smash the city, get stronger, and make everybody angry.

**This is a rough prototype of an idea, not a finished game.** It exists to answer one question: is one monster, at one size, on one big map, enough for a whole game?

![The city](pictures/city.jpg)

## Play it (Windows)
1. Download `ScorpionMockup.zip` from the [latest release](../../releases/latest) and unzip it.
2. Run `ScorpionMockup.exe`. Windows may warn you about an unknown app: choose **More info**, then **Run anyway**.

| Key | What it does |
|---|---|
| WASD, mouse | Walk and aim. The green ring shows where a shot will land |
| Left mouse, right mouse, Q, E | Your four weapons, once you have them |
| Tab | Spend scrap on a new part |
| 1 to 7 | Free parts, for trying things out. Press again for the second version |
| F (hold) | Repair with scrap |
| H | Raise the heat one level, to meet the bigger enemies sooner |
| M | Call the giant robot |
| R, Esc | Restart, quit |

**Quick tour:** press 1 twice for a cannon and 3 once for a tail laser. Walk down the road to the capital, cut the bottom out of a tower and watch it fall. Then press H a few times.

**[Read the full walkthrough](WALKTHROUGH.md)**: how it plays, the logic with all the numbers, and how it was made.

## The idea
- **One run, one big map, three landmarks to destroy.** Maps are grown by rules, so every run could be a new country. This build uses one of them.
- **Smashing pays.** Scrap buys parts: seven slots with two choices each, so 128 different finished scorpions.
- **Smashing is also loud.** Noise wakes the locals and fades when you leave. Heat brings the National Guard, then the army, then everything, and it never drops.
- **Enemies have homes on the map.** Smash the airfield early and there are fewer helicopters later.
- **So the question is always: smash more, or move on?**

![The army](pictures/army.jpg)
![Ten seconds](pictures/missile.jpg)

## What works
Buildings with furnished rooms that break where you hit them and topple, 3,000 little people, all 14 parts, eight kinds of enemies, and a giant robot that shows up after your first landmark falls.

## What is missing
The time limit, a way to win, and balance. Every number is a first guess.

## The source
Made with Godot 4.7.2. Open `project.godot`. The robots were modelled in Blender, and the sounds are made in code.
