# Product principles — Cantonese voice input

Fork of OpenSuperWhisper, Mac + iPhone. Cantonese-first dictation; English and Mandarin also occur, often mixed in one sentence.

## Core requirement
Cleanup, not verbatim transcription. After dictating, lightly organise the text and correct words so they fit the surrounding context （前文後理）.

- Punctuation placed correctly (not at wrong places).
- Distinguish spoken content from commands/instructions to the app.
- Spoken "1, 2, 3, 4, 5" becomes a numbered list.
- English terms stay untranslated and capitalised (Wednesday, GitHub; "post 上 GitHub", never 鋪上結合）.
- Output Traditional Chinese (Hong Kong written form), never Simplified.
- Spoken Cantonese → written Traditional Chinese is a toggle, default off.
- Keyboard opens silent.

## Platform notes
- Mac first; iPhone Phase 2.
- Intel MacBook Pro (8GB) cannot run SenseVoice — Whisper large-v3-turbo there; SenseVoice for Apple Silicon.
- iPhone free personal team: re-sign every 7 days, no paid developer account.
