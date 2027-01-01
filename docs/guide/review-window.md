# Editing a cut in Telltake 1.1.0

After transcription, choose **Start without AI** to keep every line or generate an
**AI Rough Cut** to review suggested removals. The first option works locally with
your saved transcript. The second sends text to OpenAI after confirmation.

Select a row and press **Option–Space** to hear it. **Delete** removes the row
and **Return** keeps or restores it. Where word timing is reliable, select a run of
words inside a line to remove or restore just that part. Use **Space** to play or
pause the cut.

## Removing words

Choose a retained line and open **Remove words…**. Click the first and last words
of a phrase, then choose **Remove words**. The removed words stay visible with a
strikethrough. Select them again and choose **Restore words** to bring them back.

Keep at least one word in the line. **Remove line** removes the whole row. If **Remove words…** is unavailable, check its tooltip. Missing timing or a corrected word
can make the boundaries unreliable. You can still use **Adjust line ends…**.

## Speed

Speed shortens a video without cutting anything out. There are two kinds, and you can use
both in one cut.

- **Speed** (the menu under the cut picker) plays the whole cut faster: 1×, 1.1×,
  1.2×, 1.25×, 1.5×, 1.75× or 2×. Your voice keeps its normal pitch.
- **More → Fast-forward gap** plays one no-speech row faster: select the row, then
  choose 2×, 4×, 8× or 16×. Use it for a quiet stretch that shows what you are
  doing, where cutting would make the picture jump. **Normal speed** in the same
  menu takes the fast-forward off. A line with speech cannot be fast-forwarded on
  its own, and a removed gap has to be restored first.
- **More → Fast-forward gaps…** does the same to many rows at once. Type the
  shortest gap to include (3 seconds to start with) and choose the speed (4× to
  start with). Before you confirm, the dialog says how many kept gaps would change
  and how much shorter the cut would become. It is one edit, so one **Undo** takes
  all of it back.

What to expect:

- A fast-forwarded row shows its speed in the transcript, for example
  "Fast-forward 4× · plays without sound".
- The two speeds multiply. A gap at 4× in a cut at 1.2× plays at 4.8×.
- Anything that plays faster than 2× is silent. A gap at 2× keeps its sound only
  while the cut's own speed is 1×.
- The cut's length, the preview clock and the "Speech … · No speech …" totals all
  show played time, so they get shorter when you add speed.
- Removing a fast-forwarded gap and restoring it later brings it back at its speed.
  **Shorten pause…** on a fast-forwarded gap keeps the speed on what remains.
- **Play selected** and **Play kept part** always play the original clip at normal
  speed. Use the cut preview to see and hear the speed.
- Speed is your decision. The AI Rough Cut never sets it. Changing speed while an
  AI cut is selected makes a Creator Cut, like any other change.
- A change of speed is an edit: the cut needs fresh approval
  before it can be exported.

## Preview, approve, export

Preview the cut and check the joins. Choose **Approve this cut** to approve the
current plan. If you skipped part of the preview, the app shows how much you watched
and asks for confirmation. **Export MP4…** renders the approved cut to a new file.
See [approval and plan identity](../how-it-works/preview-and-export.md#approval).

## Captions

**More → Export captions…** saves the captions of the selected cut as a subtitle
file (`.srt`). Most video editors and video platforms can load such a file. The
panel offers the project's name; choose where to save it.

- The captions are the text of the lines the cut keeps, at the times those lines
  play in the cut. Removed lines have no caption, and neither have no-speech rows.
- The times match the exported video, including speed. The file shows the cut as it
  is now, so export it again after you change the cut.
- To change a caption, use **Correct text…** on its line and export again.
- A long line is split into several captions of at most 18 Chinese characters (about
  36 Latin letters), at punctuation where possible and never inside a Latin word.
- When a line is kept only in part, its caption shows only the words that remain.
  If the app cannot tell which words remain, the caption shows the whole line, and
  the status line says how many captions to check. This happens when the line has
  no trusted word timing, or when you corrected a word in it.
- Any cut can be exported this way. It does not need a preview or an approval, and
  it changes nothing in the cut.

### Captions on the video

Under the cut picker, next to **Speed**, is **Captions**: Off, Bottom, Middle or Top.

- With anything but Off, the preview shows each caption over the picture while the
  cut plays, in the place you chose.
- **Export MP4…** then draws the captions onto the video: white text with a dark
  outline, in the same place and size as in the preview. Before you choose the file,
  the panel says how many captions will be drawn and how many to check.
- The choice is not part of the cut. Changing it needs no new preview or approval,
  and the app remembers it for each project on this Mac.
- Captions can be drawn onto ordinary (SDR) video only. For an HDR or 10-bit cut the
  preview still shows them, but **Export MP4…** says they cannot be drawn and offers
  **Export without captions** and **Export captions…**. The app does not convert
  the colours of your video to make captions possible.
- What was drawn onto an export is saved with that export in the project.

## Music and voice levelling

Under **Speed** and **Captions** is a row with the music control and **Level voice**.

**Music.** Telltake supplies no music. You choose a file of your own, and you are
responsible for having the right to use it. The control and the file panel say so.

- The control reads **Music…** while the cut has no music. Open it and choose
  **Choose music…**, then pick one audio file (for example `.m4a`, `.mp3` or
  `.wav`) with one sound track. The control then shows the file's name.
- The music plays under the whole cut from its start. It is turned down while
  someone speaks and comes up between lines, fades in over the first second and
  out over the last two, and starts again from its beginning when it is shorter
  than the cut. It is never sped up, whatever the speed of the cut.
- **Music level** appears beside the control once the cut has music. It makes the
  music louder or quieter in steps of 3 dB, from +6 dB to −12 dB. **Default** puts
  the music 18 dB below the voice while someone speaks and 8 dB below it between
  lines.
- **Remove music** in the same menu takes the music off the cut. **Choose music…**
  again replaces it and keeps the level.
- The file is not copied into the project. The project remembers where it is. If
  you move, rename, change or delete it, the control shows **Missing:** and the
  file's name, the line under "Review the full cut" says so, and the cut cannot be
  played in full, approved or exported. Choose **Find music…** and pick the same
  file at its new place, or choose **Remove music**. A different file is not
  accepted by **Find music…**; to use one, choose it with **Choose music…**. A file
  that is back at its old place is found without asking when the window is
  refreshed.

**Level voice** brings the voice of every clip to the same loudness, so a clip
recorded quietly and a clip recorded loudly sound alike. It does not remove noise
and does not even out one sentence against the next.

- The first preview after you set music or levelling measures the clips and the
  music first. The status line says "Measuring sound levels" and **Cancel loading**
  stops it. The readings are kept with the project, so this happens once.
- The preview plays the same balance as the export: the music against the voice,
  and one clip against another. With **Level voice** on, the preview as a whole can
  be quieter than the exported file, because a player cannot make a quiet clip
  louder than it is and turns everything else down instead. Turn your volume up to
  judge it; the export has the full level.
- Each of these changes is an edit: **Undo** takes it back, the first one on an AI
  Rough Cut makes a Creator Cut, and the cut needs fresh approval
  before it can be exported. **Find music…** is not an edit and needs neither.
