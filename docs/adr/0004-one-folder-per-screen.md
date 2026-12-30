# One folder per screen

A feature's `presentation/` used to be split by kind: `views/`, `states/`,
`notifiers/` or `blocs/`. Working on one screen meant opening four folders, and
a feature with several screens mixed their files. Since 13.0.0 each screen has
`presentation/<screen>/` with its view, its state and its notifier or bloc;
what several screens use is in `presentation/shared/`. `create feature` writes
the first screen and `create screen` each one after it. The auth feature
follows the same layout, with its session in `shared/`.

Each feature also declares its own routes in `presentation/<feature>_routes.dart`
and `app_router.dart` only joins those lists. We looked at typed routes
(`go_router_builder`) and left them out: one more generator for every route,
where a path constant and a helper already catch the same mistakes.
