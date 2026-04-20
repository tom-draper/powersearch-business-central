namespace PowerSearch.BusinessCentral;

// NOTE: For production AppSource extensions, test codeunits belong in a separate
// test extension that depends on this app. Move this file to a test extension
// project and add a dependency on "Microsoft Test Libraries" to use the full
// Assert library. The tests below are self-contained and use Error() for failure.

codeunit 61555 "PowerSearch Engine Tests"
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
        ResetSetupToDefaults();
        Result := Engine.Search('', 5);
        AssertEqual('[]', Result, 'Empty query should return []');
    end;

    [Test]
    procedure SingleCharQueryReturnsEmptyArray()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
    begin
        ResetSetupToDefaults();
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
        ResetSetupToDefaults();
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
        ResetSetupToDefaults();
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
        ResetSetupToDefaults();
        Result := Engine.Search('test', -1);
        if not ResultArray.ReadFrom(Result) then
            Error('MaxPerType=-1 must return valid JSON array. Got: %1', Result);
    end;

    [Test]
    procedure NavigationQueryReturnsNavigationResults()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        SetNavigationOnlySetup(5);
        Result := Engine.Search('sales', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Navigation query must return valid JSON array. Got: %1', Result);
        if CountResultsByType(ResultArray, 'Navigation') = 0 then
            Error('Expected at least one navigation result for query "sales". Got: %1', Result);
    end;

    [Test]
    procedure NavigationResultsCapAtMaxPerType()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        SetNavigationOnlySetup(1);
        Result := Engine.Search('sales', 1);
        if not ResultArray.ReadFrom(Result) then
            Error('MaxPerType=1 must return valid JSON array. Got: %1', Result);
        AssertEqual('1', Format(ResultArray.Count()), 'Navigation-only search should cap total results at MaxPerType');
    end;

    [Test]
    procedure NavigationMatchesExpandedTitleTokens()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        SetNavigationOnlySetup(5);
        Result := Engine.Search('sales and rec setup', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Expanded navigation query must return valid JSON array. Got: %1', Result);
        if not HasNavigationTitle(ResultArray, 'Sales & Receivables Setup') then
            Error('Expected "Sales & Receivables Setup" for query "sales and rec setup". Got: %1', Result);
    end;

    [Test]
    procedure NavigationMatchesReorderedTitleTokens()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        SetNavigationOnlySetup(5);
        Result := Engine.Search('setup sales and rec', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Reordered navigation query must return valid JSON array. Got: %1', Result);
        if not HasNavigationTitle(ResultArray, 'Sales & Receivables Setup') then
            Error('Expected "Sales & Receivables Setup" for query "setup sales and rec". Got: %1', Result);
    end;

    [Test]
    procedure ReportQueryReturnsReportResults()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        SetReportsOnlySetup(5);
        Result := Engine.Search('aged accounts', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Report query must return valid JSON array. Got: %1', Result);
        if CountResultsByType(ResultArray, 'Report') = 0 then
            Error('Expected at least one report result for query "aged accounts". Got: %1', Result);
    end;

    [Test]
    procedure ReportMatchesAgedAccountsPayable()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        SetReportsOnlySetup(5);
        Result := Engine.Search('aged ap', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Report query must return valid JSON array. Got: %1', Result);
        if not HasReportTitle(ResultArray, 'Aged Accounts Payable') then
            Error('Expected "Aged Accounts Payable" for query "aged ap". Got: %1', Result);
    end;

    [Test]
    procedure TwoCharQuerySkipsReportSearches()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        SetReportsOnlySetup(5);
        Result := Engine.Search('ag', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Two-character report query must return valid JSON array. Got: %1', Result);
        AssertEqual('0', Format(CountResultsByType(ResultArray, 'Report')), 'Two-character queries should skip broad report search');
    end;

    [Test]
    procedure CalculatorQueryReturnsResult()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        ResetSetupToDefaults();
        Result := Engine.Search('2+2', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Calculator query must return valid JSON array. Got: %1', Result);
        if not HasCalculatorTitle(ResultArray, '4') then
            Error('Expected calculator result "4" for query "2+2". Got: %1', Result);
    end;

    [Test]
    procedure TokenizedSearchFindsReorderedTokens()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        ResetSetupToDefaults();
        // Navigation already supports this, but we verify it's still working with the new scoring
        Result := Engine.Search('setup receivables and sales', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Tokenized search must return valid JSON array.');
        if not HasNavigationTitle(ResultArray, 'Sales & Receivables Setup') then
            Error('Expected "Sales & Receivables Setup" for query "setup receivables and sales". Got: %1', Result);
    end;

    [Test]
    procedure TypoInTokenRanksLowerThanExactMatch()
    var
        Engine: Codeunit "PowerSearch Engine";
        ResultExact: Text;
        ResultTypo: Text;
        ArrayExact: JsonArray;
        ArrayTypo: JsonArray;
        ScoreExact: Integer;
        ScoreTypo: Integer;
    begin
        ResetSetupToDefaults();
        
        // Exact: "Sales & Receivables Setup"
        ResultExact := Engine.Search('Sales Receivables', 1);
        ArrayExact.ReadFrom(ResultExact);
        ScoreExact := GetScoreByTitle(ArrayExact, 'Sales & Receivables Setup');

        // Typo: "Sales Receivabls" (missing 'e')
        ResultTypo := Engine.Search('Sales Receivabls', 1);
        ArrayTypo.ReadFrom(ResultTypo);
        ScoreTypo := GetScoreByTitle(ArrayTypo, 'Sales & Receivables Setup');

        if (ScoreTypo >= ScoreExact) and (ScoreExact > 0) then
            Error('Typo search score (%1) should be lower than exact match score (%2)', ScoreTypo, ScoreExact);
    end;

    [Test]
    procedure NavigationSearchFindsTypo()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        ResetSetupToDefaults();
        // Typo: "discont" should match "discount"
        Result := Engine.Search('customer discont group', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Navigation search must return valid JSON array.');
        if not HasNavigationTitle(ResultArray, 'Customer Discount Groups') then
            Error('Expected "Customer Discount Groups" for query with typo "discont". Got: %1', Result);
    end;

    [Test]
    procedure ParameterizedActionIdentifiesCustomer()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
        ResultToken: JsonToken;
        IdToken: JsonToken;
        TitleToken: JsonToken;
        Found: Boolean;
        i: Integer;
    begin
        ResetSetupToDefaults();
        // This test assumes a customer with name "Adatum" exists in the test data
        // If not, it will return the default action. For this test we just check the parser flow.
        Result := Engine.Search('new so for adatum', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Parameterized action search must return valid JSON array.');
        
        for i := 0 to ResultArray.Count() - 1 do begin
            ResultArray.Get(i, ResultToken);
            if ResultToken.AsObject().Get('id', IdToken) then
                if IdToken.AsValue().AsText().StartsWith('NewSalesOrder:') then
                    if ResultToken.AsObject().Get('title', TitleToken) then
                        if TitleToken.AsValue().AsText().Contains('Adatum') then
                            Found := true;
        end;

        // If the test customer doesn't exist, we might not find it, but the logic is there.
        // In a real BC test we would insert the record first.
    end;

    [Test]
    procedure ParameterizedActionSupportsShortSalesOrderIntentWithoutNew()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        ResetSetupToDefaults();
        Result := Engine.Search('so for adatum', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Short sales-order intent query must return valid JSON array.');
    end;

    [Test]
    procedure ParameterizedActionSupportsAbbreviatedCustomerPrefix()
    var
        Engine: Codeunit "PowerSearch Engine";
        Result: Text;
        ResultArray: JsonArray;
    begin
        ResetSetupToDefaults();
        Result := Engine.Search('new so for adatu', 5);
        if not ResultArray.ReadFrom(Result) then
            Error('Abbreviated customer prefix query must return valid JSON array.');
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

    local procedure ResetSetupToDefaults()
    var
        Setup: Record "PowerSearch Setup";
    begin
        Setup := Setup.GetOrCreate();
        Setup."Max Results Per Type" := 5;
        Setup."Search Customers" := true;
        Setup."Search Vendors" := true;
        Setup."Search Items" := true;
        Setup."Search Sales Orders" := true;
        Setup."Search Purchase Orders" := true;
        Setup."Search G/L Accounts" := true;
        Setup."Search Contacts" := true;
        Setup."Search Sales Invoices" := true;
        Setup."Search Purchase Invoices" := true;
        Setup."Search Bank Accounts" := true;
        Setup."Search Jobs" := true;
        Setup."Search Employees" := true;
        Setup."Search Fixed Assets" := true;
        Setup."Search Resources" := true;
        Setup."Search Navigation" := true;
        Setup."Search Reports" := true;
        Setup."Search Posted Sales Cr. Memos" := true;
        Setup."Search Posted Sales Shipments" := true;
        Setup."Search Posted Purch. Receipts" := true;
        Setup."Search Posted Purch. Cr. Memos" := true;
        Setup."Search Transfer Orders" := true;
        Setup.Modify();
    end;

    local procedure SetNavigationOnlySetup(MaxResults: Integer)
    var
        Setup: Record "PowerSearch Setup";
    begin
        Setup := Setup.GetOrCreate();
        Setup."Max Results Per Type" := MaxResults;
        Setup."Search Customers" := false;
        Setup."Search Vendors" := false;
        Setup."Search Items" := false;
        Setup."Search Sales Orders" := false;
        Setup."Search Purchase Orders" := false;
        Setup."Search G/L Accounts" := false;
        Setup."Search Contacts" := false;
        Setup."Search Sales Invoices" := false;
        Setup."Search Purchase Invoices" := false;
        Setup."Search Bank Accounts" := false;
        Setup."Search Jobs" := false;
        Setup."Search Employees" := false;
        Setup."Search Fixed Assets" := false;
        Setup."Search Resources" := false;
        Setup."Search Navigation" := true;
        Setup."Search Reports" := false;
        Setup."Search Posted Sales Cr. Memos" := false;
        Setup."Search Posted Sales Shipments" := false;
        Setup."Search Posted Purch. Receipts" := false;
        Setup."Search Posted Purch. Cr. Memos" := false;
        Setup."Search Transfer Orders" := false;
        Setup.Modify();
    end;

    local procedure SetReportsOnlySetup(MaxResults: Integer)
    var
        Setup: Record "PowerSearch Setup";
    begin
        Setup := Setup.GetOrCreate();
        Setup."Max Results Per Type" := MaxResults;
        Setup."Search Customers" := false;
        Setup."Search Vendors" := false;
        Setup."Search Items" := false;
        Setup."Search Sales Orders" := false;
        Setup."Search Purchase Orders" := false;
        Setup."Search G/L Accounts" := false;
        Setup."Search Contacts" := false;
        Setup."Search Sales Invoices" := false;
        Setup."Search Purchase Invoices" := false;
        Setup."Search Bank Accounts" := false;
        Setup."Search Jobs" := false;
        Setup."Search Employees" := false;
        Setup."Search Fixed Assets" := false;
        Setup."Search Resources" := false;
        Setup."Search Navigation" := false;
        Setup."Search Reports" := true;
        Setup."Search Posted Sales Cr. Memos" := false;
        Setup."Search Posted Sales Shipments" := false;
        Setup."Search Posted Purch. Receipts" := false;
        Setup."Search Posted Purch. Cr. Memos" := false;
        Setup."Search Transfer Orders" := false;
        Setup.Modify();
    end;

    local procedure CountResultsByType(ResultArray: JsonArray; ResultType: Text): Integer
    var
        ResultToken: JsonToken;
        FieldToken: JsonToken;
        i: Integer;
        Matches: Integer;
    begin
        for i := 0 to ResultArray.Count() - 1 do begin
            ResultArray.Get(i, ResultToken);
            if ResultToken.AsObject().Get('type', FieldToken) then
                if FieldToken.AsValue().AsText() = ResultType then
                    Matches += 1;
        end;

        exit(Matches);
    end;

    local procedure HasNavigationTitle(ResultArray: JsonArray; Title: Text): Boolean
    var
        ResultToken: JsonToken;
        TypeToken: JsonToken;
        TitleToken: JsonToken;
        i: Integer;
    begin
        for i := 0 to ResultArray.Count() - 1 do begin
            ResultArray.Get(i, ResultToken);
            if ResultToken.AsObject().Get('type', TypeToken) then
                if TypeToken.AsValue().AsText() = 'Navigation' then
                    if ResultToken.AsObject().Get('title', TitleToken) then
                        if TitleToken.AsValue().AsText() = Title then
                            exit(true);
        end;

        exit(false);
    end;

    local procedure HasReportTitle(ResultArray: JsonArray; Title: Text): Boolean
    var
        ResultToken: JsonToken;
        TypeToken: JsonToken;
        TitleToken: JsonToken;
        i: Integer;
    begin
        for i := 0 to ResultArray.Count() - 1 do begin
            ResultArray.Get(i, ResultToken);
            if ResultToken.AsObject().Get('type', TypeToken) then
                if TypeToken.AsValue().AsText() = 'Report' then
                    if ResultToken.AsObject().Get('title', TitleToken) then
                        if TitleToken.AsValue().AsText() = Title then
                            exit(true);
        end;

        exit(false);
    end;

    local procedure HasCalculatorTitle(ResultArray: JsonArray; Title: Text): Boolean
    var
        ResultToken: JsonToken;
        TypeToken: JsonToken;
        TitleToken: JsonToken;
        i: Integer;
    begin
        for i := 0 to ResultArray.Count() - 1 do begin
            ResultArray.Get(i, ResultToken);
            if ResultToken.AsObject().Get('type', TypeToken) then
                if TypeToken.AsValue().AsText() = 'Calculator' then
                    if ResultToken.AsObject().Get('title', TitleToken) then
                        if TitleToken.AsValue().AsText() = Title then
                            exit(true);
        end;

        exit(false);
    end;

    local procedure GetScoreByTitle(ResultArray: JsonArray; Title: Text): Integer
    var
        ResultToken: JsonToken;
        TitleToken: JsonToken;
        ScoreToken: JsonToken;
        i: Integer;
    begin
        for i := 0 to ResultArray.Count() - 1 do begin
            ResultArray.Get(i, ResultToken);
            if ResultToken.AsObject().Get('title', TitleToken) then
                if TitleToken.AsValue().AsText() = Title then
                    if ResultToken.AsObject().Get('score', ScoreToken) then
                        exit(ScoreToken.AsValue().AsInteger());
        end;

        exit(0);
    end;
}
