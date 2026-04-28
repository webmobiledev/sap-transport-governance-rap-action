# Task 3 - Transport Governance RAP Action

This folder contains a managed RAP BO design for transport governance around `Z_S4A_ConfigChange`.

## Objects included

- Table definition: `ZS4A_CFGCHG`
- Table definition: `ZS4A_AUDLOG`
- Interface view: `ZI_S4A_CONFIGCHANGE`
- Projection view: `ZC_S4A_CONFIGCHANGE`
- Interface behavior definition: `ZI_S4A_CONFIGCHANGE`
- Projection behavior definition: `ZC_S4A_CONFIGCHANGE`
- Behavior pool class: `ZBP_I_S4A_CONFIGCHANGE`
- Validation class: `ZCL_S4A_CFGCHG_VALIDATION`
- Service definition: `ZUI_S4A_CONFIGCHANGE`

## Design summary

- The RAP BO is managed and persistent on `ZS4A_CFGCHG`.
- `requestTransport` is an instance action.
- If `TransportNo` is already filled for a `ChangeId`, the action returns the existing number and does not create another transport.
- Four-eyes is validated outside the action logic by `ZCL_S4A_CFGCHG_VALIDATION`.
- Audit rows are staged during action processing and persisted in the RAP additional-save phase.
- The code intentionally never calls any release API.

## Activation order

1. Activate table definitions:
   - `ZS4A_CFGCHG`
   - `ZS4A_AUDLOG`
2. Activate CDS entities:
   - `ZI_S4A_CONFIGCHANGE`
   - `ZC_S4A_CONFIGCHANGE`
3. Activate the behavior definitions.
4. Activate:
   - `ZCL_S4A_CFGCHG_VALIDATION`
   - `ZBP_I_S4A_CONFIGCHANGE`
5. Activate service definition:
   - `ZUI_S4A_CONFIGCHANGE`
6. Create a service binding in ADT:
   - name: `ZUI_S4A_CONFIGCHANGE_O4`
   - type: OData V4 - UI

## Manual test flow

### Happy path

1. Create a `ConfigChange` record with:
   - `ChangeId`
   - `ShortDescription`
   - `RequestingUser`
   - `ApproverUser`
   - `RequestType`
   - `PayloadHash`
2. Invoke action `requestTransport`.
3. Confirm:
   - `TransportNo` is populated
   - transport description starts with `S4A:`
   - transport remains modifiable
   - one audit row is written

### Idempotent re-call

1. Invoke `requestTransport` again on the same `ChangeId`.
2. Confirm:
   - same `TransportNo` returned
   - no second transport created
   - second audit row written with idempotent outcome

### Four-eyes failure

1. Set `RequestingUser = ApproverUser`.
2. Invoke `requestTransport`.
3. Confirm:
   - RAP rejects the request
   - no transport is released
   - response is mapped as validation failure

## Important implementation notes

- The task required `CL_CTS_API`; the action code uses that OO wrapper and does not call the old `TR_*` function modules.
- Idempotency is centered on `ChangeId` as the persistent BO key, with RAP locking on the same root instance preventing duplicate transport creation for the same record.
- Audit persistence is deferred to additional save so a failing audit insert aborts the LUW.

## What still needs runtime verification

This repository was prepared locally without an attached ABAP runtime, so you still need to activate and verify in ADT:

- exact `CL_CTS_API` method signature in your system release
- the HTTP status exposed by your RAP service binding for four-eyes validation failures
- screenshots requested in the brief
