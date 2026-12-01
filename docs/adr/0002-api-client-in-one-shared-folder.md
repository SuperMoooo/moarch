# The API client lives in one shared folder, not in features

An app built on a backend's API spec gets its API client in one folder,
`lib/core/api/`, and `moarch api generate` rewrites that folder on every run.
Each feature reaches the client through its own remote datasource. Elsewhere
moarch is feature-first, but the client is not split into features, for two
reasons. An API spec groups endpoints by tag, and a tag is the backend's
grouping, not the app's: one tag can serve several features. Payloads are also
shared across tags (an order's customer is a user), so a model placed in one
feature would either be imported by another or be generated twice. Generators
that split their output by tag split only the calls for the same reason:
Orval's `tags-split` leaves the schemas in one place, and swagger_parser files
a shared model under the first tag that uses it.

A feature uses the API models directly as its models. There is no copy on the
feature side and no mapping, the same rule every moarch feature follows.

The cost is that a feature's folder no longer holds everything about it. When
the API spec changes a payload, compile errors show up in every screen that
reads the model, not in a single mapping function. The client comes from
swagger_parser rather than a parser written in moarch: reading OpenAPI (`$ref`,
unions, nullability) is a project of its own. Because the API models carry the
spec's own JSON keys, the project's snake_case renaming in `build.yaml` must
not apply to `lib/core/api/`.
