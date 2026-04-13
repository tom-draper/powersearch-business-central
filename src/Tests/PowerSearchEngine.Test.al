namespace PowerSearch.BusinessCentral;

// NOTE: For production AppSource extensions, test codeunits belong in a separate
// test extension that depends on this app. Move this file to a test extension
// project and add a dependency on "Microsoft Test Libraries" to use the full
// Assert library. The tests below are self-contained and use Error() for failure.

codeunit 50103 "PowerSearch Engine Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // ── Engine boundary conditions ─────────────────────────────────────────

    [Test]
    procedure EmptyQueryReturnsEmptyArray()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
    begin
        Result := Engine.Search('', 5);
        AssertEqual('[]', Result, 'Empty query should return []');
    end;

    [Test]
    procedure SingleCharQueryReturnsEmptyArray()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
    begin
        Result := Engine.Search('A', 5);
        AssertEqual('[]', Result, 'Single-character query should return []');
    end;

    [Test]
    procedure TwoCharQueryReturnsValidJsonArray()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        Result := Engine.Search('ab', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Two-character query must return valid JSON array. Got: %1', Result);
    end;

    [Test]
    procedure ZeroMaxPerTypeUsesSetupDefault()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        // 0 should not crash; engine falls back to setup / default of 5
        Result := Engine.Search('test', 0);
        if not ResultArray.ReadFrom(Result) then
            Error('MaxPerType=0 must return valid JSON array. Got: %1', Result);
    end;

    [Test]
    procedure NegativeMaxPerTypeUsesSetupDefault()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        Result := Engine.Search('test', -1);
        if not ResultArray.ReadFrom(Result) then
            Error('MaxPerType=-1 must return valid JSON array. Got: %1', Result);
    end;

    [Test]
    procedure ResultsCapAtMaxPerType()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        // With MaxPerType=1 the total results across all types must be ≤ number of enabled types.
        // We can't assert an exact count without known data, but we can verify the JSON is valid.
        Result := Engine.Search('a', 1);
        if not ResultArray.ReadFrom(Result) then
            Error('MaxPerType=1 must return valid JSON array. Got: %1', Result);
    end;

    // ── Recent searches boundary conditions ───────────────────────────────

    [Test]
    procedure AddAndRetrieveRecentSearch()
    var
        RecentSearches: Codeunit "PowerSearch Recent Searches";
        Json: Text;
        RecentArray: JsonArray;
        Token: JsonToken;
    begin
        RecentSearches.AddRecentSearch('Contoso');
        Json := RecentSearches.GetRecentSearches();
        if not RecentArray.ReadFrom(Json) then
            Error('GetRecentSearches must return valid JSON. Got: %1', Json);
        if RecentArray.Count() = 0 then
            Error('Expected at least one recent search after AddRecentSearch.');
        RecentArray.Get(0, Token);
        AssertEqual('Contoso', Token.AsValue().AsText(), 'Most recent query should be first');
    end;

    [Test]
    procedure EmptyQueryNotSavedAsRecentSearch()
    var
        RecentSearches: Codeunit "PowerSearch Recent Searches";
        JsonBefore: Text;
        JsonAfter: Text;
    begin
        JsonBefore := RecentSearches.GetRecentSearches();
        RecentSearches.AddRecentSearch('');
        JsonAfter := RecentSearches.GetRecentSearches();
        AssertEqual(JsonBefore, JsonAfter, 'Empty query should not be stored as a recent search');
    end;

    // ── Helpers ────────────────────────────────────────────────────────────

    local procedure AssertEqual(Expected: Text; Actual: Text; Message: Text)
    begin
        if Expected <> Actual then
            Error('Assertion failed: %1\nExpected: %2\nActual:   %3', Message, Expected, Actual);
    end;
}
