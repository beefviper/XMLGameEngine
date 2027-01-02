# Typing

**Status:** Built. What is still to come of words: [the plan](../plan.md#y-words).

## What was wanted

A name for a table of the best, a guess, an answer. Swarm Dive took three initials in three states, each letter turned up and down and kept as a number, with a piece of text that showed a number as a letter. Nothing longer could be asked for. The author wanted names kept beside scores, and a keyboard of the engine's own for systems that have none.

## What was chosen

- **`<entry>` is a part of an object**, like its `<words>`: the object holds the word, and its text shows it with the same `<word />`. The game says what is wanted (how many letters, which) and what is done with it; how a key changes it is the engine's.
- **`<ask object>` starts it.** An object with an entry is otherwise only a text. So a game chooses when, and can ask again.
- **The word's keys are its own while it is asked for.** Otherwise every letter a game uses would have to be taken away first. Those no word needs (F-keys, Escape, Tab) stay the game's, so giving up is an input like any other. It is asked for in one state: one pushed over it, a pause, has the keys until it is gone.
- **`<done>` holds commands**, as a key does. Whether the word is good enough is a condition in an action it triggers, on the live number `length`.
- **The word is not a number.** `<copy word>` and `<rank>` move it, `<keeps>` keeps it, and no arithmetic touches it: no cutting, no joining.
- **`<place />`** in a text is a table's own row number. It was a `<content>` a row before, so a table could not share one text.
- **`<letter>` is gone.** A letter is a word of one.

Looked at and left: the name `<field>`, which is a field of lines already; a `<cursor>` a game draws itself (a bar under the letter suits every style); letters beyond A to Z, which wait for a game in another language.

## Three ways to enter it

- **Typed**, the default. Most machines have a keyboard.
- **`turned`**, the arcade's: each letter turned through those the word takes. It suits three initials and nothing longer. None is typed there, so W, A, S and D are ways.
- **`panel`**, a keyboard on the screen from the start.

A typed word opens that keyboard by itself when it is asked for with a pad or the mouse, or one of those is pressed: that person's hands are not on the keys. Nothing in a game says so, and every game with a typed word can be played with a pad alone.

`--entry` picks one way for every word, to compare.

## Typed characters are not keys

A game's keys are places on the keyboard: W is above S wherever it is printed. A word needs what is printed. So each window library reports both, a key and then the character it typed, where the system says so. A library that reports none would leave out typing, so all of them do.

Two rules came of having both:

- **The key that asked types nothing.** N asks for a name, and the `n` that comes after it is not its first letter.
- **A key that picked one on the screen's keyboard types nothing either**, or a space would pick a letter and add a space behind it.

A recording keeps keys only. So a character typed is recorded as the keys that type it on a plain keyboard, and plays back the same wherever it was made.

## The keyboard on the screen

Ten keys a row: digits first, then the letters in order, since no one layout is everyone's. It shows only what the word takes. Its cell is as wide as `OK`, its two colors are the style's and black, or white under black letters. Its special keys are signs (`<`, a bar for a space), which need no words of any language.

Enter is done, unless the arrows were used since the last letter: then it picks, as who steers expects.

## The written-out programs

Each has the entry as code of its own. A page takes what the browser says a key types. The C++ program has it in `entry.cpp`, as the engine has it in `game/asking.cpp`, with SFML's typed characters. Each game's way is one line of numbers beside its other constants. What both do not write is in [the plan](../plan.md#g-the-generators-gaps).
