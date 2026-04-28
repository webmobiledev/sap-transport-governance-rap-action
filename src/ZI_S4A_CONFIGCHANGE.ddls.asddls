@EndUserText.label: 'S4A Config Change Root'
@AccessControl.authorizationCheck: #NOT_REQUIRED
define root view entity ZI_S4A_CONFIGCHANGE
  as select from zs4a_cfgchg
{
  key change_id                             as ChangeId,
      short_description                     as ShortDescription,
      requesting_user                       as RequestingUser,
      approver_user                         as ApproverUser,
      request_type                          as RequestType,
      transport_no                          as TransportNo,
      payload_hash                          as PayloadHash,
      last_request_ts                       as LastRequestTimestamp,
      created_by                            as CreatedBy,
      created_at                            as CreatedAt,
      last_changed_by                       as LastChangedBy,
      last_changed_at                       as LastChangedAt
}
