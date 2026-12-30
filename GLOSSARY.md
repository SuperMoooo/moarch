# moarch

A CLI that scaffolds Clean Architecture Flutter apps. These are the words it
uses where a term needs pinning down; the same words mean the same things in
its Python sibling, moarch-py.

## Project files

**Unreadable file**:
A project file whose bytes are not UTF-8 text: saved as UTF-16 or Latin-1, or
a property list in Apple's binary format.
_Avoid_: Corrupt file, invalid file, binary file

**Option file**:
A project file moarch reads to detect an option the project was generated
with, such as `pubspec.yaml` or `app_theme.dart`.
_Avoid_: Config file, detection file, marker

## Observability

**Telemetry**:
What a running app reports about itself so the people supporting it can see
what it did: log lines, error reports and traces.
_Avoid_: Events, analytics, monitoring data

**Request ID**:
The ID one call to the backend carries, the same across its retries, that
ties the app's error for it to every line the backend logged for it.
_Avoid_: Correlation ID, trace ID

## Sign-in

**Zero-tap sign-in**:
An app opening already signed in on the user's new Android phone, with nothing
to tap or type.
_Avoid_: Auto login, silent sign-in, session transfer

**Restore key**:
The key pair Android keeps for one app and copies to the user's next phone,
which proves to the backend who was signed in.
_Avoid_: Passkey, restore token, backup key

## Backend API

**API spec**:
The OpenAPI document that describes a backend's endpoints and the payloads
they take and return.
_Avoid_: Swagger, schema, openapi.json

**API client**:
The code generated from an API spec that makes an app's calls to that backend.
_Avoid_: SDK, service, generated client

**API model**:
A model the API client generates from the API spec, which a feature uses as
its own model.
_Avoid_: DTO, entity

## Releasing

**Flavor**:
One of the apps the same code builds, with its own name, id, icon and backend.
_Avoid_: Environment, variant, build type

**App info**:
An app's public details: who publishes it, who to write to, and where its
legal pages and store pages are.
_Avoid_: App config, constants, metadata

**Minimum version**:
The oldest version of an app its backend still accepts. An older one stops
until it is updated.
_Avoid_: Required version, force update

**Latest version**:
The newest version in the stores, which an older app suggests and never
requires.
_Avoid_: Soft minimum, recommended version
