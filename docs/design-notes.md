# Enemy Armor: design notes

How the numbers in version 1.5.0 are built, and why. All values are read from `CyberslopEnemyArmor.reds`. Tables of hits or rounds are estimates from hit logs and the formulas below, not measurements, unless they say otherwise.

## Starting point

The numbers were tuned in a game with HARDCORE22, which sets the health of normal and rare NPCs to 100, elites to 120 and bosses to about 9.5 times that. In the game data human NPCs have an Armor stat of 0; only 17 human records carry the high subdermal armour ability (200 Armor), so bosses are mostly health pools. One point of Armor is worth 0.01 on an NPC: a round with no armour penetration loses A / (100 + A) of its damage to A points of Armor.

The game already marks real gear on each character rig with Armor hit shapes. The tags on a character's appearance decide which body parts get them:

| Appearance tag | Parts that become Armor or Cyberware hit shapes |
|---|---|
| HelmetFull, HelmetOpen | head |
| BodyArmor, BulletproofVest | belly and both chest sides |
| ArmGuards | upper arms |
| ThighGuards | thighs |
| CyberHead, CyberTorso, CyberLeftArm, CyberRightArm, CyberLeftLeg, CyberRightLeg | those parts, as Cyberware |

## The cut on one hit

```text
cut     = min(cover x (1 - punch) x condition, 0.75)
punch   = 1 - (1 - weapon pass) x (1 - AP x 0.65)      AP clamped to -0.5 .. 1
```

- **Cover** depends on where the hit lands: plate on Armor and Metal shapes, 75 % of plate on Cyberware shapes (100 % on bosses), the soft layer on torso and arm flesh, nothing on a bare head or legs.
- **AP** is the weapon's armour penetration stat. It adds up from the weapon, its iconic version and tweak files, and caps at 1. The strongest rifles reach the cap, so it counts at 65 %; otherwise plates would never stop them.
- **Weapon pass** covers weapons without that stat: hammers, two-handed clubs, Gorilla Arms and vehicle guns 0.65; one-handed clubs, fists, chainswords and Mantis Blades 0.50; katanas, swords, knives, machetes and axes 0.30; guns 0 (they use AP). Monowire skips armour completely.
- **Condition** is 1 minus plate wear, never below 0.35. The soft layer does not wear.
- A critical hit halves the cut. Heat, shock and chemical damage take half the cut. Each damage value keeps at least 1 point.
- A plate hit that loses 10 % or more shows the game's Glance hit type, unless it was a critical hit.

## Cover by gear and rank

Base cover, plate / soft layer:

| Gear class | Factions | Plate | Soft |
|---|---|---|---|
| Street | gangs, unaffiliated, anything not listed | 35 % | 12 % |
| Professional | NCPD, Maelstrom, Aldecaldos, Afterlife mercs, Classified | 45 % | 16 % |
| Corporate and military | Arasaka, Militech, Barghest, Kang Tao, NetWatch, Biotechnica, NUSA, SSI, Trauma Team, Zetatech, unaffiliated corpo | 55 % | 20 % |
| MaxTac | rank MaxTac, or a record name starting `maxtac_`, `prevention_maxtac_` or `q305_maxtac_` | 70 % | 30 % |
| Bosses | | 15 % | none |
| Civilians, crowd NPCs, News 54, recording agency | | none | none |

The rank scale multiplies street, professional and corporate cover: Trash 0.845, Weak 1.235, Normal and Rare 1.495, Officer 1.82, Elite 2.015. Normal and Rare count the same because both have 100 health and the live rank shifts with level. The "Strength (%)" setting multiplies on top, "Boss strength (%)" on bosses.

Resulting cover at 100 % strength, plate / soft:

| Gear | Trash | Normal, Rare | Elite |
|---|---|---|---|
| Street | 30 / 10 | 52 / 18 | 71 / 24 |
| Professional | 38 / 14 | 67 / 24 | 91 / 32 |
| Corporate | 46 / 17 | 82 / 30 | 111 / 40 |

Corporate elites pass 100 % plate cover. That is harmless: the cut on a single hit stays capped at 75 %, and wear divides by cover, so those plates also wear more slowly. "Strength (%)" at 77 % gives roughly the cover of version 1.1.0, 67 % roughly that of 1.0.0.

## Armor stat on bosses, elites and machines

Given once per NPC on its first hit, scaled by the matching setting, and only as a top-up over what the game already gave.

| Who | Armor |
|---|---|
| Adam Smasher (all records) | 838 |
| Oda | 419 |
| Records `kurtz` and `q304_kurt_miniboss` | 300 |
| Sasquatch (records `main_boss_sasquatch` and `q110_animals_boss`) | 279 |
| Placide | 200 |
| MaxTac | 400 |
| Other bosses | 150 (Beat on the Brat fighters and the monk: none) |
| Elite in helmet and vest | 162.5 |

The named boss values were sized against a late-game player's own armour on Very Hard (1,746 points, worth 698 on an NPC): Smasher 20 % more, Oda 40 % less, Sasquatch 60 % less.

Cut by 162.5 Armor on a helmet-and-vest elite (AP counts 65 %):

| Gun AP | Cut |
|---|---|
| 0 | 62 % |
| 0.52 | 52 % |
| 1 | 36 % |

The game's own Armor step ignores Armor at AP 1 and scales it by 1 - AP below that. The mod replaces that share with the 65 % rule, so Armor still works against AP 1 rifles.

## Drones and mechs

Drone health in the tuned setup is 50 (Octant 90). Late-game rifles carry a lot of armour penetration, so the chassis carries the toughness.

| Chassis | Armor | Pistol rounds (30 damage, AP 0.4) | Rifle rounds (16, AP 0.8) | SMG rounds (19, AP 0.48) |
|---|---|---|---|---|
| Bombus, Flathead, spider bots | 100 | 3 | 5 | 5 |
| Wyvern | 200 | 5 | 7 | 7 |
| Griffin | 300 | 6 | 8 | 9 |
| Octant | 400 | 12 | 17 | 18 |
| Mechs, Minotaur, Chimera, Cerberus | 600 | hundreds | hundreds | not estimated |

Quest records go by the model in their record name. Others go by rank: Trash and Weak 100, Rare 300, Officer and higher 400, anything else 200. Weak spots, such as a mech's gun arms, are never cut, so they, explosives and quickhacks are the way through. Machines get no plates, no soft layer and no Shot Point soak.

## Wear

```text
force       = weapon's original hit damage x (1 + punch) / pellets per shot
plate wear  = min(force / (700 x max(cover, 0.30)), 0.40) per hit      bosses: force / 700
Armor wear  = force / pool, pool = 15 x starting Armor                  humans: pool at most 3 x health
```

- The original damage is used, so a headshot multiplier or a critical hit does not count as a harder hit, and a helmet lasts as long as a vest.
- Head and body plates wear apart. Plates and Armor stop at 35 % of their start.
- The Armor stat itself is lowered with a multiplier, so the game's own armour step, the top-up and any scanner that shows Armor all follow it.
- Explosions wear Armor five times faster and wear plates at the normal rate, once per NPC per 0.1 seconds, but plates do not cut a blast. Armor cuts blasts that carry no weapon, capped at 75 %.
- Aim previews and every hit the mod skips do not wear anything.

## Ped Damage Overhaul Shot Points

Ped Damage Overhaul kills by counting hits per body zone and counts them before the game's armour step runs. Just before it adds a gun hit by the player on the head or torso, the mod lowers the counter:

```text
counted = Ped Damage Overhaul's points for the hit shape x its weapon class modifier
soak    = min(round(counted x cut x 2), counted - 1)
```

At least one point of a hit still counts, and the counter never goes below minus the soak. Bosses, machines, weak spots and NPC hits are skipped. A bare-headed grunt therefore still drops to one headshot through Ped Damage Overhaul; to change that, use that mod's own head threshold.

## Hit sound

The game plays its armour feedback tick only on Metal shapes. Helmets and vests are Armor shapes, so they played the flesh tick. When the plate cut part of a bullet on an Armor shape, the mod returns `w_feedback_hit_armor`, or `w_feedback_hit_armor_weakpoint` on critical sounds. Both are sounds the game already has. Melee has no feedback tick in the game, and kills keep the kill tick.

## Scanner text

`EnemyArmorSettings.ScanText(target)` builds a line such as `PLATE 45% | SOFT 16% | WEAK: LEGS, ARMS`: plate cover times condition, chrome at 75 % of plate if the NPC has cyberware parts, the soft layer, and the parts without plate or chrome. Bosses show only the plate value; civilians, machines and downed NPCs return nothing. Nothing in this repository calls the function; a scanner mod would have to call it.

## How it meets other systems

- **Dismemberment.** Mods that scale gore by damage dealt see less gore on plate hits that do not kill. The killing blow gets its full dismemberment factor back.
- **Stagger and wounds** use the reduced damage, so armoured NPCs flinch a bit less.
- **Downed and dying NPCs** get no armour, so finishing shots work as before.
- **Stealth hits** skip armour. A stealth shot that fails to kill would set off Much Better AI's stealth-hit response, so armour must not weaken it.
- **Other damage multipliers** (critical, headshot, damage scaling) are multiplicative, so the order of the cut among them does not matter.
