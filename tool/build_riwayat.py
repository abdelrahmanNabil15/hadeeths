"""Builds assets/quran/quran-warsh.txt and quran-qalun.txt.

    python -I tool/build_riwayat.py <fonts-dir> <words-dir> <out-dir>

<fonts-dir>  the King Fahd Complex's texts from github.com/nuqayah/qpc-fonts (text-mushafs):
             UthmanicWarsh_V21_text.json and UthmanicQaloun_V21_text.json. Every word comes from here.
<words-dir>  t_<riwayah>_<sura>.json from https://api.mp3quran.net/v4/surahs/<sura>/text?riwayah=<riwayah>
             for hafs_an_asim, warsh_an_nafi and qalun_an_nafi. Used only to tell which Hafs verse a word
             belongs to, and where verses end.

Fails unless the words, put back together, are the Complex's file character for character. Then the one
verse number its file has stuck to a word (Warsh 16:123) is taken off: the app draws the numbers. Record the
new size and fingerprint in lib/app/quran_wiring.dart (dart run tool/quran_fingerprint.dart <file>).
"""
import collections
import json
import pathlib
import re
import sys

fonts, words_dir, out_dir = map(pathlib.Path, sys.argv[1:])
READINGS = (('UthmanicWarsh_V21', 'warsh_an_nafi', 'warsh', 'Warsh', 'Warsh'),
            ('UthmanicQaloun_V21', 'qalun_an_nafi', 'qalun', 'Qalun', 'Qaloun'))
LETTER = re.compile('[ء-ي]')
DIGITS = re.compile('[\u0660-\u0669]+')


def verses(riwayah, sura):
    path = words_dir / f't_{riwayah}_{sura}.json'
    return json.loads(path.read_text('utf8'))['data']['ayahs']


hafs = {word[3]: (sura, ayah) for sura in range(1, 115)
        for ayah, words in verses('hafs_an_asim', sura) for word in words}

for source, riwayah, name, who, font in READINGS:
    rows = [r[0].split() for r in json.loads((fonts / f'{source}_text.json').read_text('utf-8-sig'))]
    places = collections.OrderedDict()
    row, tokens = 0, []
    for sura in range(1, 115):
        last = None
        for ayah, words in verses(riwayah, sura):
            if not tokens:
                tokens, row = list(rows[row]), row + 1
            for word in words:
                signs = []
                while tokens and not LETTER.search(tokens[0]):
                    signs.append(tokens.pop(0))
                if not tokens:
                    # The Complex writes as one word what the other source has as two (27:20, 36:21).
                    assert (sura, ayah) in ((27, 20), (36, 21)), (sura, ayah)
                    continue
                last = hafs.get(word[3]) or last
                places.setdefault(last, []).extend(signs + [tokens.pop(0)])
            while tokens and not LETTER.search(tokens[0]):
                places[last].append(tokens.pop(0))
            places[last].append(f'#{ayah}')
            # Only Warsh 16:123 and 124 share a row.
            assert not tokens or (sura, ayah) == (16, 123), (sura, ayah, tokens)
    back = [w for words in places.values() for w in words if w[0] != '#']
    assert back == [w for r in rows for w in r] and row == len(rows)
    assert sorted(places) == list(places) and len(places) == 6235
    stuck = [(at, i) for at, words in places.items() for i, w in enumerate(words) if DIGITS.search(w)]
    assert stuck == ([((16, 123), len(places[16, 123]) - 2)] if name == 'warsh' else []), stuck
    for at, i in stuck:
        places[at][i] = DIGITS.sub('', places[at][i])
    head = f'''# The Quran in the reading of {who} from Nafi, in the words and spelling of the King Fahd Glorious
# Quran Printing Complex (KFGQPC {font} Uthmanic Script 2.1, github.com/nuqayah/qpc-fonts), unchanged.
# One line per verse of the Hafs count, so that places in the app stay the same in every reading:
# sura|Hafs verse|words, with #n where verse n of this reading's own count (Madani, 6214) ends.
# (1:1), the basmala, is not counted in this reading and has no line. Drawn with the font of the same name.
'''
    body = ''.join(f'{s}|{v}|{" ".join(w)}\n' for (s, v), w in places.items())
    (out_dir / f'quran-{name}.txt').write_bytes((head + body).encode())
