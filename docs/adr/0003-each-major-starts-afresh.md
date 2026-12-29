# Each major version starts afresh

A major release of moarch looks after projects scaffolded by that major and no
older. `supportedSince` in `lib/src/version.dart` holds the floor and moves with
every major. On an older project `doctor` runs its general checks and offers
nothing new, and the commands that write templates refuse before writing.

Until 11.x every template carried the way back: values inlined where a token
was missing, a second locator layout, files relocated from their old paths, and
a `doctor` check per release that had added something. Each release added more
of it, every change had to be reasoned about against layouts no new project
has, and the shims were the least exercised code in the package.

The cost falls on a project that outlives a major: it stays on the version that
wrote it, or its team moves it by hand with the changelog. The commands refuse
rather than warn because their output would not compile there. A project with no
`.moarch.yaml` cannot say how old it is and counts as covered. After a hand
migration, setting `generated_with` to the new major brings a project back in.
