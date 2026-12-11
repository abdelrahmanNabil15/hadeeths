"""Builds assets/adhkar/adhkar.json, the adhkar the app ships with.

Run from the repository root: python3 -I tool/build_adhkar.py

Sources (both MIT; the texts are from "Hisn al-Muslim" by Sa'id ibn Ali ibn Wahf al-Qahtani):
- Morning and evening: Seen-Arabic/Morning-And-Evening-Adhkar-DB (separate morning and evening
  wording, repeat counts, virtue, takhrij, English translation).
- After the prayer, before sleeping, on waking: YousefAsalya/Islamic-Pro-azkar-API.

Both are pinned to a commit, so the output only changes when the pins do. The Arabic is copied as
published. The only edits are mechanical and listed here:
- the outer (( )) or ( ) around a dhikr is removed, and an instruction written after it, such as
  (ثلاث مرات) or بعد السلام من صلاة الفجر, is moved to "note" word for word;
- runs of spaces are collapsed and the tatweel used to stretch a word is dropped;
- where Islamic-Pro's count disagrees with the instruction in the book's own text, the count follows
  the text (see COUNT_FIXES; none at the current pins).
"""

import json
import re
import urllib.request

SEEN = 'https://raw.githubusercontent.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/39d422fb3e3a6608b47a8f4e1040543220bfd215/'
PRO = 'https://raw.githubusercontent.com/YousefAsalya/Islamic-Pro-azkar-API/d793023e3b69c91674023f692425950c8ebbb64d/data/'

# Islamic-Pro category ids.
PRO_CATEGORIES = {'afterPrayer': 25, 'sleep': 28, 'waking': 1}

# (category, item id) -> count, where the dataset's count contradicts the text it carries.
COUNT_FIXES = {}


def fetch(url):
    with urllib.request.urlopen(url) as response:
        return json.loads(response.read().decode('utf-8'))


def tidy(text):
    text = text.replace('ـ', '')
    return re.sub(r'\s+', ' ', text).strip()


def split_note(text):
    """((dhikr)) note  ->  (dhikr, note); ( dhikr )  ->  (dhikr, '')."""
    text = tidy(text)
    if text.startswith('((') and '))' in text:
        end = text.rindex('))')
        body, note = text[2:end], text[end + 2:]
        note = note.strip(' .،')
        return tidy(body), tidy(note)
    if text.startswith('(') and text.endswith(')') and text.count('(') == 1:
        return tidy(text[1:-1]), ''
    if text.startswith('(') and text.rstrip('.').endswith(')') and text.count('(') == 1:
        return tidy(text.rstrip('.')[1:-1]), ''
    return text, ''


def seen_items(ar, en, types):
    items = []
    for a, e in zip(ar, en):
        assert a['order'] == e['order']
        if a['type'] not in types:
            continue
        items.append({
            'text': tidy(a['content']),
            'count': a['count'],
            'translation': tidy(e.get('translation', '')),
            'virtue': tidy(a.get('fadl', '')),
            'virtueEn': tidy(e.get('fadl', '')),
            'reference': tidy(a.get('source', '')),
            'referenceEn': tidy(e.get('source', '')),
        })
    return items


def pro_items(ar, en, key):
    cid = PRO_CATEGORIES[key]
    a = next(c for c in ar if c['id'] == cid)
    e = next(c for c in en if c['id'] == cid)
    items = []
    for x, y in zip(a['array'], e['array']):
        assert x['id'] == y['id']
        text, note = split_note(x['text'])
        translation, _ = split_note(y['text'])
        items.append({
            'text': text,
            'note': note,
            'count': COUNT_FIXES.get((key, x['id']), x['count']),
            'translation': translation,
        })
    return items


def main():
    seen_ar, seen_en = fetch(SEEN + 'ar.json'), fetch(SEEN + 'en.json')
    pro_ar, pro_en = fetch(PRO + 'ar.json'), fetch(PRO + 'en.json')
    out = {
        'version': 1,
        'categories': [
            {'id': 'morning', 'source': 'seen', 'items': seen_items(seen_ar, seen_en, {0, 1})},
            {'id': 'evening', 'source': 'seen', 'items': seen_items(seen_ar, seen_en, {0, 2})},
            {'id': 'afterPrayer', 'source': 'pro', 'items': pro_items(pro_ar, pro_en, 'afterPrayer')},
            {'id': 'sleep', 'source': 'pro', 'items': pro_items(pro_ar, pro_en, 'sleep')},
            {'id': 'waking', 'source': 'pro', 'items': pro_items(pro_ar, pro_en, 'waking')},
        ],
    }
    for category in out['categories']:
        for item in category['items']:
            for k in [k for k, v in item.items() if v == '']:
                del item[k]
    with open('assets/adhkar/adhkar.json', 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write('\n')


if __name__ == '__main__':
    main()
