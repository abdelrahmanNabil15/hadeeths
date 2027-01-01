# Verse videos

A long press on a verse offers "Verse video": a studio that films a verse, or a few, with the recitation
and shares the MP4 (1080×1920, 24 frames a second). Everything is made on the phone; nothing is uploaded.
The flag is `verseVideos` (`lib/app/feature_flags.dart`).

## Styles

Sixty-two, on five shelves (`domain/video_look.dart`):

- **Nature**: twenty photographs moved by one shader (`shaders/verse_nature.frag`): clouds drift, grass
  sways, water ripples, stars twinkle, and some have petals, leaves or snow falling (`afloat.dart`). Each can be developed in five moods, full screen or as a wide band,
  with white or gold words.
- **Mosques**: eight photographs of imagined mosques, treated in the same way.
- **Motion**: twenty drawn scenes moved by the reciter's voice.
- **Script**: ten where the words are the picture.
- **Occasions**: four days with their name written large over a photograph of another style and a verse of
  their own small below (`domain/occasions.dart`, `scenes/occasion_scene.dart`): the days left to Ramadan,
  Friday, the last ten nights, and Eid al-Fitr.

### Occasions

- A title is the name of the day, or a reminder of what its verse says. No greeting whose wording scholars
  differ over, and nothing the user writes: it would stand over a verse with the app's name under it.
- The verses are the occasion's; the user's own come back with any other style. An occasion is not saved as
  the last style, and "Surprise me" never picks one.
- The count comes from the user's own Hijri choices (`occasionDayFor`) and says "about": the moon may move
  it a day. Over 99 days away, and in Ramadan itself, the film says Ramadan and counts nothing.
- The shelf opens on the nearest: Eid, the last ten, Friday, then Ramadan.
- Only for Hafs: the passages are numbered as Hafs is.

The button at the top opens every style as small pictures of the user's own verse
(`widgets/style_gallery.dart`), one shelf at a time.

## How a film is made

1. `VerseVoiceSourceImpl` takes each recording from the phone or borrows it, the device decodes it to WAV,
   three at a time, and `Wav.join` joins them and measures the loudness. Android encodes the sound while the
   frames are drawn.
2. `VerseTimeline` decides which words are on the screen when. Word times come from the reciter's source
   (`fetchVerseWordTimes`); without them the words share the recording by their length. No word is ever left
   out: a long verse goes over more pages.
3. `VideoFilm` draws any moment `t`. The preview, the cards beside it and the film all use the same code.
4. `VerseVideoCubit.make` sends the frames in order to MediaCodec (`FilmWriter.kt`), over
   `hadeeths/video/frames`, which passes them on as they are, or to AVFoundation (`VideoChannel.swift`),
   over the method channel `hadeeths/video`.
5. The film is then saved to the photos (`FilmGallery`, no permission on Android; not offered before
   Android 10) or shared, as often as the user likes.

Words are the mushaf's own (`mushaf-madinah-lines.txt`) or Tanzil's, exactly as in the files.

## Kept light

- Only the card in the middle moves, at most 30 times a second, and not while the film is made. With
  "reduce motion" it stands still.
- One photograph is in memory in full; the others are 300 pixels wide, and at most eighteen of them are
  kept. The photographs are 4 MB in all.
- Three frames are drawn at once while another is written: never more than four in memory (8 MB each).
- A phone that needs more than 130 ms for a frame makes 720×1280.
- A film has at most about 90 words, unless one verse has more. Its files are temporary, and are removed
  when the studio is closed.

## Adding a style

Add it at the end of its shelf in `VideoStyle` (never rename one: the name is saved), its name in both arb
files and `video_labels.dart`, and its scene in `presentation/painting/scenes/`, or for a photograph
`assets/verse_video/<name>.webp` (1080×1920) and a `NatureShot`, which also says where the words lie so that they do not cover the building. Then look at it:

    flutter test test_screens/verse_video_films_test.dart
    flutter test test_screens/verse_video_page_test.dart

## Sources

- The photographs were generated with an AI image tool for this app, without people
  (`assets/licenses/VerseVideoPhotos.txt`).
- Recitations: the owner of the app states that they hold the rights to share them.
- Word times for Quran Foundation reciters come through the worker's `/recitations/:id/ayah/:key/words`
  route: it must be deployed first. Until then the words share the time by their length.
