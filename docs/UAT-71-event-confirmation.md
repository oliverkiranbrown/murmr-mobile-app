# UAT — #71 Event confirmation: remove ability to go back

**Branch:** `feature/71-remove-back-on-event-confirmation`
**Environment:** iOS simulator + local ESS (`murmr.localhost`); app run with `flutter run`
**Purpose:** verify the event-creation **final page** is a terminal "Event Created"
confirmation with no back navigation, and that it clearly shows who has and has
not been invited.

## Preconditions

- Dev ESS running via Rancher Desktop; the `mkcert` CA is trusted in the
  simulator (see `README.md`).
- Two Matrix accounts: **User A** (organiser) and **User B** (an invitee who
  already has a Matrix account and is in User A's contacts).
- One simulator device contact that is **not** on Murmr (phone-only, e.g.
  "UAT No Murmr") to exercise the `matrixUserId == null` path.

## Acceptance criteria (When → Then)

| # | Action | Expected |
|---|--------|----------|
| AC1 | Create an event and tap **Send Invites** | Final page shows a big **"Event Created!"** headline and the event title. |
| AC2 | Inspect the final page | **No back arrow/chevron** anywhere; header title is "Event Created" (not "Invite Friends"). |
| AC3 | Try to return to the form after sending | No in-page control returns to the (now-reset) draft; the old "wiped / Untitled Event" screen is unreachable. |
| AC4 | Read the invitee area | Two labelled sections: **"Invited on Murmr (N)"** and **"Not on Murmr yet (M)"**. |
| AC5 | Matrix invitee (User B) | Appears under **"Invited on Murmr"**; no invite action needed. |
| AC6 | Non-Matrix contact | Appears under **"Not on Murmr yet"** with its **Send Invite / Invite to Murmr** actions still working. |
| AC7 | Tap **Done** | Drawer closes; Home shows the new event; reopening **+** starts a fresh, empty Create Event flow. |

## Manual test script

### T1 — Happy path (mixed invitees)
1. As User A, Home → **+** → title "UAT #71", set a start date/time.
2. **Invite** → select **User B** *and* the non-Matrix contact → **Confirm selection**.
3. On the confirm summary (both guests listed) tap **Send Invites**.
   - ✅ AC1, AC2, AC4, AC5, AC6.

### T2 — Original bug check (regression of #71)
1. After T1, tap the top-left of the page and attempt an edge-swipe / drag-back.
   - ✅ AC3 — nothing restores the emptied "Untitled Event" form. Dragging the
     whole drawer down dismisses it to Home instead (acceptable).

### T3 — Done and reset
1. Tap **Done**, then reopen **+**.
   - ✅ AC7.

### T4 — External invite still works
1. In **Not on Murmr yet**, tap **Send Invite** (and **Invite to Murmr**).
   - ✅ Share sheet opens with the event link; behaviour preserved.

### T5 — Only Matrix invitees
1. Create an event inviting only User B.
   - ✅ "Invited on Murmr (1)"; "Not on Murmr yet" shows its empty state.

### T6 — Only non-Matrix invitees
1. Create an event inviting only the phone-only contact.
   - ✅ "Invited on Murmr (0) — No one yet"; "Not on Murmr yet (1)".

### T7 — Many invitees (layout)
1. Invite 8+ mixed contacts.
   - ✅ Page scrolls smoothly; no overflow stripes; headline, both sections and
     **Done** are all reachable.

## Regression checks (must be unchanged)

- **Confirm step (pre-send):** still has its back chevron to *Invite Friends*;
  **Send Invites** still creates the room.
- **Edit mode:** organiser → open event → **Edit** → **Update Event**, and the
  edit-mode **Save Invitees** — no confirmation page appears.
- **Invitee side:** as User B, accept the invite and confirm the event shows in
  their feed.

## Evidence to capture

Screenshots of the final page for **T1** (mixed), **T5** (Matrix-only),
**T6** (non-Matrix-only) and **T7** (scrolled).

## Sign-off

| Criterion | Result | Notes |
|---|---|---|
| AC1–AC7 | ☐ Pass ☐ Fail | |
| Regressions | ☐ Pass ☐ Fail | |
| Screenshots attached to PR | ☐ | |
