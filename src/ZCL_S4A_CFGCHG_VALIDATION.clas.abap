CLASS zcl_s4a_cfgchg_validation DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF ty_change,
              change_id       TYPE c LENGTH 32,
              requesting_user TYPE c LENGTH 12,
              approver_user   TYPE c LENGTH 12,
            END OF ty_change,
            ty_change_tab TYPE STANDARD TABLE OF ty_change WITH EMPTY KEY.

    TYPES: BEGIN OF ty_violation,
              change_id TYPE c LENGTH 32,
            END OF ty_violation,
            ty_violation_tab TYPE STANDARD TABLE OF ty_violation WITH EMPTY KEY.

    CLASS-METHODS validate_four_eyes
      IMPORTING
        it_changes TYPE ty_change_tab
      RETURNING
        VALUE(rt_violations) TYPE ty_violation_tab.
ENDCLASS.

CLASS zcl_s4a_cfgchg_validation IMPLEMENTATION.
  METHOD validate_four_eyes.
    LOOP AT it_changes ASSIGNING FIELD-SYMBOL(<ls_change>).
      IF <ls_change>-requesting_user = <ls_change>-approver_user.
        APPEND VALUE #( change_id = <ls_change>-change_id ) TO rt_violations.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.