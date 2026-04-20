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
        SetupLoaded: Boolean;
        CachedSetup: Record "PowerSearch Setup";

    procedure IsRecentSearchesLoaded(): Boolean
    begin
        exit(RecentSearchesLoaded);
    end;

    procedure MarkRecentSearchesLoaded()
    begin
        RecentSearchesLoaded := true;
    end;

    procedure TryGetCachedSetup(var Setup: Record "PowerSearch Setup"): Boolean
    begin
        if not SetupLoaded then
            exit(false);

        Setup := CachedSetup;
        exit(true);
    end;

    procedure CacheSetup(Setup: Record "PowerSearch Setup")
    begin
        CachedSetup := Setup;
        SetupLoaded := true;
    end;

    procedure ClearSetupCache()
    begin
        Clear(CachedSetup);
        SetupLoaded := false;
    end;
}
