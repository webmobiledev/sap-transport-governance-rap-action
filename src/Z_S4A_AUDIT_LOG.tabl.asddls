@EndUserText.label: 'S4A Audit Log'
@AbapCatalog.enhancement.category: #NOT_EXTENSIBLE
@AbapCatalog.tableCategory: #TRANSPARENT
@AbapCatalog.deliveryClass: #A
@AbapCatalog.dataMaintenance: #LIMITED
define table zs4a_audlog {
  key client          : abap.clnt not null;
  key audit_uuid      : sysuuid_x16 not null;
  change_id           : abap.char(32);
  transport_no        : abap.char(20);
  requesting_user     : abap.char(12);
  approver_user       : abap.char(12);
  requested_at        : abap.utclong;
  payload_hash        : abap.char(64);
  call_outcome        : abap.char(12);
}