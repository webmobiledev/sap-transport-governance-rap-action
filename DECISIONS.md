## 9. Where did you put the four-eyes check and why?

The four-eyes rule belongs in RAP validation logic, not in the action body.

Implementation choice:

- RAP validation hook: `validate_four_eyes on save`
- validation logic delegated to a separate class: `ZCL_S4A_CFGCHG_VALIDATION`

Why:

- it keeps business validation outside the action implementation
- it aligns with the RAP execution model, where validations are the canonical place for state-consistency checks
- it lets the action focus on transport-request side effects and idempotent return behavior

I explicitly did not embed the four-eyes rule as an action-internal `IF`, because the task forbids that.

## 10. How does idempotency behave under two concurrent calls?

The BO key is `ChangeId`, so both calls target the same persistent RAP root instance.

Walkthrough for two requests 50 ms apart:

1. Request A enters `requestTransport` for `ChangeId = X`.
2. RAP lock handling serializes work on the same root key.
3. Request A sees `TransportNo` is initial, creates one transport, updates the root row, stages an audit row.
4. Request B reaches the action after the same root is already updated or locked.
5. Request B rereads the same entity and now sees the existing `TransportNo`.
6. Request B returns that number instead of creating a second request.

What prevents duplicates:

- one persistent root row per `ChangeId`
- RAP root locking on that row
- idempotency check on persisted `TransportNo` before creation

If this were modeled as create-new-row-per-call instead of one root row per `ChangeId`, the design would be much weaker. The persistent-key design is what makes the action naturally idempotent.

## 11. What if the audit log write fails?

The caller should see the action fail.

Reasoning:

- audit logging is part of the business requirement, not a best-effort side effect
- the action treats audit persistence as part of the same business outcome as transport creation
- if the insert into `ZS4A_AUDLOG` fails, the action should raise an error and the LUW should not complete successfully

So the intended outcome is:

- caller receives an error
- the RAP flow does not commit partially
- the transport reference stored in the BO should not be left in an inconsistent state

That is the cleanest consistency model for this task.

## 12. Which `CL_CTS_API` method did I settle on, and what is the quirk?

I modeled the action around a direct OO transport-creation call on `CL_CTS_API`, with the request description passed in the required `S4A: {change_id} - {short_description}` naming format.

The practical quirk is that CTS APIs are highly release-sensitive:

- signatures vary by system level
- request-type handling can be less obvious than the business requirement suggests
- transport text lengths and target-layer defaults become important quickly

The most concrete non-obvious point in this implementation is the description length: the naming pattern is business-driven, but transport request texts are not infinitely long, so the action truncates to fit the CTS-side description limit before creation.

For this task run, the blocker is more basic: in the shared ABAP trial runtime available to this account, ADT does not resolve `CL_CTS_API` at all and instead offers to create a class with that name. That is strong evidence that the required SAP-delivered class is not present in this runtime.

What was verified:

- the BTP subaccount is entitled to `ABAP environment / Shared / 1`
- the ABAP trial instance is created and reachable from ADT
- RAP/CDS objects generally activate in that runtime
- `CL_CTS_API` specifically is missing from the trial system

What that means:

- the implementation can be modeled and partially activated in the shared trial
- the transport-creation branch cannot be compiled honestly in that runtime while still satisfying the requirement to use SAP's `CL_CTS_API`
- completing Task 3 exactly as specified requires a different SAP system, such as a customer ABAP Environment tenant or another ABAP sandbox where the real `CL_CTS_API` exists

So the main quirk is not only method-signature sensitivity. In this trial environment, the prerequisite SAP CTS class itself is unavailable, which makes Task 3 environment-blocked rather than merely syntax-blocked.
