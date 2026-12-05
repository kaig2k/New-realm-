"""Writes just the gilded monsters into src/realm/BossArt.as (a quick alternative to the full build.py run)."""
import os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
import gilded_monsters as g

path = os.path.join(os.path.dirname(__file__), '..', '..', 'src', 'realm', 'BossArt.as')
src = open(path).read()
head, rest = src.split('public static const ART:Object = {\n', 1)
body, tail = rest.split('\n\t\t};', 1)
lines = body.split(',\n')
names = [l.strip().split(':', 1)[0] for l in lines]
for n in g.NAMES:
    frames, pal = g.build(n)
    line = ('\t\t\t' + n + ': [[' + ', '.join('[' + ', '.join('"' + r + '"' for r in f) + ']' for f in frames) + '], {' +
            ', '.join('"%s": 0x%06x' % (k, v) for k, v in pal.items()) + '}, ' + str(g.SCALE) + ']')
    if n in names: lines[names.index(n)] = line
    else: lines.append(line); names.append(n)
open(path, 'w').write(head + 'public static const ART:Object = {\n' + ',\n'.join(lines) + '\n\t\t};' + tail)
print(len(g.NAMES), 'gilded monsters written')
