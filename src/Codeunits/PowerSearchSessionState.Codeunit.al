namespace PowerSearch.BusinessCentral;

// SingleInstance = true means one instance per AL session (per user, per company).
// Variables survive page navigations within the same BC session.
// Used to skip the IsolatedStorage read in ControlReady after the first load,
// eliminating the ~700ms spinner delay on every page navigation.
codeunit 61556 "PowerSearch Session State"
{
    Access = Internal;
    SingleInstance = true;

    var
        RecentSearchesLoaded: Boolean;

    procedure IsRecentSearchesLoaded(): Boolean
    begin
        exit(RecentSearchesLoaded);
    end;

    procedure MarkRecentSearchesLoaded()
    begin
        RecentSearchesLoaded := true;
    end;
}
