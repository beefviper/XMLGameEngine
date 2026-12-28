# Collisions: weaknesses and ideas

**Status:** Known weaknesses are open; escalation is an idea.

## Known weaknesses

- A touch has a normal and a depth ([collisions](20-collisions.md#contacts-and-knocks)), and `bounce` mirrors about it ([bounce by the normal](20-collisions.md#bounce-by-the-normal)); a `<swing>` about a `<pivot>` is swept through the frame and lends its speed at the touch point to a `<knock>` (Pinball).
- No spatial broad phase: pairs are pruned by the rules once per game and far ones sleep ([collisions](20-collisions.md#fewer-checks)). A game with thousands of moving objects would want a grid, or sorted swept boxes.
- A pair where nothing moved or changed is not looked at, so a rule runs once as a touch starts, not every frame "while touching" (standing in fire). **That is a condition's `<touching class="fire" />`**, a count measured like `distance=`, so "touching none" is `<equal>0</equal>` with no new word for not. Looked at: a `<touching class>` test like `<sees>` (holds or not, so it cannot say "none"); a rule `on="every"` (would make the sweep look at still pairs every frame).
- Only the first hit of a pair per frame is handled.
- Objects out of play (`<waiting />`) do not move or collide. An invisible trigger zone is `<hidden />`: in play but unseen.
- Other directions looked at: smaller time steps than the frame (the swept test avoids them), deferred handling (detect, then resolve, then update sprites), the world bounds as invisible collidable objects so a rule reads "touching the left bound", separate attributes for "what was hit" and "what to do".

## Response alternatives (ideas)

- Classic reversal (built); contact-point angle (built as `<deflect>`); velocity transfer from a moving paddle (energy Volley: moving away absorbs speed, toward adds it); a mapping from contact (where, how fast, with what) as the rule itself.
- Whose property is reflection: the ball, the paddle, the pair or the rule? That is the open question behind escalation.

## Escalation (idea)

- Problem: rules grow as n types × m types. It is the binary method problem (double or multiple dispatch needs n² cases somewhere); no source calls it "collision escalation". VGDL's hierarchical SpriteSet shrinks n to categories; Magic: The Gathering's layer system composes effects by *kind* with a fixed global algorithm, at the price of designing the taxonomy up front.
- Idea: rules keyed on `(classA, classB, phase)` instead of sprite pairs, and a verb protocol, as in a scrolling platformer: **declare** (the hero moving down sends `stomp`, chosen from its own state), **respond** (a walker returns `dead`, a shelled one `shell`, a spiked one `hit`), **counter** (a `hit` is resolved against the hero's state: power-up or damage), **bookkeeping**. A new entity costs about v rules (verbs it answers) instead of n.
- Caveats from stress-testing: a four-stage machine is enough (a stack with priority only if one resolution must interrupt another); the entity in the more active state should declare, not always the player (a sliding shell hitting a standing hero); the stomp check can stay the cheap proxy (downward speed) or use real contact geometry, a one-place decision. The taxonomy of tags and phases becomes the hard artifact and is painful to retrofit.
- Today's engine is at the first rung: `class` and `object` filters on a rule.

## Reference Volley (C++ prototype)

- A single-file SFML 3 Volley kept as the yardstick: named tunables at the top (they became `<variables>`), generic per-object helpers instead of per-object functions, one test point for optional output (text with no font).
- Techniques that fed the engine: swept collision against a moving frame of reference (slab method), sweeping *both* objects, clamping back inside after a wall bounce (otherwise it re-triggers and jitters), a frame-time cap, variable bounce by contact point (now `<deflect>`). Not yet in the engine: speed-up per hit with a cap, paddle motion adding to the angle, push-out along the contact normal.
- A hand-tuned nudge (shifting a score glyph a few pixels) is the polish a declarative text vocabulary would need a per-glyph offset for.
