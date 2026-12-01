# moarch

A CLI that scaffolds Clean Architecture Flutter apps. These are the words it
uses where a term needs pinning down; the same words mean the same things in
its Python sibling, moarch-py.

## Observability

**Telemetry**:
What a running app reports about itself so the people supporting it can see
what it did: log lines, error reports and traces.
_Avoid_: Events, analytics, monitoring data

**Request ID**:
The ID one call to the backend carries, the same across its retries, that
ties the app's error for it to every line the backend logged for it.
_Avoid_: Correlation ID, trace ID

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
