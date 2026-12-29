"""Builds assets/quran/differences-warsh.txt and differences-qalun.txt: the words that differ from Hafs.

    python -I tool/build_riwaya_differences.py <words-dir> [<review-file>]

Compares the texts in assets/quran word by word, each written as it is said (`say`), and sorts what is
left (`judge`): `r`, another word or form (maliki / maaliki), or `b`, the same word said another way (a
hamza eased, a leaning a, a joined mim). Signs that only one print uses are not differences. What the
print does not show (the light ra, the heavy lam, how long a madd is held) cannot be found here.

<words-dir>    t_<riwayah>_<sura>.json, as for tool/build_riwayat.py. Used only to count the words of
               each verse as the word timings do.
<review-file>  if given, every pair with its rule and places, as JSON, for a scholar to look over.

A line is `sura|Hafs verse|items`; an item is `<word><r or b>`, the word counted from 0 in the place's line,
then only where it is not the same: `@<first>+<more>` the Hafs words in its place, `#<n>+<more>` and
`~<n>+<more>` where the timings of the reading and of Hafs have them, from 1. Record the new size and
fingerprint in lib/app/quran_wiring.dart.
"""
import collections
import difflib
import json
import pathlib
import re
import sys

WORDS = pathlib.Path(sys.argv[1])
ASSETS = pathlib.Path(__file__).resolve().parent.parent / 'assets/quran'
LETTER = re.compile('[ء-غف-يٱ]')


def lines(name):
    for line in (ASSETS / name).read_text('utf8').splitlines():
        if line and line[0] != '#' and line.count('|') == 2:
            sura, verse, words = line.split('|')
            yield (int(sura), int(verse)), words.split(' ')


def timed(riwayah):
    """How many words the timings give each verse."""
    return {(s, ayah): len(words) for s in range(1, 115) for ayah, words in
            json.loads((WORDS / f't_{riwayah}_{s}.json').read_text('utf8'))['data']['ayahs']}


HAFS = {place: [w for w in words if LETTER.search(w)] for place, words in lines('quran-uthmani.txt')}
for (sura, verse), words in HAFS.items():
    if verse == 1 and sura not in (1, 9):
        del words[:4]  # the basmala

V='\u064e\u064f\u0650'; TN='\u064b\u064c\u064d'; S='\u0651'; A,U,I_='\u064e','\u064f','\u0650'
OPEN=re.compile('^[الميسركهطحقنعص]+$')
def say(t,hafs):
    t=re.sub('[\u200f\u0640\u06d6-\u06dc\u06de\u06e9]','',t)
    if not hafs:
        t=re.sub('ا?([َُِ])(ا?)\u06e2$',lambda m:TN[V.index(m[1])]+('ا' if m[0][0]=='ا' or m[2] else ''),t)
        t=re.sub('([َُِ])\u06e2$',lambda m:TN[V.index(m[1])],t)
        t=t.replace('أ\u0653','ءَا').replace('آ','ءَا' )
    t=re.sub('[\u06e2\u06ed\u0653]','',t)
    t=t.translate({0x657:0x64b,0x65e:0x64c,0x656:0x64d,0x6d2:0x64a,0x649:0x64a,0x6e5:0x648,0x6e6:0x64a,0x6e7:0x64a,0x6e8:0x646})
    if hafs:
        t=re.sub('[او]\u06df','',t).replace('ا\u06e0','ا').replace('\u06df','')
        t=re.sub('\u0671['+V+']?','W',t); t=re.sub('[\u06ec\u06eb]','~',t).replace('\u06ea','I').replace('\u06e3','')
        t=re.sub('(?<=.)W','ا',t)
    else:
        t=re.sub('ا['+V+'][\u06ec\u06ea\u06df]','W',t)
        t=t.replace('ا\u0652','').replace('\u06ec','~').replace('\u06df','~').replace('\u06ea','I')
        t=re.sub('[\u0661-\u0663]','',t)
        # The leaning mark stands for the vowel too.
        t=re.sub('(?<=[\u0650\u0652\u0670])ي(?=\u0670I|I\u0670)','ي\u064e',t)
        t=t.replace('أُو\u0652','أُ'); t=re.sub('^ا~و\u0652ل','ا~ل',t)
    t=t.replace('\u0652','')
    t=re.sub('[اويى]?[\u0654\u0655]','ء',t); t=re.sub('[أإؤئ]','ء',t)
    t=re.sub('(\u064e?)[اوي]?(I?)\u0670(I?)',lambda m:'\u064eا'+(m[2] or m[3]),t)
    t=re.sub('I(?=ا)','I\u064e',t); t=re.sub('(ء|ر'+S+'?)Iءَ?I?َ?ا',r'\1IَءَIا',t)
    t=re.sub('(['+TN+'])[اي]',r'\1#',t); t=re.sub('[اي](['+TN+'])(?!#)',r'\1',t).replace('#','')
    t=re.sub('طت'+S,'طت',t).replace('ءَيِيّ','ءَيّ').replace('ءَييّ','ءَيّ')
    t=re.sub('^(.)'+S,r'\1',t)
    t=re.sub('^((?:[وف]َ(?=[بك]))?[وفبكء]?['+V+']?[Wا]?ل['+V+']?ل?)'+S+'?َ?(?=(?:ذ[َِ]|ت[ِي]|اتِ|اـ?ءِ|يل|ه[ُِ]))',r'\1',t)
    return t
def judge(h,x,hn,xn,xp):
    """[h] and [x] are the word in both, [hn] and [xn] the ones after them, [xp] the one before."""
    if OPEN.match(re.sub('[^ء-ي]','',h)) and not re.search('['+V+TN+S+']',h) : return (2,'imala') if '\u06ea' in x else (0,'')
    a,b=say(h,True),say(x,False)
    got=set()
    ini=lambda t:re.match('^[^\u064b-\u0652\u0670]\u0651',re.sub('[\u200f\u0640]','',t)) is not None
    if ini(x) and not ini(h) and x.lstrip('\u200f')[0] not in 'يونمرل': got.add('idgham')
    if a==b: return (2,'idgham') if got else (0,'')
    if re.search('(?<!^)(?<!^ا['+V+'])\u06ea(?=[اىيء]|[ىي]?[\u0670])',re.sub('[\u200f\u0640\u06d6]','',x)): got.add('imala')
    a,b=a.replace('I',''),b.replace('I','')
    if re.match('ء[َ]ء',a) and re.sub('^[ءاW~]+','',b)==re.sub('^[ء]','',a[2:]): return 1,'question'
    if re.match('ء[َ]ء',a) and re.sub('^[ءاW~]+','',b)==re.sub('^[ء]?['+V+']','',a[2:]) and not '\u06df' in x and 'آ' not in x and 'َٰ' not in x[:5]: return 1,'question'
    sk=lambda t:re.sub('[^ء-ي]','',t)
    if 'ٰتِى' in h and sk(b).endswith('لتي'): return 0,''
    if a==b.replace('تَاءخِرُ','تَءخِرُ').replace('ءَلان','لءَان') or sk(h)=='جدلا' or h=='ٱهْتَدَىٰ' and x.startswith('اِ۪هْتَدَى'): return (2,'+'.join(sorted(got))) if got else (0,'')
    if h.startswith('عِوَجَا'): return 0,''
    # A hamza with no vowel, which this print of Qalun writes without the sign for that.
    if '\u0640\u0654\u0652' in h and '\u0670\u0654' in x:
        if a==say(x.replace('\u0670\u0654','\u0654\u0652'),False): return 0,''
    # The second of two hamzas in two words, eased.
    if re.match('ء\u064eا(لِهَةً|يَةً)',h) and x.startswith('ا\u06df'): return 2,'hamza'
    # al-an, al-ula after a tanween, and allai: the hamza is dropped or its vowel moved.
    if re.search('\u0671لْ\u0640\u0654\u064e\u0640\u0670ن|\u0671لْأُولَىٰ|\u0671ل\u0651\u064e\u0640\u0670\u0653\u0640\u0654',h): return 2,'+'.join(sorted(got|{'hamza'}))
    # What can be at the end or inside, and what it is called; then whether that is all, but for hamzas.
    c=[(a,b,set())]
    def also(f):
        for a1,b1,g in list(c):
            z=f(a1,b1)
            if z: c.append((z[0],z[1],g|{z[2]}))
    also(lambda a,b:(re.sub('مُ$','م',a),b[:-2],'mim') if re.search('مُو$',b) and re.search('مُ?$',a) else None)
    also(lambda a,b:(re.sub('ه['+V+'][وي]?$','ه',a),re.sub('ه['+V+'][وي]?$','ه',b),'ha') if re.search('ه['+V+'][وي]?$',a) and re.search('ه['+V+'][وي]?$',b) and a[-2:]!=b[-2:] and (a[-1] in 'وي')!=(b[-1] in 'وي') else None)
    bare=lambda w:w is not None and re.match('^ا(?!['+V+'][\u06ec\u06ea\u06df])',w.lstrip('\u200f'))
    also(lambda a,b:(a,b[:-1],'ya') if a.endswith('ي') and b.endswith('يَ') else None)
    also(lambda a,b:(a[:-1],b,'ya') if a.endswith('يَ') and b.endswith('ي') else None)
    also(lambda a,b:(a,b[:-1],'naql') if b[-1] in V and a and a[-1] not in V+TN and (bare(xn) or hn and re.match('^[أإءآ]',hn)) else None)
    also(lambda a,b:(a[:-1],b[:-1],'join') if a[-1:]=='ِ' and b[-1:]=='ُ' and hn and hn[0]=='\u0671' and sk(a).strip('Wا') in JOIN else None)
    also(lambda a,b:(a,b[:-1],'ya') if b.endswith('ِي') and a.endswith('ِ') else None)
    also(lambda a,b:(a,b[:-2],'ya') if b.endswith('ِي') and not a.endswith(('ِ','ي')) else None)
    also(lambda a,b:(a[:-1],b,'ya') if a.endswith('ِي') and b.endswith('ِ') else None)
    also(lambda a,b:(re.sub('^([وفل]َ|ثُمَّ)?ه[ُِ]([وي]َ)$',r'\1ه\2',a),b,'huwa') if re.match('^([وفل]َ|ثُمَّ)?ه[ُِ][وي]َ$',a) and re.match('^([وفل]َ|ثُمَّ)?ه[وي]َ$',b) else None)
    also(lambda a,b:(a,re.sub('([ذدث])ت'+S,r'\1ت',b),'idgham') if re.search('[ذدث]ت'+S,b) and not re.search('[ذدث]ت'+S,a) else None)
    also(lambda a,b:(re.sub('(?<=[ء-ي])['+V+']','',a,count=1) if a[:1]!='ي' else a.replace('هِ','ه'),re.sub('(?<=[سه])~','',b),'ishmam') if re.search('[سه]~',b) else None)
    for a1,b1,g in sorted(c,key=lambda z:len(z[2])):
        if a1==b1: return 2,'+'.join(sorted(got|g))
    for a1,b1,g in sorted(c,key=lambda z:len(z[2])):
        if 'ء' in a1 and hamza(a1,b1): return 2,'+'.join(sorted(got|g|{'hamza'}))
    if re.match('^[وف]?[َ]?ءَا(ل|ي)',a) and b.replace('ا~','ءَا',1)==a: return 2,'hamza'
    if re.sub('^(ءَ)ا(?=ءِ)',r'\1',b)==a: return 2,'hamza'
    if 'نبي' in sk(a) and 'نبء' in sk(b): return 2,'nabi'
    nb=lambda t:re.sub('[ءياو'+V+S+']','',t)
    if re.search('نبي|نبو',sk(a)) and b.count('ء')>a.count('ء') and nb(a)==nb(b): return 2,'nabi'
    return 1,'+'.join(sorted(got))
JOIN={'ن','ءن','ون','ل','ءل','قل','ءون','من','فمن','لكن','ولكن','ولاكن','لاكن','و','ءو','قد','ولقد','لقد','قالت','وقالت','وءن','ءنء','فءن','ف'}
def hamza(a,b):
    """Whether [b] is [a] with hamzas dropped, eased or turned into the letter of the vowel before."""
    b=b.replace('iW','W')
    def go(i,j):
        if i==len(a): return j==len(b)
        if j<len(b) and a[i]==b[j] and go(i+1,j+1): return True
        if a[i]=='ء':
            v=a[i+1] if i+1<len(a) and a[i+1] in V else ''
            for n in (0,1):
                if n and not v: continue
                for y in ('','ا','و','ي','~','ا~','و~','ي~','W','وّ','يّ','َا','َا~','اَا','اَا~','ا~َا','~و','ا~و','اا~','َاا~'):
                    for vv in (('',) if not n else ('',v,v+'ا',v+'و',v+'ي')):
                        z=y+vv
                        if b.startswith(z,j) and go(i+1+n,j+len(z)): return True
        return False
    return go(0,0)

# Where words are written together, or one is not there: the words of the reading, those of Hafs, the kind.
SPECIAL = {
    (15, 7): {0: (0, 1, 0), 1: (2, 0, None)},
    (27, 20): {3: (3, 1, 2)},
    (36, 22): {0: (0, 1, 0)},
    (40, 26): {12: (12, 1, 1)},
    (57, 24): {},
    (72, 16): {},
}


def aligned(place, x):
    """For each word of the reading: the first Hafs word in its place, how many more, and its kind if known."""
    h = HAFS[place]
    if len(h) == len(x):
        return [(i, 0, None) for i in range(len(x))]
    bare = lambda w: re.sub('[^ء-ي]', '', w).replace('أ', 'ء').replace('إ', 'ء')
    said = lambda ws, hafs: [re.sub('[ءاوي]', '', bare(say(w, hafs))) for w in ws]
    out = [None] * len(x)
    for tag, i, j, m, n in difflib.SequenceMatcher(None, said(h, True), said(x, False), False).get_opcodes():
        if tag == 'equal' or j - i == n - m:
            for k in range(n - m):
                out[m + k] = (i + k, 0, None)
        elif n > m:
            for k in range(m, n):
                out[k] = (i, j - i - 1, 0)
    for k, v in SPECIAL[place].items():
        out[k] = v
    if place == (57, 24):  # Hafs has a word more
        at = next(k for k, v in enumerate(out) if v[0] and out[k - 1][0] == v[0] - 2)
        out[at] = (out[at][0] - 1, 1, 1)
    return out


def more(n):
    return f'+{n}' if n else ''


review = {}
hafs_timed = timed('hafs_an_asim')
for name in ('warsh', 'qalun'):
    text = dict(lines(f'quran-{name}.txt'))
    counts = timed(f'{name}_an_nafi')
    order = list(text)
    flat = {p: [w for w in ws if w[0] != '#' and LETTER.search(w)] for p, ws in text.items()}
    # Each word's own verse, and its place in it.
    own, verse, seen = {}, 1, 0
    for place in order:
        if place[1] == 1 or place == (1, 2):
            verse, seen = 1, 0
        i = 0
        for w in text[place]:
            if w[0] == '#':
                verse, seen = int(w[1:]) + 1, 0
            elif LETTER.search(w):
                seen += 1
                own[place, i] = (verse, seen)
                i += 1
    lengths = collections.Counter()
    for (place, i), (v, n) in own.items():
        lengths[place[0], v] = max(lengths[place[0], v], n)
    out, tally, pairs = [], collections.Counter(), {}
    for at, place in enumerate(order):
        x, items = flat[place], []
        follow = order[at + 1] if at + 1 < len(order) and order[at + 1][0] == place[0] else None
        spots = aligned(place, x)
        for i, (first, extra, kind) in enumerate(spots):
            h = HAFS[place]
            hn = h[first + extra + 1] if first + extra + 1 < len(h) else HAFS[follow][0] if follow else None
            xn = x[i + 1] if i + 1 < len(x) else flat[follow][0] if follow else None
            rule = ''
            if kind is None:
                kind, rule = judge(h[first], x[i], hn, xn, None)
            if not kind:
                continue
            tally[kind] += 1
            verse, n = own[place, i]
            item = f"{i}{' rb'[kind]}"
            if (first, extra) != (i, 0):
                item += f'@{first}{more(extra)}'
            if lengths[place[0], verse] != counts[place[0], verse]:
                # Only (27:20) and (36:21): `ma li`, one word here, two there.
                joined = next(k for (p, k), (v, _) in own.items()
                              if p[0] == place[0] and v == verse and re.search('^و?َ?مَالِ', x[k] if p == place else ''))
                m = own[place, joined][1]
                if n >= m:
                    item += f'#{n + (n > m)}{more(int(n == m))}'
            if len(h) != hafs_timed[place]:
                # Only (15:7): `law ma`, two words here, one there.
                item += f'~{max(1, first)}{more(extra)}'
            items.append(item)
            pair = pairs.setdefault((' '.join(h[first:first + extra + 1]), re.sub('[\u06d6\u200f]', '', x[i]), kind, rule), [])
            pair.append([*place, verse])
        if items:
            out.append(f'{place[0]}|{place[1]}|' + ' '.join(items))
    who = name.capitalize()
    (ASSETS / f'differences-{name}.txt').write_text(
        f"# The words of the reading of {who} that differ from Hafs, found by comparing the app's two texts\n"
        '# (tool/build_riwaya_differences.py, where the format is). NOT YET REVIEWED BY A SCHOLAR.\n'
        + '\n'.join(out) + '\n', 'utf8', newline='\n')
    review[name] = [[*k, v] for k, v in pairs.items()]
    print(name, 'other words', tally[1], 'said another way', tally[2], 'pairs', len(pairs), 'places', len(out))
if len(sys.argv) > 2:
    pathlib.Path(sys.argv[2]).write_text(json.dumps(review, ensure_ascii=False), 'utf8')
