namespace PowerSearch.BusinessCentral;

/// Extends PS-USER with the ability to modify the PowerSearch Setup.
/// Assign this to administrators who configure the extension.
permissionset 61580 "PS-ADMIN"
{
    Assignable = true;
    Caption = 'PowerSearch - Admin';
    IncludedPermissionSets = "PS-USER";
    Permissions =
        tabledata "PowerSearch Setup" = RIMD;
}
