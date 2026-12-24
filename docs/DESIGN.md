# Design

Crossaint is a quiet app. It is opened to get one thing done and closed again,
so the interface stays neutral and lets one thing stand out: the croissant.

Read this before adding or changing a screen. The code lives in
`Sources/Crossaint/UI/LastBiteStyle.swift`, the words in
`Sources/Crossaint/Core/LastBiteStrings.swift`.

## The signature moment

The app icon is a croissant with seven pieces. While Keep awake runs with an
end time, the menu bar croissant loses a piece for every seventh of the
session, from right to left. Near the end a notification says "Last bite", with
the time and an "Add 15 min" button.

Nothing else in the app competes with it. New features do not get a mascot, a
celebration or an animation of their own.

## Where things happen

1. **Menu bar.** One glyph, one short number.
2. **Notification.** Specific, on time, and it carries the action.
3. **Panel.** One job per page: Keep awake and the tools this person uses, then
   everything else one step away.
4. **Settings.** The place for choices, not for doing things.

Design them in that order.

## Rules

- **Color.** Neutral surfaces and one accent, butter (`#F4B942`). Butter is a
  fill and always carries dark text. Where the system draws a control or an
  accent has to be read as text, use the darker `LastBite.control`. Red, orange
  and green appear only where they mean something, such as a temperature.
- **Type.** SF Pro only. Big numbers, small labels. One size and weight does
  each job.
- **Space.** Steps of 4 points. 8 inside a row, 12 between blocks, 14 between
  groups. Corners are 9, or 7 for small controls.
- **Icons.** SF Symbols, one weight, never in colored boxes.
- **Position.** Search is at the top of every panel page and the footer is at
  the bottom of it. They do not move.
- **Motion.** `LastBite.settle`, and none at all under Reduce Motion.

## What just happened, the way back, what is next

Every action answers all three:

- **What just happened.** A sentence with the count, the size or the time. "1.8
  GB is in the Trash.", not "Done!".
- **The way back.** Undo sits beside the sentence. Ask for confirmation only
  where there is no way back, and say so in words.
- **What is next.** One butter button, named for what it does.

## When something goes wrong

Use `LastBiteNotice`. It is one layout for every failure and every result:

1. What happened, in one sentence.
2. Why, or what the app does by itself about it.
3. The details, one line each: which tool, which file, which app is holding it.
4. One main action that fixes it, and at most one other.

Break a new screen on purpose before calling it finished: no network, no
permission, a refused file, an older macOS, an empty list.

## Words

- Write like a person who knows the Mac well: short sentences, no blame, no
  exclamation marks.
- Name the thing. "Notes is using this.", not "The operation failed."
- Every string exists in all 15 languages, with counts agreed through
  `CountAgreement`.
