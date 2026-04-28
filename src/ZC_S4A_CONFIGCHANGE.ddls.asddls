@EndUserText.label: 'S4A Config Change Projection'
@AccessControl.authorizationCheck: #NOT_REQUIRED
define root view entity ZC_S4A_CONFIGCHANGE
  provider contract transactional_query
  as projection on ZI_S4A_CONFIGCHANGE
{
  key ChangeId,
      ShortDescription,
      RequestingUser,
      ApproverUser,
      RequestType,
      TransportNo,
      PayloadHash,
      LastRequestTimestamp,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt
}