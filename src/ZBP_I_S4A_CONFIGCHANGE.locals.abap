CLASS lhc_ConfigChange DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR ConfigChange RESULT result.

    METHODS requestTransport FOR MODIFY
      IMPORTING keys FOR ACTION ConfigChange~requestTransport RESULT result.

    METHODS validate_four_eyes FOR VALIDATE ON SAVE
      IMPORTING keys FOR ConfigChange~validate_four_eyes.

    METHODS create_audit_row
      IMPORTING
        iv_change_id       TYPE zs4a_audlog-change_id
        iv_transport_no    TYPE zs4a_audlog-transport_no
        iv_requesting_user TYPE zs4a_audlog-requesting_user
        iv_approver_user   TYPE zs4a_audlog-approver_user
        iv_payload_hash    TYPE zs4a_audlog-payload_hash
        iv_call_outcome    TYPE zs4a_audlog-call_outcome.
ENDCLASS.

CLASS lhc_ConfigChange IMPLEMENTATION.
  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD requestTransport.
    DATA lt_result TYPE TABLE FOR READ RESULT zi_s4a_configchange\\ConfigChange.
    DATA lv_transport_no TYPE zs4a_cfgchg-transport_no.
    DATA lv_created_new TYPE abap_bool.
    DATA lv_request_text TYPE string.
    DATA lv_timestamp TYPE zs4a_cfgchg-last_request_ts.
    DATA lv_outcome TYPE zs4a_audlog-call_outcome.

    READ ENTITIES OF zi_s4a_configchange IN LOCAL MODE
      ENTITY ConfigChange
      FIELDS ( ChangeId ShortDescription RequestingUser ApproverUser RequestType PayloadHash TransportNo )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_changes).

    LOOP AT lt_changes ASSIGNING FIELD-SYMBOL(<ls_change>).
      lv_transport_no = <ls_change>-TransportNo.
      lv_created_new = abap_false.
      lv_timestamp = utclong_current( ).

      IF lv_transport_no IS INITIAL.
        lv_request_text = |S4A: { <ls_change>-ChangeId } - { <ls_change>-ShortDescription }|.
        IF strlen( lv_request_text ) > 60.
          lv_request_text = lv_request_text(60).
        ENDIF.

        TRY.
            lv_transport_no = cl_cts_api=>create_transport_request(
              iv_request_text = lv_request_text
              iv_request_type = <ls_change>-RequestType
              iv_owner        = <ls_change>-RequestingUser ).
            lv_created_new = abap_true.
          CATCH cx_root INTO DATA(lx_cts).
            APPEND VALUE #( %tky = <ls_change>-%tky ) TO failed-configchange.
            APPEND VALUE #(
              %tky = <ls_change>-%tky
              %msg = new_message_with_text(
                severity = if_abap_behv_message=>severity-error
                text     = lx_cts->get_text( ) ) )
              TO reported-configchange.
            CONTINUE.
        ENDTRY.
      ENDIF.

      lv_outcome = COND #( WHEN lv_created_new = abap_true THEN 'CREATED' ELSE 'IDEMPOTENT' ).

      TRY.
          create_audit_row(
            iv_change_id       = <ls_change>-ChangeId
            iv_transport_no    = lv_transport_no
            iv_requesting_user = <ls_change>-RequestingUser
            iv_approver_user   = <ls_change>-ApproverUser
            iv_payload_hash    = <ls_change>-PayloadHash
            iv_call_outcome    = lv_outcome ).
        CATCH cx_root INTO DATA(lx_audit).
          APPEND VALUE #( %tky = <ls_change>-%tky ) TO failed-configchange.
          APPEND VALUE #(
            %tky = <ls_change>-%tky
            %msg = new_message_with_text(
              severity = if_abap_behv_message=>severity-error
              text     = lx_audit->get_text( ) ) )
            TO reported-configchange.
          CONTINUE.
      ENDTRY.

      IF lv_created_new = abap_true.
        MODIFY ENTITIES OF zi_s4a_configchange IN LOCAL MODE
          ENTITY ConfigChange
          UPDATE FIELDS ( TransportNo LastRequestTimestamp )
          WITH VALUE #(
            ( %tky                 = <ls_change>-%tky
              TransportNo          = lv_transport_no
              LastRequestTimestamp = lv_timestamp ) ).
      ENDIF.
    ENDLOOP.

    READ ENTITIES OF zi_s4a_configchange IN LOCAL MODE
      ENTITY ConfigChange
      ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT lt_result.

    result = VALUE #( FOR ls_result IN lt_result ( %tky = ls_result-%tky %param = ls_result ) ).
  ENDMETHOD.

  METHOD validate_four_eyes.
    READ ENTITIES OF zi_s4a_configchange IN LOCAL MODE
      ENTITY ConfigChange
      FIELDS ( ChangeId RequestingUser ApproverUser )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_changes).

    DATA lt_validation_input TYPE zcl_s4a_cfgchg_validation=>ty_change_tab.
    DATA lt_violations TYPE zcl_s4a_cfgchg_validation=>ty_violation_tab.

    lt_validation_input = VALUE #(
      FOR ls_change IN lt_changes
      ( change_id       = ls_change-ChangeId
        requesting_user = ls_change-RequestingUser
        approver_user   = ls_change-ApproverUser ) ).

    lt_violations = zcl_s4a_cfgchg_validation=>validate_four_eyes( lt_validation_input ).

    LOOP AT lt_changes ASSIGNING FIELD-SYMBOL(<ls_change2>).
      READ TABLE lt_violations WITH KEY change_id = <ls_change2>-ChangeId TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        APPEND VALUE #( %tky = <ls_change2>-%tky ) TO failed-configchange.
        APPEND VALUE #(
          %tky = <ls_change2>-%tky
          %msg = new_message_with_text(
            severity = if_abap_behv_message=>severity-error
            text     = |Four-eyes check failed for change { <ls_change2>-ChangeId }.| ) )
          TO reported-configchange.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD create_audit_row.
    DATA lv_timestamp TYPE zs4a_audlog-requested_at.
    DATA ls_audit TYPE zs4a_audlog.

    lv_timestamp = utclong_current( ).

    ls_audit-client = sy-mandt.
    ls_audit-audit_uuid = cl_system_uuid=>create_uuid_x16_static( ).
    ls_audit-change_id = iv_change_id.
    ls_audit-transport_no = iv_transport_no.
    ls_audit-requesting_user = iv_requesting_user.
    ls_audit-approver_user = iv_approver_user.
    ls_audit-requested_at = lv_timestamp.
    ls_audit-payload_hash = iv_payload_hash.
    ls_audit-call_outcome = iv_call_outcome.

    INSERT zs4a_audlog FROM @ls_audit.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE cx_sy_open_sql_db.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
