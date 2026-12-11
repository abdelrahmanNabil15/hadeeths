# Adhkar: sources and how the data is built

The app shows five categories of adhkar from «حصن المسلم» ("Hisn al-Muslim") by Sa’id ibn Ali ibn Wahf al-Qahtani:
morning, evening, after the prayer, before sleeping and on waking. The text is shown as published, with the source
line on the adhkar page and a credit in "Sources and rights".

## Sources

| Categories | Dataset | Licence | Pinned commit |
| --- | --- | --- | --- |
| Morning, evening | [Seen-Arabic/Morning-And-Evening-Adhkar-DB](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB) | MIT | `39d422fb3e3a6608b47a8f4e1040543220bfd215` |
| After the prayer, before sleeping, on waking | [YousefAsalya/Islamic-Pro-azkar-API](https://github.com/YousefAsalya/Islamic-Pro-azkar-API) | MIT | `d793023e3b69c91674023f692425950c8ebbb64d` |

Why two: the Seen-Arabic data gives the morning and evening wording separately (أصبحنا / أمسينا), with the repeat
count, the virtue, the takhrij and an English translation for each dhikr. Islamic-Pro covers the other chapters; its
morning-and-evening chapter mixes both wordings and some of its counts contradict the instruction in the text, so it is
not used for those two.

Not used: `rn0x/Adhkar-json` (no licence), and HadeethEnc's adhkar category (full hadith texts without counts).

## Building

```
python3 -I tool/build_adhkar.py
```

It downloads the pinned files and writes `assets/adhkar/adhkar.json`. The only changes to the text are mechanical:

- the outer `(( ))` or `( )` around a dhikr is removed, and an instruction written after it (such as «ثلاث مرات» or
  «بعد السلام من صلاة الفجر») is moved, word for word, to the dhikr's `note`;
- runs of spaces are collapsed and the tatweel used to stretch a word is dropped;
- `COUNT_FIXES` can override a count that contradicts the text; it is empty at the current pins.

Morning takes Seen-Arabic items of type 0 (both) and 1 (morning); evening takes types 0 and 2. Empty fields are left out.
`test/features/adhkar/adhkar_test.dart` checks that the bundled file parses, has all five categories and that every
count is at least 1.

## Known notes

- One morning/evening item (the salawat ten times) is graded weak by the dataset's own reference; it is kept as the
  book publishes it, with that reference shown.
- The datasets are MIT; the book itself is widely redistributed by its author for free, but its publishing permission
  has not been confirmed in writing. Before a store release, ask for permission the same way as
  `docs/HADEETHENC_PERMISSION_REQUEST.md`.
