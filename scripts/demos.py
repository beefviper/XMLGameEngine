# demos.py
# XML Game Engine
# author: beefviper
# date: Dec 18, 2026
#
# Makes an arcade game's attract-mode <demo> by playing it: thirty seconds
# of keys built a second at a time, each second the first of a few random
# tries that, played on, keeps the game going with no life lost a few
# seconds later; when no try works the second before is tried again. The
# game runs headless in xgecli (--keys, --frames, --dump). The demo goes
# into the game file before </game>, and the title gets a timer that plays
# it after ten seconds.
#
#   python3 scripts/demos.py brickbat crumbs      (from the repository)
#
# The same game always gets the same demo: the random numbers start from
# its name. --cli names another xgecli (default output/Release/xgecli).

import argparse
import os
import random
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, 'games')
SECONDS = 30
CHUNK = 1.0
LOOK = 3.0
WAIT = 10
META = {'f11', 'pause', 'escape', 'num1', 'num2', 'numpad1', 'numpad2'}
LIVES = r'<variable name="(?:lives|left|balls|ships|men)">(-?[\d.]+)<'
SCORE = r'<variable name="(?:score|points)">(-?[\d.]+)<'


def keys_of(game):
    """The keys of seat 1 and everyone in the states after the title, but
    those that pause, start or leave a state; letters for a typing game."""
    root = ET.parse(os.path.join(GAMES, 'descriptions', game + '.xml')).getroot()
    keys = []
    for state in root.find('states').findall('state')[1:]:
        inputs = state.find('inputs')
        if inputs is None:
            continue
        each = list(inputs.findall('input'))
        for seat in inputs.findall('seat'):
            if seat.get('number') == '1':
                each += seat.findall('input')
        for one in each:
            tags = {child.tag for child in one}
            if tags & {'pop', 'fullscreen', 'people', 'push', 'reset'}:
                continue
            if 'letters' in tags:
                keys += [c for c in 'etaoinshrdlu' if c not in keys]
                continue
            buttons = ([one.get('button')] if one.get('button') else []) + [b.text.strip() for b in one.findall('button')]
            buttons = [b for b in buttons if not b.startswith(('pad', 'mouse'))]
            if buttons and buttons[0] not in META and buttons[0] not in keys:
                keys.append(buttons[0])
    return keys


def demo_xml(seed, keys, indent='  '):
    lines = [indent + '<demo>', f'{indent}  <seed>{seed}</seed>', f'{indent}  <seconds>{SECONDS}</seconds>']
    lines += [f'{indent}  <{kind} button="{key}">{time:g}</{kind}>' for time, kind, key in keys]
    return '\n'.join(lines + [indent + '</demo>'])


def run(cli, game, seed, keys, until):
    """The moments (each half second) of the game played on these keys."""
    scratch = os.path.join(GAMES, 'descriptions', f'{game}_scratch_demo.xml')
    dump = os.path.join(GAMES, f'{game}_scratch_dump.xml')
    with open(scratch, 'w') as out:
        out.write(demo_xml(seed, keys, '') + '\n')
    try:
        done = subprocess.run([cli, game, '-w', 'none', '-a', 'none', '--keys', scratch, '--frames', str(int(until * 60)),
                               '--dump', dump, '--dump-every', '30'], cwd=GAMES, capture_output=True, text=True)
        if done.returncode != 0:
            raise RuntimeError(done.stdout[-400:])
        with open(dump) as read:
            return read.read().split('<moment>')[1:]
    finally:
        for path in (scratch, dump):
            if os.path.exists(path):
                os.remove(path)


def judge(moments, title):
    """Half seconds in play before the game ended, its lives, its score."""
    play = 0
    for moment in moments:
        state = re.search(r'<state name="([^"]+)"', moment).group(1)
        if state == title and play == 0:
            continue
        if state == title or 'over' in state or state.startswith('end'):
            break
        play += 1
    last = moments[-1]
    return (play, sum(float(v) for v in re.findall(LIVES, last)), sum(float(v) for v in re.findall(SCORE, last)))


def second(keys, rng, start, held):
    """A second of keys: one or two held at a time, for a tenth to half a second each."""
    out, time, now = [], start, set(held)
    while time < start + CHUNK - 1e-6:
        want = set(rng.sample(keys, min(len(keys), rng.choice([0, 1, 1, 2]))))
        out += [(round(time, 3), 'release', k) for k in sorted(now - want)]
        out += [(round(time, 3), 'press', k) for k in sorted(want - now)]
        now, time = want, time + rng.choice([0.1, 0.2, 0.25, 0.5])
    return out, now


def let_go(held, time):
    return [(round(time, 3), 'release', k) for k in sorted(held)]


def make(cli, game, tries=6, budget=600):
    rng = random.Random(game)
    keys = keys_of(game)
    title = ET.parse(os.path.join(GAMES, 'descriptions', game + '.xml')).getroot().find('states').find('state').get('name')
    seed = rng.randrange(1, 10 ** 8)
    start = [(0.5, 'press', 'num1'), (0.567, 'release', 'num1')]
    kept, failed, runs, best = [], {}, 0, (0, [])

    def keys_so_far(seconds):
        return start + [k for chosen, _ in seconds for k in chosen]

    while len(kept) < SECONDS - 1 and runs < budget:
        time = 1.0 + len(kept) * CHUNK
        held = kept[-1][1] if kept else set()
        lives = judge(run(cli, game, seed, keys_so_far(kept) + let_go(held, time), time), title)[1]
        found = None
        for attempt in range(tries):
            runs += 1
            chosen, now = second(keys, rng, time, held)
            on1, now1 = second(keys, rng, time + CHUNK, now)
            on2, now2 = second(keys, rng, time + 2 * CHUNK, now1)
            end = min(SECONDS, time + CHUNK + LOOK)
            seen = judge(run(cli, game, seed, keys_so_far(kept) + chosen + on1 + on2 + let_go(now2, time + 3 * CHUNK), end), title)
            if seen[0] >= int((end - 1.0) * 2) - 1 and seen[1] >= lives:
                if found is None or seen > found[0]:
                    found = (seen, chosen, now)
                if attempt >= 1:
                    break
        if found:
            kept.append((found[1], found[2]))
        else:
            failed[len(kept)] = failed.get(len(kept), 0) + 1
            if kept and failed[len(kept)] <= 3:
                kept.pop()
            else:
                kept.append(second(keys, rng, time, held))
        if len(kept) > best[0]:
            best = (len(kept), list(kept))
    if len(kept) < best[0]:
        kept = best[1]
    end = 1.0 + len(kept) * CHUNK
    played = keys_so_far(kept) + let_go(kept[-1][1] if kept else set(), end)
    return seed, played, judge(run(cli, game, seed, played, SECONDS), title)


def write(game, seed, keys):
    """The demo into the game file before </game> (one it had goes), and its
    title a timer that plays it."""
    path = os.path.join(GAMES, 'descriptions', game + '.xml')
    with open(path, newline='') as read:
        text = read.read()
    newline = '\r\n' if '\r\n' in text else '\n'
    text = re.sub(r'\n  <demo>.*?</demo>\n', '\n', text.replace(newline, '\n'), flags=re.S)
    end = text.rindex('</game>')
    text = text[:end] + demo_xml(seed, keys) + '\n' + text[end:]
    at = text.index('<state name=', text.index('<states>'))
    indent = text[text.rindex('\n', 0, at) + 1:at]
    close = text.index('\n' + indent + '</state>', at)
    body = text[at:close]
    if '<demo />' not in body:
        timer = f'{indent}    <timer><after>{WAIT}</after><demo /></timer>'
        if '\n' + indent + '  <timers>' in body:
            last = body.rindex('\n' + indent + '  </timers>')
            body = body[:last] + '\n' + timer + body[last:]
        else:
            body += f'\n{indent}  <timers>\n{timer}\n{indent}  </timers>'
        text = text[:at] + body + text[close:]
    with open(path, 'w', newline='') as out:
        out.write(text.replace('\n', newline))


def main():
    parser = argparse.ArgumentParser(description='Make each game\'s attract-mode demo by playing it.')
    parser.add_argument('games', nargs='+')
    parser.add_argument('--cli', default=os.path.join(ROOT, 'output', 'Release', 'xgecli'))
    parser.add_argument('--tries', type=int, default=6, help='tries of each second (more for a game that dies easily)')
    parser.add_argument('--budget', type=int, default=600, help='plays at most, for one game')
    options = parser.parse_args()
    for game in options.games:
        seed, keys, (play, lives, score) = make(options.cli, game, options.tries, options.budget)
        write(game, seed, keys)
        print(f'{game}: {play / 2:g} seconds in play, lives {lives:g}, score {score:g}, {len(keys)} key changes')
        if play < 2 * (SECONDS - 5):
            print(f'  {game} ends early: try again with more --tries and --budget', file=sys.stderr)


if __name__ == '__main__':
    main()
