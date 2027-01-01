# The methods compared

**Status:** Built. What the methods are: [two physics](65-two-physics.md), [finding a way](66-finding-a-way.md). Reference: [two physics](../reference/engine.md#two-physics).

Every shipped game under every method: what a frame costs, and what plays differently.

## Where a method is written

It follows from what the method changes.

- **It changes the game,** so it is the game's own, and named in its file: which random numbers make its map, how far a moon drifts.
- **It changes only the cost.** Then the file may name it, and a program or a [target](../plan.md#3c-targets-with-limits) may take another.

Either way the usual one is used when nothing is said, and `xgecli` can play any game by another, to compare.

## What it says

- **Finding what is near matters more than which physics.** The sorted list alone takes a third off the usual game's hard sums; small steps in whole numbers a quarter.
- **The two add up.** Whole numbers with the sorted list take 42% off, and more where there is much to look at: Scaffold goes from 18,314 to 699, Short Order from 1,282 to 83.
- **The sorted list is free.** The same boxes meet in the same order, so nothing plays differently. It is the default.
- **A grid pays only in a crowd.** Putting things in cells is dividing. 21 of the 47 games are no cheaper with it, and every one does better with the list.
- **Which physics hardly shows.** Playing the same swept game at 120 frames a second instead of 60 changes more games than any small steps do.

## What each saves

A hard sum is a multiply, a divide or a square root of numbers with a fraction. These are of moving and finding touches, against swept with every pair looked at, for the middle one of the 47 games that take more than a hundred of them a frame.

| | Hard sums, usual frame | Worst frame | Adds, usual frame | Comparisons, usual frame |
|---|---|---|---|---|
| Stepped | 17% fewer | 23% fewer | 1% more | 28% more |
| Whole | 24% fewer | 29% fewer | 2% more | 10% more |
| Grid | 6% fewer | 9% fewer | 6% more | 1% fewer |
| Sorted | 33% fewer | 22% fewer | 3% more | 4% fewer |
| Stepped and sorted | 35% fewer | 38% fewer | 2% more | 16% more |
| Whole and sorted | 42% fewer | 42% fewer | 12% more | 1% fewer |

Sums in whole numbers are not counted, so Whole is a little dearer than it looks ([what each costs](65-two-physics.md#what-each-costs)). The other 41 games, boards and cards mostly, hardly move anything.

**The searches** do no sums with a fraction that differ but Dijkstra's, whose steps have a price. What tells them apart is the tiles they look at: 6% to 28% as many with A\* in five of the six games that search ([the table](66-finding-a-way.md#what-each-costs)).

## What plays differently

Of the 88 games 60 have a demo: the keys of one play, with their times. Each was played for 29 seconds from its own keys and seed, and where everything was, how it looked and what was scored was compared ten times a second.

| Against swept, 60 frames a second | Games that part |
|---|---|
| Grid, sorted list | none: the same to the last digit |
| Dijkstra, A\*, shared map, in the six games that search | none: the same to the last digit |
| Stepped, whole | the same 11 |
| Swept, 120 frames a second | 22, with 8 of those 11 |

In the other 49 nothing is ever more than a pixel off, nor a point.

The 11 are Baseline, Brickbat, Cellar Pests, Embers, Hailword, Mossworm, Pinball, Prism Fall 2, Ravine, Sunwell and Volley. All begin alike: **a touch is met a frame sooner or later, or a graze is missed,** and the play goes its own way from there.

- **A graze.** In Embers a pail catches an ember by its very edge when swept. With small steps it slips by and falls.
- **A catch in the air.** In Ravine the explorer takes the second rope, or has just passed it. The jump was that close.
- **The next frame.** In Mossworm a seed meets the third piece of the worm in one frame, or the second in the next, so it splits elsewhere.
- **Who is asked, and when.** A computer player in Volley and Baseline looks at a ball a hair elsewhere and presses a frame later. The next random number then goes to something else.

None breaks a rule of its game, so they are noted and left (the author).

## Game by game

Hard sums a frame in moving and finding touches, the mean and then the worst frame. A 20 second play each by the computer and by random keys, 60 frames a second. With small steps a play may go another way, so a few in a hundred either way is chance.

| Game | Swept | Stepped | Whole | Grid | Sorted | Whole and sorted |
|---|---|---|---|---|---|---|
| Scaffold | 18,314 · 56,054 | 12,031 · 36,160 | 12,008 · 36,089 | 4,188 · 10,085 | 1,174 · 6,489 | 699 · 2,598 |
| Comet Run | 6,696 · 21,601 | 4,972 · 13,388 | 4,561 · 12,481 | 5,797 · 20,487 | 5,088 · 19,699 | 3,645 · 10,337 |
| Cellar Pests | 5,392 · 11,836 | 3,806 · 7,783 | 3,773 · 8,048 | 1,981 · 4,311 | 1,516 · 3,775 | 1,177 · 3,031 |
| Lily Run | 3,378 · 7,464 | 2,262 · 4,960 | 2,126 · 4,752 | 3,482 · 7,127 | 3,231 · 6,822 | 2,075 · 4,382 |
| Ravine | 2,421 · 198,777 | 2,197 · 198,150 | 2,161 · 198,165 | 2,420 · 198,775 | 2,364 · 198,691 | 2,127 · 198,115 |
| Hedgehop | 2,357 · 6,000 | 1,680 · 3,734 | 1,557 · 3,559 | 2,177 · 5,550 | 1,950 · 5,290 | 1,353 · 3,181 |
| Sapper | 2,053 · 4,662 | 1,242 · 2,464 | 1,236 · 2,447 | 979 · 1,634 | 78 · 366 | 58 · 153 |
| Snow House | 1,811 · 4,181 | 1,491 · 3,357 | 1,419 · 3,249 | 1,843 · 4,005 | 1,727 · 3,851 | 1,384 · 3,035 |
| Speedway | 1,623 · 6,031 | 1,193 · 4,809 | 1,179 · 4,758 | 813 · 3,976 | 264 · 3,260 | 252 · 2,931 |
| Short Order | 1,282 · 6,580 | 788 · 3,000 | 774 · 2,936 | 1,122 · 3,150 | 118 · 1,946 | 83 · 666 |
| Burrow | 1,274 · 5,154 | 805 · 2,873 | 790 · 2,858 | 1,493 · 2,317 | 45 · 327 | 56 · 251 |
| Flak Lanes | 1,112 · 2,714 | 858 · 1,854 | 792 · 1,742 | 1,089 · 2,575 | 998 · 2,475 | 723 · 1,574 |
| Brickbat | 993 · 2,397 | 618 · 1,490 | 612 · 1,473 | 808 · 1,078 | 45 · 162 | 45 · 139 |
| Crumbs | 974 · 3,903 | 616 · 2,423 | 605 · 2,392 | 882 · 2,137 | 98 · 441 | 87 · 302 |
| Prism Fall 2 | 911 · 2,977 | 888 · 3,552 | 772 · 3,447 | 1,084 · 3,171 | 815 · 2,597 | 745 · 3,021 |
| Swarm Dive | 908 · 5,087 | 836 · 3,755 | 713 · 3,488 | 1,171 · 5,063 | 696 · 4,459 | 648 · 3,164 |
| Tin Row | 778 · 1,743 | 645 · 1,267 | 574 · 1,170 | 953 · 1,998 | 828 · 1,831 | 629 · 1,258 |
| Void Drift | 765 · 7,154 | 671 · 6,345 | 639 · 6,276 | 712 · 6,966 | 660 · 6,882 | 570 · 6,043 |
| Robot Halls | 747 · 3,898 | 485 · 2,110 | 461 · 2,091 | 315 · 782 | 43 · 340 | 45 · 281 |
| Hive Breaker | 702 · 2,864 | 725 · 2,350 | 604 · 2,147 | 660 · 2,647 | 365 · 2,227 | 405 · 1,625 |
| Mossworm | 641 · 3,893 | 396 · 2,371 | 394 · 2,347 | 740 · 1,273 | 28 · 439 | 30 · 277 |
| Junk Storm | 620 · 2,731 | 564 · 2,426 | 532 · 2,374 | 620 · 2,699 | 563 · 2,583 | 502 · 2,256 |
| Wicket | 604 · 989 | 393 · 625 | 382 · 614 | 514 · 939 | 37 · 215 | 44 · 156 |
| Tank Duel | 593 · 9,782 | 539 · 9,622 | 532 · 9,608 | 510 · 9,622 | 435 · 9,538 | 429 · 9,434 |
| Sunwell | 581 · 57,238 | 498 · 35,683 | 487 · 35,642 | 575 · 57,247 | 546 · 57,219 | 465 · 35,655 |
| Sub Hunt | 550 · 2,727 | 531 · 1,987 | 485 · 1,884 | 439 · 2,261 | 349 · 2,101 | 332 · 1,356 |
| Prism Fall | 510 · 2,076 | 539 · 1,767 | 526 · 1,716 | 660 · 1,879 | 394 · 1,528 | 484 · 1,288 |
| Homefold | 504 · 1,511 | 460 · 1,177 | 437 · 1,124 | 402 · 1,301 | 340 · 1,209 | 327 · 896 |
| Dockside | 466 · 944 | 391 · 679 | 361 · 633 | 313 · 765 | 234 · 664 | 215 · 451 |
| Rockfall | 456 · 1,150 | 396 · 892 | 356 · 832 | 342 · 914 | 246 · 782 | 236 · 596 |
| Dark Manor | 341 · 1,590 | 218 · 724 | 213 · 715 | 771 · 974 | 14 · 74 | 22 · 67 |
| Pinball | 323 · 36,844 | 304 · 72,939 | 291 · 72,940 | 333 · 36,810 | 245 · 36,702 | 241 · 72,940 |
| Updraft | 319 · 1,200 | 225 · 759 | 215 · 723 | 208 · 671 | 93 · 507 | 80 · 318 |
| Puddle Pop | 297 · 714 | 299 · 657 | 284 · 634 | 331 · 779 | 278 · 695 | 279 · 637 |
| Cannon Hill | 288 · 1,607 | 243 · 1,568 | 221 · 1,572 | 315 · 1,661 | 287 · 1,609 | 223 · 1,590 |
| Touchdown | 288 · 7,134 | 292 · 7,084 | 286 · 7,055 | 298 · 7,146 | 264 · 7,102 | 271 · 7,035 |
| Sky Shield | 287 · 978 | 230 · 818 | 213 · 755 | 195 · 860 | 118 · 752 | 118 · 633 |
| Putt Park | 223 · 9,083 | 225 · 9,008 | 224 · 8,972 | 246 · 9,109 | 221 · 9,073 | 224 · 8,970 |
| Picnic | 220 · 970 | 220 · 772 | 202 · 727 | 155 · 624 | 99 · 513 | 107 · 421 |
| Night Wings | 200 · 987 | 161 · 775 | 144 · 717 | 202 · 930 | 156 · 827 | 126 · 609 |
| Lampkeeper | 188 · 648 | 155 · 498 | 141 · 458 | 157 · 434 | 61 · 302 | 67 · 256 |
| Vine Run | 181 · 479 | 157 · 414 | 151 · 387 | 158 · 427 | 86 · 335 | 89 · 303 |
| Hailword | 157 · 354 | 124 · 268 | 113 · 247 | 94 · 228 | 30 · 144 | 41 · 129 |
| Slyfoot | 150 · 473 | 119 · 344 | 113 · 328 | 176 · 356 | 52 · 199 | 55 · 166 |
| Cue Ball | 142 · 220 | 144 · 204 | 142 · 186 | 273 · 366 | 139 · 210 | 140 · 184 |
| Coral Keep | 134 · 975 | 130 · 857 | 119 · 824 | 176 · 878 | 108 · 759 | 104 · 680 |
| Baseline | 128 · 289 | 120 · 254 | 110 · 231 | 139 · 323 | 113 · 279 | 103 · 229 |

- **Ravine, Sunwell and Pinball** are worst where drawn pixels are compared, in a rare frame. What is near is no help there. Small steps take a third off in Sunwell and double it in Pinball, searching for the moment.
- **Cue Ball and Putt Park** save nothing: round things among a few others are looked at closely by all.

## To do it again

- **The sums:** [`xgecount`](../reference/engine.md#counting-the-work), with `1 20 0.0166667` after the methods. `pairs` is what stands beside Swept, Stepped and Whole above.
- **The plays:** `xgecli embers --keys descriptions/embers.xml --frames 1740 --physics stepped --dump out.xml --dump-every 6`, once for each method, and the files compared. `--log` in place of `--dump` says which touch was the first to differ.
