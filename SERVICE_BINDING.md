# Service Binding

Create the service binding in ADT with:

- Name: `ZUI_S4A_CONFIGCHANGE_O4`
- Service Definition: `ZUI_S4A_CONFIGCHANGE`
- Type: `OData V4 - UI`

After publishing:

1. Open the binding preview.
2. Create test data for `ConfigChange`.
3. Trigger action `requestTransport`.
4. Verify:
   - transport number is returned
   - four-eyes rejection is surfaced by RAP
   - the generated transport remains in `modifiable` state

