# murmr Issue Template

---

```markdown
## Title
<!-- One line: what is being built or fixed -->

## Context
<!-- 2-3 sentences: WHY this feature/fix matters to the product. What user problem does it solve? -->

## Scope
<!-- Be explicit about boundaries. What is IN scope and what is OUT of scope for this issue. -->

### In Scope
- 

### Out of Scope
- 

## Acceptance Criteria
<!-- Concrete, testable conditions. Use "When... then..." format so they can be verified in the simulator. -->

1. **When** [user action], **then** [expected outcome].
2. **When** [edge case], **then** [expected behaviour].
3. 

## Technical Notes
<!-- Which files, providers, or Matrix concepts are likely involved? Any constraints to be aware of? -->

- **Likely files**: 
- **Matrix concepts**: (e.g., "uses room state event `coop.murmr.event` with state_key `rsvp`")
- **Providers affected**: 
- **UI components**: (e.g., "use shadcn_flutter Button and Card")

## Testing Requirements
<!-- What tests must accompany this PR? -->

- [ ] Unit test for any new/modified provider
- [ ] Widget test for any new/modified screen or widget
- [ ] Manual test instructions: 

## Definition of Done
<!-- All of these must be true before merge -->

- [ ] `flutter analyze` passes with zero issues
- [ ] `flutter test` passes
- [ ] All acceptance criteria verified in iOS simulator
- [ ] Every public method has a dartdoc comment
- [ ] PR is a single, focused feature — no unrelated changes
- [ ] No new packages introduced without approval
```

---

## Example: Completed Issue

```markdown
## Title
Event RSVP — allow invited users to accept or decline an event

## Context
Users receive event invitations but currently have no way to respond. Without RSVP, event creators can't see who's coming, which defeats the purpose of the app. This is a core feature that must work before launch.

## Scope

### In Scope
- RSVP state event schema and provider
- UI for accepting/declining an event from the event detail screen
- Displaying RSVP counts on the event card
- Updating the event card appearance based on the current user's RSVP status

### Out of Scope
- "Maybe" RSVP option (future issue)
- Push notifications for RSVP changes
- RSVP via the Next.js website (separate issue)

## Acceptance Criteria

1. **When** an invited user opens an event detail screen, **then** they see "Accept" and "Decline" buttons.
2. **When** the user taps "Accept", **then** a state event `coop.murmr.rsvp` with state_key = their userId and content `{"status": "accepted"}` is sent to the event room.
3. **When** the user taps "Decline", **then** a state event with content `{"status": "declined"}` is sent.
4. **When** the user has already RSVPed, **then** their current status is shown and the buttons update (e.g., "Accept" is highlighted if they accepted).
5. **When** viewing the event card in the events list, **then** the card shows "X going" count.
6. **When** the current user has accepted, **then** the event card has a green left border. When declined, a muted/grey appearance.
7. **When** the user is the event creator, **then** they see the RSVP list (who accepted/declined) but do not see Accept/Decline buttons for themselves.

## Technical Notes

- **Likely files**: `lib/providers/rsvp_provider.dart` (new), `lib/models/rsvp_status.dart` (new), `lib/widgets/event_card.dart` (modify), `lib/screens/event_detail_screen.dart` (modify)
- **Matrix concepts**: New state event type `coop.murmr.rsvp`, state_key is the userId of the person RSVPing. Read all RSVPs by iterating state events of this type. Remember: invited-but-not-joined users cannot read or write state events — the user must have joined the room.
- **Providers affected**: New `rsvpProvider(roomId)`, modify `eventListProvider` to include RSVP summary
- **UI components**: shadcn_flutter Button (primary for Accept, outline for Decline), Badge for count

## Testing Requirements

- [ ] Unit test: `rsvp_provider_test.dart` — test that accepting/declining sends correct state event, test reading RSVP counts
- [ ] Widget test: `event_card_test.dart` — test card renders green border when accepted, grey when declined, correct count
- [ ] Manual test: Log in as User A, create event, invite User B. Log in as User B, open event, accept. Switch back to User A, verify count shows "1 going".

## Definition of Done

- [ ] `flutter analyze` passes with zero issues
- [ ] `flutter test` passes
- [ ] All acceptance criteria verified in iOS simulator
- [ ] Every public method has a dartdoc comment
- [ ] PR is a single, focused feature — no unrelated changes
- [ ] No new packages introduced without approval
```