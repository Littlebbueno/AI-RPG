# Pip: 3 new looks (exploration only)

Sheet: `robot-options.png` (today's Pip on top for reference). Each option shows idle, happy and
confused at game size (Pip is drawn at scale 2, 1 sprite px = 8 pt) and enlarged 2x.
Single sprites: `robot-{a,b,c}-{idle,happy,confused}.png`. Source: `design/tools/explore_robots.py`.
Nothing here is used by the app; sprites in use, tokens and the AppIcon are unchanged.

| | A. Radio Pip | B. Jar Pip | C. Sprout Pip (rich) |
|---|---|---|---|
| Idea | Wide pocket radio, cream face plate, speaker grille, bent antenna with a glow bulb | Tall glass jar head with a tiny glowing network inside, face on the glass, lavender lid, spring legs | Chubby mint gardener, leaf sprout on top, apron pocket with an apple |
| Mood | Chatty, retro, warm | Curious, dreamy | Gentle, caring |
| Pros | Wide silhouette sits well next to the bubble; coral pops on the lavender sky; antenna droops when confused | The brain you see is the lesson: nodes light up as it learns, go grey when confused; unique tall shape | Soft 3D shading, dithering, 4-6 tone ramps; feels premium; sprout leaves act out emotions; fits the orchard |
| Cons | Coral sits close to red apples and to "wrong" feedback colours | Small face; busier head at scale 2; glass needs care on light backgrounds | The rest of the game is flat; mixing styles looks off unless apples, props and UI get the same treatment |
| Size | 22 x 21 px (+6 wide) | 16 x 24 px (+3 tall) | 32 x 40 px at 4 pt pixels (same footprint) |
| Effort to adopt | Low: same pipeline, 2 new colours, redraw 6 moods | Low to medium: same palette, redraw 6 moods, optional brain states tied to training | High: new ramps in tokens, every sprite and prop redrawn for consistency |

Originality: none of the three uses the shapes that define famous robots (no binocular eyes or
treads, no rolling ball, no domed cylinder, no floating white egg). All pixels are drawn in code.
