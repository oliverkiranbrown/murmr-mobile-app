# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## murmr — Events Sharing App for Friends

A Flutter/Dart mobile application built on the Matrix protocol. Users create events, invite friends, RSVP, and chat — all backed by Matrix rooms via Synapse.

## Tech Stack

- **Language**: Dart / Flutter
- **State management**: Riverpod 3.0 (manual provider definitions — `@riverpod` codegen is deliberately NOT used; the `riverpod_generator`/`riverpod_annotation` packages are not dependencies of this project)
- **Navigation**: GoRouter
- **UI components**: shadcn_flutter (NOT Material — avoid Material widgets unless shadcn has no equivalent)
- **Backend protocol**: Matrix (spec: https://spec.matrix.org/v1.17/)
- **Backend server**: Synapse via Element Server Suite (ESS), running locally for dev at `murmr.localhost`
- **Auth**: Matrix Authentication Service (MAS) via OIDC, using `flutter_web_auth_2` to open a browser session
- **SDK**: `matrix` package from pub.dev (Matrix Dart SDK, currently `matrix: ^7.2.2`) — this is how Flutter talks to Synapse. Use SDK methods, do NOT make raw HTTP calls to the Matrix API unless the SDK genuinely lacks the functionality
- **Website**: Next.js (separate repo, used for public event invite links with RSVP)

## Architecture

### Matrix Room Types (IMPORTANT — read before touching any room logic)

murmr maps its domain concepts onto Matrix rooms using custom room types and state events. There are two custom room types:

**1. Relationship rooms** (`coop.murmr.relationship`)

Both 1-on-1 friendship rooms and friend group rooms share this room type. They are distinguished by the presence of a group state event (see below).

*1-on-1 friendship rooms:*
- Created as `isDirect: true` between two users
- Room type set via `creationContent: {"type": "coop.murmr.relationship"}`
- Room type is read back via `room.getState("m.room.create")?.content["type"]` to identify relationship rooms among all rooms
- Friendship status is derived from **Matrix room membership** within these rooms — this is the correct approach:
  - Other user has `Membership.invite` → current user sent a pending request
  - Current user has `Membership.invite` → current user received a request they can respond to
  - Both have `Membership.join` → friends
- `_findRelationshipRoom()` in `friendship_provider.dart` scans all rooms, filters by `coop.murmr.relationship` type, then finds the 2-member room containing the target user

*Friend group rooms:*
- Also use `creationContent: {"type": "coop.murmr.relationship"}` (same outer room type)
- Distinguished from friendship rooms by the presence of a `(relationshipRoomType, groupStateEventType)` state event — i.e. `room.getState("coop.murmr.relationship", "coop.murmr.relationship.group") != null`
- Members (including phone-only contacts) are stored as `MurmrProfile` JSON in that state event's `"members"` field
- `FriendGroup.fromRoom` in `lib/shared/models/friend_group.dart` handles construction from a room

**2. Event rooms** (`coop.murmr.event`)
- Each murmr event is a Matrix room
- Room type set via `creationContent: {"type": "coop.murmr.event"}`
- Event metadata (start time, location, etc.) stored as a state event: type `coop.murmr.event`, state_key `"coop.murmr.event.type"`
- Room `name` = event title, room `topic` = event description
- Invitees are Matrix room invites
- Read with: `room.getState("coop.murmr.event", "coop.murmr.event.type")`
- `MurmrEvent` model in `lib/shared/models/murmr_event.dart` handles serialisation to/from JSON and construction from a `Room`

### Key Constraint: Stripped State Events

Invited users who have NOT yet joined a room only receive stripped state events (a small subset: `m.room.create`, `m.room.name`, `m.room.member`, `m.room.avatar`). Custom state events are NOT available to invited-but-not-joined users. Do not write code that assumes an invited user can read custom state. The user must join first.

### Key Constraint: `m.room.create` is Immutable

`creationContent` is written once and cannot be changed. Only put truly permanent data there (room type). All mutable event metadata goes in state events.

### Key Constraint: State Events Are Keyed by a `(type, stateKey)` Tuple

Every Matrix state event slot is identified by the **pair** `(type, stateKey)`. `getState`, `setRoomStateWithKey`, and `StateEvent` in `initialState` must all use the **same tuple** or they address different slots and silently read/write nothing.

murmr's conventions:
- Event details: `type = eventRoomType`, `stateKey = eventDetailsStateEventType`
- Group members: `type = relationshipRoomType`, `stateKey = groupStateEventType`

When adding a new state event, pick the tuple once and use it consistently across creation (`StateEvent(type: X, stateKey: Y, ...)`), reads (`room.getState(X, Y)`), and updates (`setRoomStateWithKey(roomId, X, Y, ...)`). A mismatch produces no error — the wrong slot is silently written/read instead.

## Project Structure

The codebase is **feature-first**. A file lives with the feature that owns it;
it moves to `shared/` only when three or more features use it (the same 3-uses
rule as "What NOT To Do"). There are no layer-first buckets — no top-level
`utils/`, `providers/` or `ui/`.

```
lib/
  main.dart                    — App entry point, ProviderScope, MatrixService init
  app/
    features/                  — Screen-level code, organised by feature
      auth/                    — Login/signup screen
      home/                    — Home feed, event detail, event creation
        event_form/            — The event-creation drawer steps
        pickers/               — Compact date/time pickers used by the event form
      contacts/                — Contacts list, search, profile pages, friend requests
      settings/                — Settings, profile, account, notifications, location
      onboarding/              — Onboarding flow (welcome, sign-up, OTP, permissions)
    matrix/                    — The Matrix boundary: matrix_service.dart + matrix_providers.dart
    router/                    — GoRouter configuration and route definitions
  shared/
    models/                    — Domain models (murmr_event, murmr_profile, murmr_location, friend_group)
    providers/                 — Riverpod providers, one file per domain concept
    ui/                        — Reusable widgets used by 3+ features, plus tokens/
  vendor/                      — Vendored third-party copies (do not edit; see each file's header)
```

## Commands

```bash
# Run the app
flutter run

# Run a single test file
flutter test test/path/to/test_file.dart

# Run all tests
flutter test

# Analyze code
flutter analyze

# Run the lints as strictly as CI does (warnings and infos fail the build)
flutter analyze --fatal-infos --fatal-warnings
```

## Dev Setup

The backend ESS runs via `kubectl` on Rancher Desktop — see the ESS repo README.

**iOS simulator mkcert fix** — the simulator doesn't trust mkcert's CA by default:
```sh
mkcert -CAROOT
openssl x509 \
  -in "$(mkcert -CAROOT)/rootCA.pem" \
  -out ~/Desktop/mkcert-rootCA.cer \
  -outform DER
```
Drag the `.cer` into the simulator, then enable it in Settings > General > About > Certificate Trust Settings.

## Code Style

- Prefer `final` for local variables. Use `const` constructors where possible.
- All providers are written manually using `NotifierProvider`, `AsyncNotifierProvider`, `FutureProvider`, `StreamProvider`, etc. Do NOT introduce `@riverpod` codegen or legacy `StateNotifierProvider`/`ChangeNotifierProvider`.
- Providers that depend on the Matrix client MUST watch `matrixSyncProvider` or the relevant stream (`matrixRoomStateProvider`) to stay reactive.
- Use `autoDispose` for per-screen or per-user-id (family) providers. Omit it only for providers that must survive navigation (auth state, Matrix client).
- Use shadcn_flutter components. Check the docs at https://sunarya-thito.github.io/shadcn_flutter/ before reaching for Material.
- For Matrix operations, always use the Matrix Dart SDK's methods (`room.getState()`, `room.setState()`, `client.createRoom()`, etc.) rather than raw REST calls.
- Do NOT use `setState()` (Flutter's built-in) anywhere — all state goes through Riverpod.

## Documentation Requirements

IMPORTANT: Every public class, method, and function MUST have a dartdoc comment (`///`) that explains:
1. What it does (one sentence)
2. Parameters and what they represent
3. Return value and its meaning
4. Any side effects (e.g., "sends a Matrix state event", "invalidates the friendshipProvider")
5. Throws — list any exceptions the caller should handle

Example:
```dart
/// Sends a friendship request to [targetUserId] by creating a relationship room.
///
/// Creates a new Matrix room with type `coop.murmr.relationship`, sets the
/// initial friendship state to `requested`, and invites the target user.
///
/// Returns the room ID of the newly created relationship room.
///
/// Throws [MatrixException] if the user is already in a relationship room
/// with [targetUserId], or if the Matrix server rejects the request.
Future<String> sendFriendshipRequest(String targetUserId) async { ... }
```

Non-obvious logic inside function bodies should have a brief inline comment explaining WHY (not what).

## Git Workflow

- NEVER commit directly to `main`. Always create a feature branch: `feature/<issue-number>-<short-description>`
- One feature per branch. One PR per feature. Keep PRs small and focused.
- Pushing to the `release` branch triggers the iOS beta deployment (`.github/workflows/beta.yaml`); only merge into `release` when shipping a beta.
- Commit messages: `feat:`, `fix:`, `refactor:`, `test:`, `docs:` prefix, then a concise description.
- Every PR must include tests for any new provider, model, or non-trivial utility.
- Run `flutter analyze` and `flutter test` before marking a PR as ready. Both must pass with zero errors.

## Testing

- Write widget tests for new screens/widgets and unit tests for providers and models.
- Use `mockito` for mocking the Matrix client in tests.
- Test files mirror the lib structure: `lib/shared/providers/friendship_provider.dart` → `test/shared/providers/friendship_provider_test.dart`

## Known Gotchas

- **Sync lifecycle**: The Matrix client sync must be stopped BEFORE logout. Call `client.abortSync()` first, then `client.logout()`, then `client.dispose()`, then invalidate providers. Getting this order wrong causes `M_FORBIDDEN` errors on next login because stale providers try to access rooms from the old session.
- **Room duplication in local cache**: After logout/login cycles, the local cache may show stale rooms. Always call `client.clearCache()` during logout.
- **Provider disposal race**: Providers watching the Matrix sync stream can fire during logout teardown. Use `ref.onDispose()` to cancel stream subscriptions, and ensure dependent providers are `autoDispose`.
- **`initialState` overrides defaults**: When creating rooms with `initialState`, it replaces the default state events. If you need standard room behaviour (power levels, join rules), define them explicitly in `initialState`.
- **`matrixServiceProvider` is not `autoDispose`**: The Matrix client is a singleton for the app lifetime. Invalidating it (as done on sign-out) forces a new client instance on next read — this is intentional but means any provider that held a reference to the old client must also be invalidated.

## What NOT To Do

- Do NOT create abstract base classes or deep inheritance hierarchies. Prefer composition.
- Do NOT introduce new packages without discussing it first. The dependency list is intentionally small.
- Do NOT make architectural changes (new room types, new state event schemas, provider dependency graph changes) without explicit approval. If the task seems to require an architectural change, stop and describe what you think is needed.
- Do NOT create "utility" or "helper" classes unless the code is used in 3+ places.

## Note on location local modifications

I like to use claude code in two locations:
1. On my laptop inside of my IDE
2. From my mobile phone, using the mobile client of claude code. 

If I'm making a change from the mobile client, then it is IMPERATIVE, that you follow the following instructions:
1. Branch off (usually main) for each session. 
2. Commit to that branch regularly (after each mini stage of your checkpoint plan), and make sure to push this to the remote. 

In the past, I've had session progress lost to the ephemeral container that you spin up for each session launched from the mobile client. I don't want this work to be lost, so push to the remote regularly. Then I can always have those changes tracked in the web and I can make PRs as I please. 