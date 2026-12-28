# Walkthrough: how it plays, how it thinks, how it was made

## 1. Your first ten minutes
1. **You start in the farms, bottom left of the map.** You are only a body, a head, legs and four small guns that fire by themselves. Walking through things already breaks them.
2. **Flatten the gun club.** It is right next to you, marked in red. No gun club, no more pickup trucks.
3. **Fill the red scrap bar and press Tab.** Pick your first part. In a hurry? Keys 1 to 7 give you parts for free.
4. **Follow the road to the capital.** The food gets richer and the buildings get taller: farms, suburbs, town, skyscrapers.
5. **Cut the bottom out of a skyscraper.** It falls over and takes its neighbours with it.
6. **Bring down the TV tower.** That is landmark one of three. A few seconds later, somebody comes to complain.
7. **Press H to skip ahead.** Each press raises the heat one level, so you can meet the army without waiting for it.

## 2. The idea in one line
**Every building you smash makes you stronger and the world angrier.** So the question all the time is: smash more here, or move on?

## 3. The logic
### Scrap: why you smash
- One room smashed is one scrap. Destroyed vehicles give a little extra.
- The first part costs 40 scrap and the seventh costs 430.
- Holding F burns scrap to repair: 1 scrap for 1 health, out of 100. So every repair delays your next part.
- You are not paid for what the enemy breaks.

### Noise: the local problem
- Smashing makes noise in the area you are in. Enough of it wakes the locals.
- It fades slowly while you stay, faster once you leave, and not at all while a patrol car is watching you.

### Heat: the problem that never goes away
| Heat | Starts at | Who joins |
|---|---|---|
| 1 | 0 | Locals: pickup trucks, patrol car |
| 2 | 700 | National Guard: mortars |
| 3 | 2,600 | Army: tanks, laser trucks, helicopters |
| 4 | 6,000 | Everything: jets, ballistic missile |

You get 1 point per room, 900 per landmark, 350 per enemy home, and 1.5 every second. That last one is there so hiding never wins.

### Enemies: each one asks a different question
| Enemy | What it does | What you can do |
|---|---|---|
| Pickup trucks | Circle you, shooting | Kill three and the last two run home |
| Patrol car | Never shoots. Keeps the noise up | Decide if it is worth chasing |
| Mortar | Shells land in red circles | Keep moving, or go and find it |
| Tank | A thin red line, then a shell. Thick in front | Get behind it, or put a building in between |
| Laser truck | A thin beam, then a thick one | A building in between blocks it |
| Helicopter | Hides behind a tower, pops up, fires | Bring down the tower |
| Jets | A red strip on the ground, then it burns | Get off the strip |
| Ballistic missile | A huge circle and ten seconds | Run. It destroys landmarks too, so you can make them do your job |

**Everybody has a home on the map.** Smash the airfield and there are no more helicopters. That costs time and heat, so it is a choice and not a chore.

**Every big attack warns you first.** If you get hit, you should know why.

### Parts: who are you this time?
![All 14 parts](pictures/parts.jpg)

Seven slots, two choices each, one choice per slot for the run: 128 different finished scorpions. Every part changes the shape of the robot, so you can see what you have become. In this version armour simply halves one kind of damage: Thick Plate against shells, Mirror Ribs against beams.

### The map
![The map](pictures/map.jpg)

- **It grows outwards from three cities.** Each city has a landmark, and then fades from town to suburbs to farms.
- **The three are meant to feel different:** a tall capital, a flat port with water cutting into it, and an old city that climbs in steps like a Mayan pyramid.
- **Food and danger peak in the same place.** How deep do you dare to go?
- **The bases sit in the gaps between the cities,** so wrecking one is a detour.
- **The size comes from your speed:** 2.5 km across, about two minutes of walking.

The same rules can make a new country every run. The game uses number 3 for now:

![Six runs](pictures/six_maps.jpg)

## 4. How it was made
- **Buildings are really made of rooms,** with walls, floors and furniture. When a room is hit, its pieces fly off. When nothing holds up what is above, it comes down, and tall ones topple.
- **The falling pieces are not physics objects.** Each piece gets a push and a start time, and the graphics card works out where it is. That is why there can be so many.
- **Only what is near you is real.** Within about 235 metres buildings have rooms. Further away each one is a single box, swapped as you walk.
- **The people are pills** with coloured shirts and hair: 3,000 of them, cheap to draw, and they read well from up high.
- **Outsides are dull, insides are colourful,** so destruction is the brightest thing on the screen.
- **The robots are modelled in Blender** as separate parts that snap onto fixed points, like a toy.
- **The walk is calculated, not animated.** Each foot stays planted until it has to step, so it handles slopes and speed changes by itself.

## 5. What this mock-up does not prove yet
- **Balance.** All the numbers above are first guesses.
- **A full run.** There is no clock and no win screen yet. The plan is a time limit you choose, and most runs should fail.
- **A new map every run.** The generator works, but the game loads one map.
- **More enemies.** Sixteen more are designed on paper: cable trucks that tie your legs, an armoured train, a carrier you have to wade out to.
- **A little TV in the corner** where pill-people reporters, the chief of police and the general react to what you are doing.

## 6. What to look at when you play
1. Is smashing fun for its own sake?
2. Do you ever stop and think "one more building, or go"?
3. Is one monster on one map enough to make you press R and try again?
