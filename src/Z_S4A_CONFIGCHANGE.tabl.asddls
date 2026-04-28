@EndUserText.label: 'S4A Config Change'
@AbapCatalog.enhancement.category: #NOT_EXTENSIBLE
@AbapCatalog.tableCategory: #TRANSPARENT
@AbapCatalog.deliveryClass: #A
@AbapCatalog.dataMaintenance: #LIMITED
define table zs4a_cfgchg {
  key client          : abap.clnt not null;
  key change_id       : abap.char(32) not null;
  short_description   : abap.char(60);
  requesting_user     : abap.char(12);
  approver_user       : abap.char(12);
  request_type        : abap.char(1);
  transport_no        : abap.char(20);
  payload_hash        : abap.char(64);
  last_request_ts     : abap.utclong;
  created_by          : abap.char(12);
  created_at          : abap.utclong;
  last_changed_by     : abap.char(12);
  last_changed_at     : abap.utclong;
}