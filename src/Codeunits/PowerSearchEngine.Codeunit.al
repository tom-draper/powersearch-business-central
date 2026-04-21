namespace PowerSearch.BusinessCentral;

using Microsoft.Assembly.Document;
using Microsoft.Assembly.History;
using Microsoft.Assembly.Setup;
using Microsoft.Bank.Check;
using Microsoft.Bank.Payment;
using Microsoft.Bank.Statement;
using Microsoft.CRM.Campaign;
using Microsoft.CRM.Interaction;
using Microsoft.CRM.Opportunity;
using Microsoft.CRM.Segment;
using Microsoft.CRM.Setup;
using Microsoft.CRM.Task;
using Microsoft.CRM.Team;
using Microsoft.CostAccounting.Account;
using Microsoft.CostAccounting.Journal;
using Microsoft.CostAccounting.Ledger;
using Microsoft.EServices.EDocument;
using Microsoft.Finance.GeneralLedger.Budget;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.SalesTax;
using Microsoft.Finance.VAT.Ledger;
using Microsoft.Finance.VAT.Reporting;
using Microsoft.Finance.VAT.Setup;
using Microsoft.FixedAssets.Depreciation;
using Microsoft.FixedAssets.Insurance;
using Microsoft.FixedAssets.Journal;
using Microsoft.FixedAssets.Ledger;
using Microsoft.Foundation.Reporting;
using Microsoft.HumanResources.Absence;
using Microsoft.HumanResources.Setup;
using Microsoft.Inventory.Requisition;
using Microsoft.Inventory.Setup;
using Microsoft.Manufacturing.Capacity;
using Microsoft.Manufacturing.Document;
using Microsoft.Manufacturing.Forecast;
using Microsoft.Manufacturing.Journal;
using Microsoft.Manufacturing.MachineCenter;
using Microsoft.Manufacturing.ProductionBOM;
using Microsoft.Manufacturing.Routing;
using Microsoft.Manufacturing.Setup;
using Microsoft.Manufacturing.WorkCenter;
using Microsoft.Projects.Project.Journal;
using Microsoft.Projects.Project.Ledger;
using Microsoft.Projects.Project.Planning;
using Microsoft.Projects.Project.Setup;
using Microsoft.Projects.TimeSheet;
using Microsoft.Purchases.Setup;
using Microsoft.Sales.Customer;
using Microsoft.Purchases.Vendor;
using Microsoft.Inventory.Item;
using Microsoft.Sales.Document;
using Microsoft.Purchases.Document;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.CRM.Contact;
using Microsoft.Sales.FinanceCharge;
using Microsoft.Sales.History;
using Microsoft.Purchases.History;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Sales.Pricing;
using Microsoft.Sales.Setup;
using Microsoft.HumanResources.Employee;
using Microsoft.Foundation.NoSeries;
using Microsoft.Service.Contract;
using Microsoft.Service.Document;
using Microsoft.Service.History;
using Microsoft.Service.Item;
using Microsoft.Service.Setup;
using Microsoft.Warehouse.Activity;
using Microsoft.Warehouse.Document;
using Microsoft.Warehouse.History;
using Microsoft.Warehouse.InternalDocument;
using Microsoft.Warehouse.Setup;
using Microsoft.Warehouse.Structure;
using System.Apps;
using System.Automation;
using System.Email;
using System.Security.AccessControl;
using System.Security.User;
using System.Reflection;
using Microsoft.Finance.Dimension;
using Microsoft.Finance.Currency;
using Microsoft.Foundation.Company;
using Microsoft.Bank.Reconciliation;
using Microsoft.FixedAssets.FixedAsset;
using Microsoft.Inventory.Counting.Journal;
using Microsoft.Inventory.Transfer;
using Microsoft.Inventory.Journal;
using Microsoft.Inventory.Location;
using Microsoft.Bank.Ledger;
using System.Environment.Configuration;
using Microsoft.CashFlow.Setup;
using System.Integration;
using System.IO;
using Microsoft.Sales.Reminder;
using Microsoft.Bank.Setup;
using Microsoft.Shared.Report;
using Microsoft.FixedAssets.Setup;
using Microsoft.Foundation.Task;
using Microsoft.Inventory.Ledger;
using Microsoft.Purchases.Payables;
using Microsoft.Sales.Receivables;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Bank.BankAccount;
using Microsoft.Projects.Project.Job;
using Microsoft.Projects.Resources.Resource;
using System.Threading;

codeunit 61552 "PowerSearch Engine"
{
    /// Returns a JSON array of search results across enabled BC entities.
    /// Query must be at least 2 characters.
    /// MaxPerType: 0 = read from PowerSearch Setup; >0 = override the setup value.
    procedure Search(Query: Text; MaxPerType: Integer): Text
    var
        Setup: Record "PowerSearch Setup";
        Telemetry: Codeunit "PowerSearch Telemetry";
        ResultArray: JsonArray;
        ResultText: Text;
        IsCurrencyConversion: Boolean;
        ActionId: Text;
        DisplayTitle: Text;
        IsShortQuery: Boolean;
    begin
        if StrLen(Query) < 2 then
            exit('[]');

        TryGetSetup(Setup);

        if MaxPerType <= 0 then
            MaxPerType := Setup."Max Results Per Type";
        if MaxPerType <= 0 then
            MaxPerType := 5;
        if MaxPerType > 25 then
            MaxPerType := 25;

        IsShortQuery := StrLen(Query) <= 2;

        // Parameterized create-intent queries are explicit enough that we can
        // return immediately instead of paying for the full global search fan-out.
        if Setup."Search Navigation" and TryParseParameterizedAction(Query, ActionId, DisplayTitle) then begin
            AddStandaloneParsedActionResult(ActionId, DisplayTitle, ResultArray);
            ResultArray.WriteTo(ResultText);
            Telemetry.LogSearch(StrLen(Query), ResultArray.Count());
            exit(ResultText);
        end;

        if Setup."Search Navigation" then SearchNavigation(Query, MaxPerType, ResultArray);
        if Setup."Search Reports" and (not IsShortQuery) then SearchReports(Query, MaxPerType, ResultArray);
        TryGetCalculator(Query, ResultArray);

        // Currency conversion is checked before record searches so we can skip
        // them entirely when matched — "100 GBP to EUR" will never match a
        // customer name, and sending it to SetFilter would just add latency.
        IsCurrencyConversion := TryGetCurrencyConversion(Query, ResultArray);

        if not IsCurrencyConversion then begin
            // Strip BC filter-operator characters before using the query in SetFilter
            // calls.  Characters like '=', '<', '>' are interpreted as filter operators
            // and produce "Did not expect '='" errors when embedded in @*...*  patterns.
            Query := SanitizeQueryForFilter(Query);

            if IsShortQuery then
                SearchShortQueryRecords(Query, MaxPerType, Setup, ResultArray)
            else begin
                if Setup."Search Customers" then SearchCustomers(Query, MaxPerType, ResultArray);
                if Setup."Search Vendors" then SearchVendors(Query, MaxPerType, ResultArray);
                if Setup."Search Items" then SearchItems(Query, MaxPerType, ResultArray);
                if Setup."Search Contacts" then SearchContacts(Query, MaxPerType, ResultArray);
                if Setup."Search Sales Orders" then SearchSalesOrders(Query, MaxPerType, ResultArray);
                if Setup."Search Purchase Orders" then SearchPurchaseOrders(Query, MaxPerType, ResultArray);
                if Setup."Search Sales Invoices" then SearchSalesInvoices(Query, MaxPerType, ResultArray);
                if Setup."Search Purchase Invoices" then SearchPurchaseInvoices(Query, MaxPerType, ResultArray);
                if Setup."Search Posted Sales Cr. Memos" then SearchPostedSalesCreditMemos(Query, MaxPerType, ResultArray);
                if Setup."Search Posted Sales Shipments" then SearchPostedSalesShipments(Query, MaxPerType, ResultArray);
                if Setup."Search Posted Purch. Receipts" then SearchPostedPurchaseReceipts(Query, MaxPerType, ResultArray);
                if Setup."Search Posted Purch. Cr. Memos" then SearchPostedPurchaseCreditMemos(Query, MaxPerType, ResultArray);
                if Setup."Search Transfer Orders" then SearchTransferOrders(Query, MaxPerType, ResultArray);
                if Setup."Search G/L Accounts" then SearchGLAccounts(Query, MaxPerType, ResultArray);
                if Setup."Search Bank Accounts" then SearchBankAccounts(Query, MaxPerType, ResultArray);
                if Setup."Search Jobs" then SearchJobs(Query, MaxPerType, ResultArray);
                if Setup."Search Employees" then SearchEmployees(Query, MaxPerType, ResultArray);
                if Setup."Search Fixed Assets" then SearchFixedAssets(Query, MaxPerType, ResultArray);
                if Setup."Search Resources" then SearchResources(Query, MaxPerType, ResultArray);
            end;
        end;

        ResultArray.WriteTo(ResultText);

        Telemetry.LogSearch(StrLen(Query), ResultArray.Count());

        exit(ResultText);
    end;

    local procedure SearchShortQueryRecords(Query: Text; MaxPerType: Integer; Setup: Record "PowerSearch Setup"; var ResultArray: JsonArray)
    begin
        // Two-character queries are disproportionately expensive because the
        // wildcard record filters fan out very broadly. Keep the short-query
        // mode focused on the most common, highest-value entity types.
        if Setup."Search Customers" then SearchCustomers(Query, MaxPerType, ResultArray);
        if Setup."Search Vendors" then SearchVendors(Query, MaxPerType, ResultArray);
        if Setup."Search Items" then SearchItems(Query, MaxPerType, ResultArray);
        if Setup."Search G/L Accounts" then SearchGLAccounts(Query, MaxPerType, ResultArray);
    end;

    /// Reads the setup record, falling back to all-enabled defaults if absent.
    /// Does NOT write to the database — use Setup page to create the record.
    local procedure TryGetSetup(var Setup: Record "PowerSearch Setup")
    var
        SessionState: Codeunit "PowerSearch Session State";
    begin
        if SessionState.TryGetCachedSetup(Setup) then
            exit;

        if Setup.Get('') then
            SessionState.CacheSetup(Setup)
        else begin
            Setup.Init();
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
            Setup."Search Reports" := true;
            Setup."Search Posted Sales Cr. Memos" := true;
            Setup."Search Posted Sales Shipments" := true;
            Setup."Search Posted Purch. Receipts" := true;
            Setup."Search Posted Purch. Cr. Memos" := true;
            Setup."Search Transfer Orders" := true;
            Setup."Search Navigation" := true;
        end;

        SessionState.CacheSetup(Setup);
    end;

    local procedure GetEntityScanLimit(Query: Text): Integer
    begin
        if StrLen(Query) <= 2 then
            exit(120);
        if StrLen(Query) <= 4 then
            exit(250);
        exit(500);
    end;

    /// Score a result for relevance ranking (higher = more relevant).
    /// Scores: exact match=100, starts-with=95/90, token-match=40-80.
    local procedure CalcScore(RecNo: Text; RecTitle: Text; Query: Text): Integer
    var
        NoLower, TitleLower, QueryLower : Text;
        QueryTokenCount, TokenMatchCount, FinalScore : Integer;
    begin
        NoLower := LowerCase(RecNo);
        TitleLower := LowerCase(RecTitle);
        QueryLower := LowerCase(Query);

        // 1. Exact matches (highest priority)
        if (NoLower = QueryLower) or (TitleLower = QueryLower) then exit(100);

        // 2. ID/No. starts-with
        if StrPos(NoLower, QueryLower) = 1 then exit(95);

        // 3. Title starts-with
        if StrPos(TitleLower, QueryLower) = 1 then exit(90);

        // 4. Token-based matching.
        // CountMatchingTokens already supports token-level typo tolerance, so
        // avoid a full query-vs-title Levenshtein pass for every candidate.
        QueryTokenCount := CountTokens(QueryLower);
        if QueryTokenCount = 0 then
            exit(20);
        TokenMatchCount := CountMatchingTokens(QueryLower, TitleLower);

        if TokenMatchCount > 0 then begin
            FinalScore := 44 + Round(32 * (TokenMatchCount / QueryTokenCount), 1);

            if StrPos(TitleLower, QueryLower) > 0 then
                FinalScore += 6;

            if TokensMatchInOrder(QueryLower, TitleLower) then
                FinalScore += 6;

            if FinalScore > 88 then
                FinalScore := 88;
            exit(FinalScore);
        end;

        exit(20);
    end;

    local procedure SearchCustomers(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Customer: Record Customer;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        Customer.SetLoadFields("No.", Name, City, "Country/Region Code", "Phone No.", "E-Mail", Contact);
        Customer.ReadIsolation := IsolationLevel::ReadUncommitted;
        Customer.FilterGroup(-1);
        Customer.SetFilter("No.", '@' + Query + '*');
        Customer.SetFilter(Name, TokenFilter);
        Customer.SetFilter("Phone No.", '@*' + Query + '*');
        Customer.SetFilter("E-Mail", '@*' + Query + '*');
        Customer.SetFilter(Contact, TokenFilter);
        Customer.FilterGroup(0);

        if Customer.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'Customer');
                Obj.Add('id', Customer."No.");
                Obj.Add('title', Customer.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Customer.City, Customer."Country/Region Code"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Customer."No.", Customer.Name, Query));
            until (Customer.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchVendors(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Vendor: Record Vendor;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        Vendor.SetLoadFields("No.", Name, City, "Country/Region Code", "Phone No.", Contact);
        Vendor.ReadIsolation := IsolationLevel::ReadUncommitted;
        Vendor.FilterGroup(-1);
        Vendor.SetFilter("No.", '@' + Query + '*');
        Vendor.SetFilter(Name, TokenFilter);
        Vendor.SetFilter("Phone No.", '@*' + Query + '*');
        Vendor.SetFilter(Contact, TokenFilter);
        Vendor.FilterGroup(0);

        if Vendor.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'Vendor');
                Obj.Add('id', Vendor."No.");
                Obj.Add('title', Vendor.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Vendor.City, Vendor."Country/Region Code"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Vendor."No.", Vendor.Name, Query));
            until (Vendor.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchItems(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Item: Record Item;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        Item.SetLoadFields("No.", Description, "Description 2", "Vendor Item No.", "Base Unit of Measure");
        Item.ReadIsolation := IsolationLevel::ReadUncommitted;
        Item.FilterGroup(-1);
        Item.SetFilter("No.", '@' + Query + '*');
        Item.SetFilter(Description, TokenFilter);
        Item.SetFilter("Description 2", TokenFilter);
        Item.SetFilter("Vendor Item No.", '@*' + Query + '*');
        Item.FilterGroup(0);

        if Item.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'Item');
                Obj.Add('id', Item."No.");
                Obj.Add('title', Item.Description);
                Obj.Add('subtitle', Item."No." + ' · ' + Format(Item."Base Unit of Measure"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Item."No.", Item.Description, Query));
            until (Item.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchContacts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Contact: Record Contact;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        Contact.SetLoadFields("No.", Name, "Phone No.", "E-Mail", "Company Name");
        Contact.ReadIsolation := IsolationLevel::ReadUncommitted;
        Contact.FilterGroup(-1);
        Contact.SetFilter("No.", '@' + Query + '*');
        Contact.SetFilter(Name, TokenFilter);
        Contact.SetFilter("Phone No.", '@*' + Query + '*');
        Contact.SetFilter("E-Mail", '@*' + Query + '*');
        Contact.FilterGroup(0);

        if Contact.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'Contact');
                Obj.Add('id', Contact."No.");
                Obj.Add('title', Contact.Name);
                Obj.Add('subtitle', BuildContactSubtitle(Contact."Company Name", Contact."Phone No."));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Contact."No.", Contact.Name, Query));
            until (Contact.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchSalesOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesHeader: Record "Sales Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        SalesHeader.SetLoadFields("No.", "Document Type", "Sell-to Customer Name", "External Document No.");
        SalesHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        SalesHeader.SetRange("Document Type", SalesHeader."Document Type"::Order);
        SalesHeader.FilterGroup(-1);
        SalesHeader.SetFilter("No.", '@' + Query + '*');
        SalesHeader.SetFilter("Sell-to Customer Name", TokenFilter);
        SalesHeader.SetFilter("External Document No.", TokenFilter);
        SalesHeader.FilterGroup(0);

        if SalesHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'SalesOrder');
                Obj.Add('id', SalesHeader."No.");
                Obj.Add('title', 'SO ' + SalesHeader."No.");
                Obj.Add('subtitle', SalesHeader."Sell-to Customer Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(SalesHeader."No.", SalesHeader."Sell-to Customer Name", Query));
            until (SalesHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchPurchaseOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchaseHeader: Record "Purchase Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        PurchaseHeader.SetLoadFields("No.", "Document Type", "Buy-from Vendor Name", "Vendor Order No.");
        PurchaseHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        PurchaseHeader.SetRange("Document Type", PurchaseHeader."Document Type"::Order);
        PurchaseHeader.FilterGroup(-1);
        PurchaseHeader.SetFilter("No.", '@' + Query + '*');
        PurchaseHeader.SetFilter("Buy-from Vendor Name", TokenFilter);
        PurchaseHeader.SetFilter("Vendor Order No.", TokenFilter);
        PurchaseHeader.FilterGroup(0);

        if PurchaseHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'PurchaseOrder');
                Obj.Add('id', PurchaseHeader."No.");
                Obj.Add('title', 'PO ' + PurchaseHeader."No.");
                Obj.Add('subtitle', PurchaseHeader."Buy-from Vendor Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(PurchaseHeader."No.", PurchaseHeader."Buy-from Vendor Name", Query));
            until (PurchaseHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchSalesInvoices(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesInvHeader: Record "Sales Invoice Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        SalesInvHeader.SetLoadFields("No.", "Sell-to Customer Name", "External Document No.");
        SalesInvHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        SalesInvHeader.FilterGroup(-1);
        SalesInvHeader.SetFilter("No.", '@' + Query + '*');
        SalesInvHeader.SetFilter("Sell-to Customer Name", TokenFilter);
        SalesInvHeader.SetFilter("External Document No.", TokenFilter);
        SalesInvHeader.FilterGroup(0);

        if SalesInvHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'SalesInvoice');
                Obj.Add('id', SalesInvHeader."No.");
                Obj.Add('title', 'SI ' + SalesInvHeader."No.");
                Obj.Add('subtitle', SalesInvHeader."Sell-to Customer Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(SalesInvHeader."No.", SalesInvHeader."Sell-to Customer Name", Query));
            until (SalesInvHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchPurchaseInvoices(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchInvHeader: Record "Purch. Inv. Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        PurchInvHeader.SetLoadFields("No.", "Buy-from Vendor Name");
        PurchInvHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        PurchInvHeader.FilterGroup(-1);
        PurchInvHeader.SetFilter("No.", '@' + Query + '*');
        PurchInvHeader.SetFilter("Buy-from Vendor Name", TokenFilter);
        PurchInvHeader.FilterGroup(0);

        if PurchInvHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'PurchaseInvoice');
                Obj.Add('id', PurchInvHeader."No.");
                Obj.Add('title', 'PI ' + PurchInvHeader."No.");
                Obj.Add('subtitle', PurchInvHeader."Buy-from Vendor Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(PurchInvHeader."No.", PurchInvHeader."Buy-from Vendor Name", Query));
            until (PurchInvHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchGLAccounts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        GLAccount: Record "G/L Account";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        GLAccount.SetLoadFields("No.", Name, "Account Type");
        GLAccount.ReadIsolation := IsolationLevel::ReadUncommitted;
        GLAccount.FilterGroup(-1);
        GLAccount.SetFilter("No.", '@' + Query + '*');
        GLAccount.SetFilter(Name, TokenFilter);
        GLAccount.FilterGroup(0);

        if GLAccount.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'GLAccount');
                Obj.Add('id', GLAccount."No.");
                Obj.Add('title', GLAccount.Name);
                Obj.Add('subtitle', GLAccount."No." + ' · ' + Format(GLAccount."Account Type"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(GLAccount."No.", GLAccount.Name, Query));
            until (GLAccount.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchBankAccounts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        BankAccount: Record "Bank Account";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        BankAccount.SetLoadFields("No.", Name, "Bank Account No.");
        BankAccount.ReadIsolation := IsolationLevel::ReadUncommitted;
        BankAccount.FilterGroup(-1);
        BankAccount.SetFilter("No.", '@' + Query + '*');
        BankAccount.SetFilter(Name, TokenFilter);
        BankAccount.SetFilter("Bank Account No.", TokenFilter);
        BankAccount.FilterGroup(0);

        if BankAccount.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'BankAccount');
                Obj.Add('id', BankAccount."No.");
                Obj.Add('title', BankAccount.Name);
                Obj.Add('subtitle', BankAccount."Bank Account No.");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(BankAccount."No.", BankAccount.Name, Query));
            until (BankAccount.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchJobs(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Job: Record Job;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        Job.SetLoadFields("No.", Description, "Bill-to Name");
        Job.ReadIsolation := IsolationLevel::ReadUncommitted;
        Job.FilterGroup(-1);
        Job.SetFilter("No.", '@' + Query + '*');
        Job.SetFilter(Description, TokenFilter);
        Job.SetFilter("Bill-to Name", TokenFilter);
        Job.FilterGroup(0);

        if Job.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'Job');
                Obj.Add('id', Job."No.");
                Obj.Add('title', Job.Description);
                Obj.Add('subtitle', BuildJobSubtitle(Job."No.", Job."Bill-to Name"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Job."No.", Job.Description, Query));
            until (Job.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchEmployees(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Employee: Record Employee;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        DisplayName: Text;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        Employee.SetLoadFields("No.", "First Name", "Last Name", "Job Title");
        Employee.ReadIsolation := IsolationLevel::ReadUncommitted;
        Employee.FilterGroup(-1);
        Employee.SetFilter("No.", '@' + Query + '*');
        Employee.SetFilter("Last Name", TokenFilter);
        Employee.SetFilter("First Name", TokenFilter);
        Employee.SetFilter("Job Title", TokenFilter);
        Employee.FilterGroup(0);

        if Employee.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                DisplayName := (Employee."First Name" + ' ' + Employee."Last Name").Trim();
                Obj.Add('type', 'Employee');
                Obj.Add('id', Employee."No.");
                Obj.Add('title', DisplayName);
                Obj.Add('subtitle', Employee."Job Title");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Employee."No.", DisplayName, Query));
            until (Employee.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchFixedAssets(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        FA: Record "Fixed Asset";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        FA.SetLoadFields("No.", Description, "FA Class Code", "FA Subclass Code");
        FA.ReadIsolation := IsolationLevel::ReadUncommitted;
        FA.FilterGroup(-1);
        FA.SetFilter("No.", '@' + Query + '*');
        FA.SetFilter(Description, TokenFilter);
        FA.SetFilter("FA Class Code", TokenFilter);
        FA.FilterGroup(0);

        if FA.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'FixedAsset');
                Obj.Add('id', FA."No.");
                Obj.Add('title', FA.Description);
                Obj.Add('subtitle', BuildFASubtitle(FA));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(FA."No.", FA.Description, Query));
            until (FA.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure BuildFASubtitle(FA: Record "Fixed Asset"): Text
    begin
        exit(FA."No." +
            (FormatFAClass(FA."FA Class Code")));
    end;

    local procedure FormatFAClass(ClassCode: Code[10]): Text
    begin
        if ClassCode = '' then
            exit('');
        exit(' · ' + ClassCode);
    end;

    local procedure SearchResources(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Resource: Record Resource;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        Resource.SetLoadFields("No.", Name, "Base Unit of Measure", Type);
        Resource.ReadIsolation := IsolationLevel::ReadUncommitted;
        Resource.FilterGroup(-1);
        Resource.SetFilter("No.", '@' + Query + '*');
        Resource.SetFilter(Name, TokenFilter);
        Resource.FilterGroup(0);

        if Resource.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'Resource');
                Obj.Add('id', Resource."No.");
                Obj.Add('title', Resource.Name);
                Obj.Add('subtitle', Resource."No." + ' · ' + Format(Resource.Type));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Resource."No.", Resource.Name, Query));
            until (Resource.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure TryParseParameterizedAction(Query: Text; var ActionId: Text; var DisplayTitle: Text): Boolean
    var
        Customer: Record Customer;
        Vendor: Record Vendor;
        qLower: Text;
        EntityName: Text;
    begin
        qLower := Query.ToLower().Trim();

        // ── Sales Orders ──────────────────────────────────────────────────
        if TryExtractEntity(qLower, 'new sales order for ', EntityName) or
           TryExtractEntity(qLower, 'new so for ', EntityName) or
           TryExtractEntity(qLower, 'sales order for ', EntityName) or
           TryExtractEntity(qLower, 'so for ', EntityName) then
            if FindCustomerByName(EntityName, Customer) then begin
                ActionId := 'NewSalesOrder:' + Customer."No.";
                DisplayTitle := 'New Sales Order for ' + Customer.Name;
                exit(true);
            end;

        // ── Sales Quotes ──────────────────────────────────────────────────
        if TryExtractEntity(qLower, 'new sales quote for ', EntityName) or
           TryExtractEntity(qLower, 'new sq for ', EntityName) then
            if FindCustomerByName(EntityName, Customer) then begin
                ActionId := 'NewSalesQuote:' + Customer."No.";
                DisplayTitle := 'New Sales Quote for ' + Customer.Name;
                exit(true);
            end;

        // ── Sales Invoices ────────────────────────────────────────────────
        if TryExtractEntity(qLower, 'new sales invoice for ', EntityName) or
           TryExtractEntity(qLower, 'new si for ', EntityName) then
            if FindCustomerByName(EntityName, Customer) then begin
                ActionId := 'NewSalesInvoice:' + Customer."No.";
                DisplayTitle := 'New Sales Invoice for ' + Customer.Name;
                exit(true);
            end;

        // ── Purchase Orders ───────────────────────────────────────────────
        if TryExtractEntity(qLower, 'new purchase order for ', EntityName) or
           TryExtractEntity(qLower, 'new po for ', EntityName) then
            if FindVendorByName(EntityName, Vendor) then begin
                ActionId := 'NewPurchaseOrder:' + Vendor."No.";
                DisplayTitle := 'New Purchase Order for ' + Vendor.Name;
                exit(true);
            end;

        // ── Purchase Invoices ─────────────────────────────────────────────
        if TryExtractEntity(qLower, 'new purchase invoice for ', EntityName) or
           TryExtractEntity(qLower, 'new pi for ', EntityName) then
            if FindVendorByName(EntityName, Vendor) then begin
                ActionId := 'NewPurchaseInvoice:' + Vendor."No.";
                DisplayTitle := 'New Purchase Invoice for ' + Vendor.Name;
                exit(true);
            end;

        exit(false);
    end;

    local procedure TryExtractEntity(Query: Text; Prefix: Text; var EntityName: Text): Boolean
    begin
        if Query.StartsWith(Prefix) then begin
            EntityName := Query.Substring(StrLen(Prefix) + 1).Trim();
            exit(EntityName <> '');
        end;
        exit(false);
    end;

    local procedure FindCustomerByName(NameQuery: Text; var Customer: Record Customer): Boolean
    begin
        if NameQuery = '' then exit(false);
        Customer.SetLoadFields("No.", Name);
        Customer.SetFilter(Name, '@*' + NameQuery + '*');
        exit(Customer.FindFirst());
    end;

    local procedure FindVendorByName(NameQuery: Text; var Vendor: Record Vendor): Boolean
    begin
        if NameQuery = '' then exit(false);
        Vendor.SetLoadFields("No.", Name);
        Vendor.SetFilter(Name, '@*' + NameQuery + '*');
        exit(Vendor.FindFirst());
    end;

    local procedure SearchNavigation(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        ActionId: Text;
        DisplayTitle: Text;
    begin
        // ── Parameterised Actions ────────────────────────────────────────────
        if TryParseParameterizedAction(Query, ActionId, DisplayTitle) then
            AddParsedActionResult(ActionId, DisplayTitle, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Actions ──────────────────────────────────────────────────────────
        AddActionResult('NewSalesOrder', 'New Sales Order', 'new so create so new order create order create sales order new so for new sales order for so for sales order for', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewPurchaseOrder', 'New Purchase Order', 'new po create po new purchase create purchase order create purchase new po for new purchase order for', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewSalesQuote', 'New Sales Quote', 'new sq create sq new quote create quote sales quote new sq for new sales quote for', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewSalesInvoice', 'New Sales Invoice', 'new si create si new invoice create invoice sales invoice new si for new sales invoice for', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewPurchaseInvoice', 'New Purchase Invoice', 'new pi create pi new purchase create purchase invoice create purchase new pi for new purchase invoice for', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewCustomer', 'New Customer', 'new customer create customer add customer new client create client', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewVendor', 'New Vendor', 'new vendor create vendor add vendor new supplier create supplier', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewItem', 'New Item', 'new item create item add item new product create product', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewContact', 'New Contact', 'new contact create contact add contact new lead create lead new address create address', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewTransferOrder', 'New Transfer Order', 'new transfer create transfer new transfer order create transfer order inventory transfer', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewProductionOrder', 'New Production Order', 'new production create production new production order create production order', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddActionResult('NewProject', 'New Project', 'new project create project add project new job create job new engagement create engagement', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Master Data ──────────────────────────────────────────────────────
        AddNavResult(Page::"Customer List", 'Customers', 'Master Data', 'clients client accounts receivable ar debtors buyers', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Vendor List", 'Vendors', 'Master Data', 'suppliers supplier accounts payable ap creditors sellers payables', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Item List", 'Items', 'Master Data', 'products product parts part inventory stock articles goods sku catalog', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Contact List", 'Contacts', 'Master Data', 'crm people leads persons directory addresses', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bank Account List", 'Bank Accounts', 'Master Data', 'banks bank cash treasury', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Job List", 'Projects / Jobs', 'Master Data', 'projects project jobs engagements contracts work orders tasks', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Sales ────────────────────────────────────────────────────────────
        AddNavResult(Page::"Sales Orders", 'Sales Orders', 'Sales', 'customer orders client orders so open orders', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Quotes", 'Sales Quotes', 'Sales', 'quotes quote estimates proposals bids offers tenders', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Invoice", 'Sales Invoices', 'Sales', 'draft invoices open invoices proforma pro forma unposted', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Credit Memos", 'Sales Credit Memos', 'Sales', 'credit notes credits returns adjustments rebates credit memo', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Return Orders", 'Sales Return Orders', 'Sales', 'returns rma return authorizations customer returns', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Blanket Sales Orders", 'Blanket Sales Orders', 'Sales', 'blanket orders frame agreements standing orders long term agreements contract', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Sales Shipments", 'Posted Sales Shipments', 'Sales', 'deliveries delivery notes shipments despatches dispatches goods out', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Sales Invoices", 'Posted Sales Invoices', 'Sales', 'customer invoices ar invoices billed invoiced history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Sales Credit Memos", 'Posted Sales Credit Memos', 'Sales', 'posted credits posted credit notes history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Price List", 'Sales Price Lists', 'Sales', 'price lists pricing customer prices sales prices price book pricelists', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Customer Price Groups", 'Customer Price Groups', 'Sales', 'price groups customer pricing tiers discount groups price categories', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Customer Disc. Groups", 'Customer Discount Groups', 'Sales', 'discount groups customer discounts trade discounts rebate groups', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Customer Posting Groups", 'Customer Posting Groups', 'Finance', 'customer posting groups sales setup receivables setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Purchasing ───────────────────────────────────────────────────────
        AddNavResult(Page::"Purchase Orders", 'Purchase Orders', 'Purchasing', 'supplier orders vendor orders po procurement orders buying', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Quotes", 'Purchase Quotes', 'Purchasing', 'supplier quotes vendor quotes request for quote rfq inquiry', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Invoices", 'Purchase Invoices', 'Purchasing', 'bills supplier invoices vendor invoices draft payable expenses unposted', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Credit Memos", 'Purchase Credit Memos', 'Purchasing', 'supplier credits vendor credits supplier returns refunds', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchases & Payables Setup", 'Purchases & Payables Setup', 'Setup', 'purchases setup payables setup order setup invoice setup vendor setup ap setup order management purchases and payables', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Purchase Receipts", 'Posted Purchase Receipts', 'Purchasing', 'goods received grn receiving receipts goods receipt notes delivery', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Purchase Invoices", 'Posted Purchase Invoices', 'Purchasing', 'supplier invoices vendor invoices paid bills ap invoices history expenses', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Purchase Credit Memos", 'Posted Purchase Credit Memos', 'Purchasing', 'posted supplier credits posted vendor credits history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Return Orders", 'Purchase Return Orders', 'Purchasing', 'supplier returns vendor returns purchase returns rma refund claims', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Blanket Purchase Orders", 'Blanket Purchase Orders', 'Purchasing', 'blanket orders frame agreements standing orders long term contract supplier', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Vendor Posting Groups", 'Vendor Posting Groups', 'Finance', 'vendor posting groups purchases setup payables setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Inventory ────────────────────────────────────────────────────────
        AddNavResult(Page::"Item Journal", 'Item Journal', 'Inventory', 'stock adjustment journal inventory adjustment recount write off', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Phys. Inventory Journal", 'Phys. Inventory Journal', 'Inventory', 'physical inventory journal stock count stocktake cycle count', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Transfer Orders", 'Transfer Orders', 'Inventory', 'stock transfer location transfer inter site inter-site movement', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Location List", 'Locations', 'Inventory', 'warehouses warehouse sites stores depots bins', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Inventory Posting Groups", 'Inventory Posting Groups', 'Finance', 'inventory posting groups inventory setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Inventory Posting Setup", 'Inventory Posting Setup', 'Setup', 'inventory posting setup configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Finance ──────────────────────────────────────────────────────────
        AddNavResult(Page::"Chart of Accounts", 'Chart of Accounts', 'Finance', 'gl general ledger coa accounts ledger nominal accounts account list', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"General Journal", 'General Journal', 'Finance', 'journal journals gl journal general ledger journal postings manual entries', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Payment Journal", 'Payment Journal', 'Finance', 'vendor payments supplier payments payment run bacs ach wire transfer pay', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Cash Receipt Journal", 'Cash Receipt Journal', 'Finance', 'customer receipts customer payments cash receipts collections remittances', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Journal", 'Sales Journal', 'Finance', 'sales journal invoicing journal ar journal quick invoice entry', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Journal", 'Purchase Journal', 'Finance', 'purchase journal ap journal quick bill entry vendor invoice journal', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bank Acc. Reconciliation List", 'Bank Reconciliation', 'Finance', 'bank recon statement reconciliation match bank statement', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Fixed Asset List", 'Fixed Assets', 'Finance', 'assets equipment machinery furniture vehicles fa depreciation tangible', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"General Ledger Entries", 'G/L Entries', 'Finance', 'gl entries general ledger entries ledger transactions journal entries postings', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Customer Ledger Entries", 'Customer Ledger Entries', 'Finance', 'receivables ar entries accounts receivable transactions debtors', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Vendor Ledger Entries", 'Vendor Ledger Entries', 'Finance', 'payables ap entries accounts payable transactions creditors suppliers', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Item Ledger Entries", 'Item Ledger Entries', 'Finance', 'stock ledger inventory entries stock movements transactions', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bank Account Ledger Entries", 'Bank Acc. Ledger Entries', 'Finance', 'bank transactions bank entries payments receipts', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Check Ledger Entries", 'Check Ledger Entries', 'Finance', 'cheques checks check register printed checks bank checks payment cheques', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Setup / Admin ────────────────────────────────────────────────────
        AddNavResult(Page::"Company Information", 'Company Information', 'Setup', 'company settings administration details address info', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::Currencies, 'Currencies', 'Setup', 'foreign currency exchange rates fx multi currency rates usd eur gbp yun cad aud euro dollar pound yuan', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Dimension List", 'Dimensions', 'Setup', 'cost centers departments analysis codes financial dimensions segments', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"User Setup", 'User Setup', 'Setup', 'users access permissions posting dates allowed dates', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"No. Series", 'Number Series', 'Setup', 'numbering sequences auto numbers document numbers', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Employee List", 'Employees', 'Setup', 'staff people hr human resources workers personnel', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Causes of Absence", 'Causes of Absence', 'Setup', 'absence reasons absence types sick leave holiday leave hr absence codes', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Employee Absences", 'Employee Absences', 'Setup', 'absence records employee leave sick leave holiday absence history hr', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales & Receivables Setup", 'Sales & Receivables Setup', 'Setup', 'sales setup receivables setup order setup invoice setup customer setup ar setup order management sales and receivables', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Human Resources Setup", 'HR Setup', 'Setup', 'hr setup human resources settings employee configuration personnel', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"PowerSearch Setup", 'PowerSearch Setup', 'Setup', 'powersearch settings configuration search preferences extension setup ps setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Payment Registration", 'Payment Registration', 'Finance', 'payment registration customer payments cash posting quick pay receipt', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"G/L Budget Names", 'G/L Budgets', 'Finance', 'budgets gl budget financial budget forecast annual budget', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"General Posting Setup", 'General Posting Setup', 'Finance', 'posting groups general posting matrix setup configuration gl posting', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Gen. Business Posting Groups", 'General Business Posting Groups', 'Finance', 'posting groups general business posting setup configuration gl posting', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Gen. Product Posting Groups", 'General Product Posting Groups', 'Finance', 'posting groups general product posting setup configuration gl posting', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"VAT Posting Setup", 'VAT Posting Setup', 'Finance', 'vat setup tax configuration posting groups value added tax gst sales tax', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"VAT Business Posting Groups", 'VAT Business Posting Groups', 'Finance', 'vat setup tax configuration business posting groups value added tax gst sales tax', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"VAT Product Posting Groups", 'VAT Product Posting Groups', 'Finance', 'vat setup tax configuration product posting groups value added tax gst sales tax', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"VAT Entries", 'VAT Entries', 'Finance', 'vat ledger tax entries value added tax transactions gst', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"VAT Statement", 'VAT Statement Template List', 'Finance', 'vat return statement tax return vat calculation box 1 box 4', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"VAT Return Period List", 'VAT Returns', 'Finance', 'vat returns submissions filing tax periods hmrc', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"VAT Report List", 'VAT Reports', 'Finance', 'vat reports ec sales list intrastat tax reports filing history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"EC Sales List Reports", 'EC Sales List', 'Finance', 'ec sales list european community sales intrastat eu vat reporting', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── CRM / Marketing ──────────────────────────────────────────────────
        AddNavResult(Page::"Opportunity List", 'Opportunities', 'CRM', 'pipeline deals sales opportunities prospects leads crm sales funnel', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Campaign List", 'Campaigns', 'CRM', 'marketing campaigns promotions mail shots email campaigns crm', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Salespersons/Purchasers", 'Salespersons', 'CRM', 'salesperson sales rep purchaser buyer account manager team member', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Segment List", 'Segments', 'CRM', 'marketing segments contact lists mailing lists target groups crm', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Interaction Log Entries", 'Interaction Log', 'CRM', 'interactions log contact history communication log crm activity', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Task List", 'Tasks', 'CRM', 'tasks to-do list activities follow-up calls meetings crm tasks', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Marketing Setup", 'Marketing Setup', 'CRM', 'marketing configuration crm setup contact management settings', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Service ──────────────────────────────────────────────────────────
        AddNavResult(Page::"Service Orders", 'Service Orders', 'Service', 'service calls repair orders field service maintenance helpdesk tickets support', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Service Quotes", 'Service Quotes', 'Service', 'service quotes repair estimates field service quotes maintenance estimates', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Service Item List", 'Service Items', 'Service', 'service items equipment serviced assets maintenance items serialised', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Service Contract List", 'Service Contracts', 'Service', 'service contracts maintenance agreements sla contracts support agreements', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Service Invoices", 'Service Invoices', 'Service', 'service billing service invoices repair invoices labour invoices', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Service Invoices", 'Posted Service Invoices', 'Service', 'posted service billing history service invoice history repair history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Service Credit Memos", 'Service Credit Memos', 'Service', 'service credits repair credits labour credits service refunds adjustments', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Service Credit Memos", 'Posted Service Credit Memos', 'Service', 'posted service credits history service refund history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Service Shipments", 'Posted Service Shipments', 'Service', 'posted service delivery history service shipments dispatched service', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Service Mgt. Setup", 'Service Setup', 'Service', 'service management setup field service configuration helpdesk setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Warehouse ────────────────────────────────────────────────────────
        AddNavResult(Page::"Warehouse Receipts", 'Warehouse Receipts', 'Warehouse', 'goods in inbound receipts warehouse receiving inbound logistics grn', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Warehouse Shipment List", 'Warehouse Shipments', 'Warehouse', 'goods out outbound shipments dispatch outbound logistics picking', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Warehouse Picks", 'Warehouse Picks', 'Warehouse', 'picking picks pick lists order picking wave picking stock picking', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Warehouse Put-aways", 'Warehouse Put-aways', 'Warehouse', 'putaway put away inbound storage goods in directed put away', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bin List", 'Bins', 'Warehouse', 'bins bin locations storage locations shelf rack slot position', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Zone List", 'Warehouse Zones', 'Warehouse', 'zones warehouse zones storage zones area wms zone configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Warehouse Activity List", 'Warehouse Activity List', 'Warehouse', 'warehouse activities tasks movements internal picks putaways wms', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Warehouse Employees", 'Warehouse Employees', 'Warehouse', 'warehouse staff employees wms users location access workers', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Whse. Receipt List", 'Posted Whse. Receipts', 'Warehouse', 'posted warehouse receipts received goods history grn history inbound history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Whse. Shipment List", 'Posted Whse. Shipments', 'Warehouse', 'posted warehouse shipments dispatched goods history outbound history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Inventory Movements", 'Inventory Movements', 'Warehouse', 'inventory movements internal movements stock moves bin to bin transfer', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Internal Movement List", 'Internal Movements', 'Warehouse', 'internal movements internal picks putaways bin movements wms', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Warehouse Setup", 'Warehouse Setup', 'Warehouse', 'warehouse configuration wms settings advanced warehouse directed', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Manufacturing ────────────────────────────────────────────────────
        AddNavResult(Page::"Released Production Orders", 'Released Production Orders', 'Manufacturing', 'production works orders released manufacturing orders shop floor active', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Firm Planned Prod. Orders", 'Firm Planned Prod. Orders', 'Manufacturing', 'firm planned production orders committed manufacturing schedule', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Planned Production Orders", 'Planned Production Orders', 'Manufacturing', 'planned production orders mrp suggested manufacturing planning', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Finished Production Orders", 'Finished Production Orders', 'Manufacturing', 'finished production orders completed works orders closed history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Work Center List", 'Work Centers', 'Manufacturing', 'work centres production resources capacity groups machines departments', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Machine Center List", 'Machine Centers', 'Manufacturing', 'machine centres machines equipment production resources capacity', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Routing List", 'Routings', 'Manufacturing', 'routings routes operations sequences production routing process', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Production BOM List", 'Production BOMs', 'Manufacturing', 'production bom bill of materials components recipe structure ingredients', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Production Journal", 'Production Journal', 'Manufacturing', 'production journal output posting manufacturing journal works order posting', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Output Journal", 'Output Journal', 'Manufacturing', 'output journal production output capacity posting finished goods', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Consumption Journal", 'Consumption Journal', 'Manufacturing', 'consumption journal material consumption component posting usage', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Planning Worksheet", 'Planning Worksheet', 'Manufacturing', 'planning worksheet mrp mps material requirements planning supply planning', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Capacity Ledger Entries", 'Capacity Ledger Entries', 'Manufacturing', 'capacity ledger machine time labour time work centre entries history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Demand Forecast Card", 'Demand Forecast', 'Manufacturing', 'demand forecast sales forecast production forecast planning demand', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Manufacturing Setup", 'Manufacturing Setup', 'Manufacturing', 'manufacturing configuration mrp settings production setup components', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Assembly ─────────────────────────────────────────────────────────
        AddNavResult(Page::"Assembly Orders", 'Assembly Orders', 'Assembly', 'assembly orders kitting build to order kit assembly assemble', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Assembly Quotes", 'Assembly Quotes', 'Assembly', 'assembly quotes kitting quotes build to order estimates', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Blanket Assembly Orders", 'Blanket Assembly Orders', 'Assembly', 'blanket assembly standing assembly orders frame kitting agreements', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Assembly Orders", 'Posted Assembly Orders', 'Assembly', 'posted assembly history assembled orders completed kits', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Assembly Setup", 'Assembly Setup', 'Assembly', 'assembly configuration kitting setup assembly management settings', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Fixed Assets ─────────────────────────────────────────────────────
        AddNavResult(Page::"FA Ledger Entries", 'FA Ledger Entries', 'Fixed Assets', 'fixed asset ledger depreciation history asset transactions entries', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Fixed Asset Journal", 'Fixed Asset Journal', 'Fixed Assets', 'fixed asset journal acquisition depreciation disposal posting', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Insurance List", 'Insurance', 'Fixed Assets', 'insurance assets insured coverage policies asset insurance', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Depreciation Book List", 'Depreciation Books', 'Fixed Assets', 'depreciation books tax books nbv fixed asset depreciation schedule', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Resources & Projects ─────────────────────────────────────────────
        AddNavResult(Page::"Resource List", 'Resources', 'Projects', 'resources consultants staff time billing people project resources capacity', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Job Journal", 'Job Journal', 'Projects', 'project journal time entries resource journal job postings hours', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Job Ledger Entries", 'Job Ledger Entries', 'Projects', 'project ledger job ledger entries project transactions history wip', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Job Planning Lines", 'Job Planning Lines', 'Projects', 'project planning lines job budget schedule planned lines', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Time Sheet List", 'Time Sheets', 'Projects', 'timesheets time tracking hours billing timesheet employee time', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Cost Accounting ───────────────────────────────────────────────────
        AddNavResult(Page::"Cost Type List", 'Cost Types', 'Cost Accounting', 'cost types cost accounting cost ledger gl accounts mapping', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Chart of Cost Centers", 'Cost Centers', 'Cost Accounting', 'cost centres departments overhead allocation cost accounting', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Chart of Cost Objects", 'Cost Objects', 'Cost Accounting', 'cost objects products cost accounting segments profitability', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Cost Journal", 'Cost Journal', 'Cost Accounting', 'cost journal cost allocation posting cost accounting entries', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Cost Entries", 'Cost Entries', 'Cost Accounting', 'cost ledger cost entries cost accounting history transactions', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Admin / Workflow ──────────────────────────────────────────────────
        AddNavResult(Page::"Approval Entries", 'Approval Entries', 'Admin', 'approvals approval requests workflow approvals pending approvals authorisations', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::Workflows, 'Workflows', 'Admin', 'workflow automation approval workflow business process rules', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Email Accounts", 'Email Accounts', 'Admin', 'email smtp email setup send email configuration outbox', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Document Sending Profiles", 'Document Sending', 'Admin', 'document sending pdf email print send customer documents output', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Job Queue Entries", 'Job Queue Entries', 'Admin', 'job queue scheduled tasks background jobs automation recurring codeunit report', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Job Queue Log Entries", 'Job Queue Log Entries', 'Admin', 'job queue log history scheduled task history background job results errors', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Users & Security ──────────────────────────────────────────────────
        AddNavResult(Page::"Users", 'Users', 'Admin', 'user accounts access permissions login credentials', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"User Personalization", 'User Settings', 'Admin', 'user settings personalizations preferences interface', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"User Task Groups", 'User Task Groups', 'Admin', 'user task groups permission sets roles access', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Permission Sets", 'Permission Sets', 'Admin', 'permissions permission sets security roles licenses access', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Setup / Configuration ──────────────────────────────────────────
        AddNavResult(Page::"VAT Setup", 'VAT Setup', 'Setup', 'vat tax setup configuration rates settings', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Tax Setup", 'Tax Setup', 'Setup', 'tax setup tax configuration rates', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"General Ledger Setup", 'General Ledger Setup', 'Setup', 'general ledger setup gl configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Inventory Setup", 'Inventory Setup', 'Setup', 'inventory setup stock configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Jobs Setup", 'Jobs Setup', 'Setup', 'jobs projects setup configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Fixed Asset Setup", 'Fixed Asset Setup', 'Setup', 'fixed asset setup fa configuration depreciation', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Approval User Setup", 'Approval User Setup', 'Setup', 'approval user setup workflow configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Layouts", 'Report Layouts', 'Setup', 'report layouts custom rdlc word', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Sales", 'Report Selection Sales', 'Setup', 'report selection sales printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Purchase", 'Report Selection Purchase', 'Setup', 'report selection purchase printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Inventory", 'Report Selection Inventory', 'Setup', 'report selection inventory printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Bank Acc.", 'Report Selection Bank Account', 'Setup', 'report selection bank account printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Cash Flow", 'Report Selection Cash Flow', 'Setup', 'report selection cash flow printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Job", 'Report Selection Job', 'Setup', 'report selection job printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Prod. Order", 'Report Selection Production Order', 'Setup', 'report selection production order printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Report Selection - Reminder", 'Report Selection Reminder', 'Setup', 'report selection reminder printing setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);


        // ── Data Exchange & Integration ────────────────────────────────────────
        AddNavResult(Page::"Data Exch Def List", 'Data Exchange Definitions', 'Integration', 'data exchange definitions xml port mapping import export', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Data Exch Mapping Card", 'Data Exchange Mappings', 'Integration', 'data exchange mappings field mapping transformation', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bank Account List", 'Bank Accounts', 'Integration', 'bank account reconciliation online', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Payment Methods", 'Payment Methods', 'Integration', 'payment methods payment codes bank giro', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Banking ─────────────────────────────────────────────────────────
        AddNavResult(Page::"Bank Account Statement", 'Bank Account Statements', 'Banking', 'bank statements bban statement import', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── OCR & Document Capture ─────────────────────────────────────────────
        AddNavResult(Page::"OCR Service Setup", 'OCR Setup', 'Document Capture', 'ocr service setup configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Incoming Documents", 'Incoming Documents', 'Document Capture', 'incoming documents scanning capture', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Doc. Exch. Service Setup", 'Document Exchange Service', 'Document Capture', 'document exchange service setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Extension Management ───────────────────────────────────────────
        AddNavResult(Page::"Extension Management", 'Extension Management', 'Admin', 'extension management app installed apps marketplace', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── API & Web Services ─────────────────────────────────────────────────
        AddNavResult(Page::"Web Services", 'Web Services', 'Integration', 'api web services odata soap', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Email & Notifications ────────────────────────────────────────────
        AddNavResult(Page::"Email Outbox", 'Email Outbox', 'Admin', 'email outbox pending sent emails', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Advanced Finance ─────────────────────────────────────────────────
        AddNavResult(Page::"Cash Flow Setup", 'Cash Flow Setup', 'Finance', 'cash flow setup forecast configuration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Cash Flow Manual Revenues", 'Cash Flow Revenue', 'Finance', 'cash flow manual revenue income', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Cash Flow Manual Expenses", 'Cash Flow Expenses', 'Finance', 'cash flow manual expenses outflow', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Reminder Terms", 'Reminder Terms', 'Finance', 'reminder terms fin charges collection', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Finance Charge Terms", 'Finance Charge Terms', 'Finance', 'finance charge terms interest late fees', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── RapidStart & Configuration ────────────────────────────────────────
        AddNavResult(Page::"Config. Packages", 'Configuration Packages', 'RapidStart', 'configuration packages rapidstart migration', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Config. Questionnaire", 'Configuration Questionnaire', 'RapidStart', 'configuration questionnaire setup questions', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Config. Worksheet", 'Configuration Worksheet', 'RapidStart', 'configuration worksheet migrate setup', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchReports(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
    begin
        // ── Finance Reports ──────────────────────────────────────────────────
        AddReportResult(6, 'Trial Balance', 'Finance', 'gl trial balance report financial statement summary check coa', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(4, 'Detail Trial Balance', 'Finance', 'gl detail trial balance report financial statement entries transactions', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(120, 'Aged Accounts Receivable', 'Finance', 'ar aging aged accounts receivable customer aging customer balance debtors report aged debtors outstanding money oustanding receivables', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(322, 'Aged Accounts Payable', 'Finance', 'ap aging aged accounts payable vendor aging vendor balance creditors report aged creditors money we owe payables liability', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(121, 'Customer - Summary Aging', 'Finance', 'ar summary aging aged debtors overview', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(321, 'Vendor - Summary Aging', 'Finance', 'ap summary aging aged creditors overview', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(104, 'Customer - Detail Trial Bal.', 'Finance', 'customer entries detail trial balance ar transactions debtors list', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(304, 'Vendor - Detail Trial Bal.', 'Finance', 'vendor entries detail trial balance ap transactions creditors list', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(1001, 'Inventory Valuation', 'Finance', 'stock valuation inventory value asset value stock report', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(12, 'VAT Statement', 'Finance', 'tax statement vat return gst report tax calculation', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(3, 'G/L Register', 'Finance', 'audit trail gl entries transactions log register', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Sales Reports ────────────────────────────────────────────────────
        AddReportResult(116, 'Sales Statistics', 'Sales', 'sales report customer sales analytics turnover profit margins', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(119, 'Customer - Order Summary', 'Sales', 'open orders customer order summary outstanding sales backorders', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(108, 'Customer - Order Detail', 'Sales', 'detailed sales orders outstanding items backorder report', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(113, 'Customer/Item Sales', 'Sales', 'sales analysis profitability by item product sales', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(111, 'Customer - Top 10 List', 'Sales', 'top customers best customers highest sales biggest clients', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(114, 'Salesperson - Sales Statistics', 'Sales', 'commission sales rep performance margins salesperson report', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Purchase Reports ─────────────────────────────────────────────────
        AddReportResult(307, 'Vendor - Top 10 List', 'Purchasing', 'top vendors best suppliers biggest vendors spend analysis', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(311, 'Vendor - Purchase List', 'Purchasing', 'vendor purchases report spend report supplier items', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Inventory Reports ────────────────────────────────────────────────
        AddReportResult(701, 'Inventory - List', 'Inventory', 'item list stock list items report warehouse list', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(707, 'Inventory - Transaction List', 'Inventory', 'item ledger entries report stock movements history ins and outs', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(704, 'Inventory - Transaction Detail', 'Inventory', 'detailed stock movements ledger entries history', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(705, 'Inventory - Availability', 'Inventory', 'stock levels projected availability expected stock', Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddReportResult(5807, 'Item Age Composition - Qty.', 'Inventory', 'slow moving stock dead stock aging inventory stock age', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure AddReportResult(ReportId: Integer; Title: Text; Category: Text; Aliases: Text; Query: Text; MaxResults: Integer; var TopResultJsons: array[25] of Text; var TopScores: array[25] of Integer; var TopCount: Integer)
    var
        Obj: JsonObject;
        SearchTarget: Text;
        TitleTarget: Text;
        QueryTarget: Text;
        QueryTokenCount: Integer;
        TitleMatchCount: Integer;
        TargetMatchCount: Integer;
        Score: Integer;
    begin
        QueryTarget := NormalizeSearchText(Query);
        TitleTarget := NormalizeSearchText(Title);

        if QueryTarget = '' then
            exit;

        SearchTarget := TitleTarget + ' ' + NormalizeSearchText(Category) + ' ' + NormalizeSearchText(Aliases);
        QueryTokenCount := CountTokens(QueryTarget);
        TitleMatchCount := CountMatchingTokens(QueryTarget, TitleTarget);
        TargetMatchCount := CountMatchingTokens(QueryTarget, SearchTarget);

        if (StrPos(SearchTarget, QueryTarget) = 0) and (TargetMatchCount < QueryTokenCount) then
            exit;

        if TitleTarget = QueryTarget then
            Score := 100
        else if StrPos(TitleTarget, QueryTarget) = 1 then
            Score := 90
        else if (TitleMatchCount = QueryTokenCount) and TokensMatchInOrder(QueryTarget, TitleTarget) then
            Score := 82
        else if TitleMatchCount = QueryTokenCount then
            Score := 74
        else if StrPos(SearchTarget, QueryTarget) > 0 then
            Score := 66
        else if TokensMatchInOrder(QueryTarget, SearchTarget) then
            Score := 58
        else
            Score := 50;

        Clear(Obj);
        Obj.Add('type', 'Report');
        Obj.Add('id', Format(ReportId));
        Obj.Add('title', Title);
        Obj.Add('subtitle', Category + ' Report');

        AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, Score);
    end;

    local procedure SearchPostedSalesCreditMemos(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        SalesCrMemoHeader.SetLoadFields("No.", "Sell-to Customer Name", "External Document No.");
        SalesCrMemoHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        SalesCrMemoHeader.FilterGroup(-1);
        SalesCrMemoHeader.SetFilter("No.", '@' + Query + '*');
        SalesCrMemoHeader.SetFilter("Sell-to Customer Name", TokenFilter);
        SalesCrMemoHeader.SetFilter("External Document No.", TokenFilter);
        SalesCrMemoHeader.FilterGroup(0);

        if SalesCrMemoHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'PostedSalesCreditMemo');
                Obj.Add('id', SalesCrMemoHeader."No.");
                Obj.Add('title', 'SCM ' + SalesCrMemoHeader."No.");
                Obj.Add('subtitle', SalesCrMemoHeader."Sell-to Customer Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(SalesCrMemoHeader."No.", SalesCrMemoHeader."Sell-to Customer Name", Query));
            until (SalesCrMemoHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchPostedSalesShipments(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesShipmentHeader: Record "Sales Shipment Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        SalesShipmentHeader.SetLoadFields("No.", "Sell-to Customer Name", "External Document No.");
        SalesShipmentHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        SalesShipmentHeader.FilterGroup(-1);
        SalesShipmentHeader.SetFilter("No.", '@' + Query + '*');
        SalesShipmentHeader.SetFilter("Sell-to Customer Name", TokenFilter);
        SalesShipmentHeader.SetFilter("External Document No.", TokenFilter);
        SalesShipmentHeader.FilterGroup(0);

        if SalesShipmentHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'PostedSalesShipment');
                Obj.Add('id', SalesShipmentHeader."No.");
                Obj.Add('title', 'SS ' + SalesShipmentHeader."No.");
                Obj.Add('subtitle', SalesShipmentHeader."Sell-to Customer Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(SalesShipmentHeader."No.", SalesShipmentHeader."Sell-to Customer Name", Query));
            until (SalesShipmentHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchPostedPurchaseReceipts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchRcptHeader: Record "Purch. Rcpt. Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        PurchRcptHeader.SetLoadFields("No.", "Buy-from Vendor Name", "Vendor Shipment No.");
        PurchRcptHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        PurchRcptHeader.FilterGroup(-1);
        PurchRcptHeader.SetFilter("No.", '@' + Query + '*');
        PurchRcptHeader.SetFilter("Buy-from Vendor Name", TokenFilter);
        PurchRcptHeader.SetFilter("Vendor Shipment No.", TokenFilter);
        PurchRcptHeader.FilterGroup(0);

        if PurchRcptHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'PostedPurchaseReceipt');
                Obj.Add('id', PurchRcptHeader."No.");
                Obj.Add('title', 'PR ' + PurchRcptHeader."No.");
                Obj.Add('subtitle', PurchRcptHeader."Buy-from Vendor Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(PurchRcptHeader."No.", PurchRcptHeader."Buy-from Vendor Name", Query));
            until (PurchRcptHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchPostedPurchaseCreditMemos(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchCrMemoHeader: Record "Purch. Cr. Memo Hdr.";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        PurchCrMemoHeader.SetLoadFields("No.", "Buy-from Vendor Name", "Vendor Cr. Memo No.");
        PurchCrMemoHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        PurchCrMemoHeader.FilterGroup(-1);
        PurchCrMemoHeader.SetFilter("No.", '@' + Query + '*');
        PurchCrMemoHeader.SetFilter("Buy-from Vendor Name", TokenFilter);
        PurchCrMemoHeader.SetFilter("Vendor Cr. Memo No.", TokenFilter);
        PurchCrMemoHeader.FilterGroup(0);

        if PurchCrMemoHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'PostedPurchaseCreditMemo');
                Obj.Add('id', PurchCrMemoHeader."No.");
                Obj.Add('title', 'PCM ' + PurchCrMemoHeader."No.");
                Obj.Add('subtitle', PurchCrMemoHeader."Buy-from Vendor Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(PurchCrMemoHeader."No.", PurchCrMemoHeader."Buy-from Vendor Name", Query));
            until (PurchCrMemoHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchTransferOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        TransferHeader: Record "Transfer Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
        i: Integer;
        TokenFilter: Text;
    begin
        TokenFilter := BuildTokenFilter(Query);
        if TokenFilter = '' then TokenFilter := '@*' + Query + '*';

        TransferHeader.SetLoadFields("No.", "Transfer-from Code", "Transfer-to Code");
        TransferHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        TransferHeader.FilterGroup(-1);
        TransferHeader.SetFilter("No.", '@' + Query + '*');
        TransferHeader.SetFilter("Transfer-from Code", TokenFilter);
        TransferHeader.SetFilter("Transfer-to Code", TokenFilter);
        TransferHeader.FilterGroup(0);

        if TransferHeader.FindSet() then
            repeat
                i += 1;
                Clear(Obj);
                Obj.Add('type', 'TransferOrder');
                Obj.Add('id', TransferHeader."No.");
                Obj.Add('title', 'TO ' + TransferHeader."No.");
                Obj.Add('subtitle', TransferHeader."Transfer-from Code" + ' -> ' + TransferHeader."Transfer-to Code");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(TransferHeader."No.", '', Query));
            until (TransferHeader.Next() = 0) or (i >= GetEntityScanLimit(Query));

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure TryGetCalculator(Query: Text; var Results: JsonArray)
    var
        TypeHelper: Codeunit "Type Helper";
        Obj: JsonObject;
        Expression: Text;
        ResultDecimal: Decimal;
        ResultVariant: Variant;
    begin
        // Basic heuristic: check for math symbols or numbers
        if not Query.Contains('+') and not Query.Contains('-') and not Query.Contains('*') and
           not Query.Contains('/') and not Query.Contains('%') and not Query.Contains('(') then
            exit;

        // Strip spaces for Evaluation
        Expression := Query.Replace(' ', '');

        // TypeHelper.Evaluate throws "The Type is not supported" for expressions
        // it cannot parse — use a [TryFunction] wrapper to silently swallow that.
        if not TryEvaluateExpression(TypeHelper, ResultVariant, Expression) then
            exit;

        if ResultVariant.IsDecimal() then
            ResultDecimal := ResultVariant
        else if ResultVariant.IsInteger() then
            ResultDecimal := ResultVariant
        else
            exit; // evaluated to something other than a number — ignore

        Clear(Obj);
        Obj.Add('type', 'Calculator');
        Obj.Add('id', 'calc');
        Obj.Add('title', Format(ResultDecimal, 0, 1));
        Obj.Add('subtitle', Query);
        Obj.Add('score', 200); // Always at top
        Results.Add(Obj);
    end;

    [TryFunction]
    local procedure TryEvaluateExpression(var TypeHelper: Codeunit "Type Helper"; var Result: Variant; Expression: Text)
    begin
        TypeHelper.Evaluate(Result, Expression, '', 'en-US');
    end;

    /// Removes characters that BC interprets as filter operators so they cannot
    /// corrupt a SetFilter call.  Applied once in Search() before all record
    /// search procedures.  TryGetCalculator receives the raw query before this
    /// so math expressions are not affected.
    local procedure SanitizeQueryForFilter(Query: Text): Text
    begin
        Query := Query.Replace('=', '');
        Query := Query.Replace('<', '');
        Query := Query.Replace('>', '');
        Query := Query.Replace('&', '');
        Query := Query.Replace('|', '');
        exit(Query);
    end;

    // ── Currency conversion ────────────────────────────────────────────────
    // Parses "100 GBP to EUR" / "100 GBP in EUR", looks up both currencies'
    // exchange rates against LCY from the Currency Exchange Rate table, and
    // returns the converted amount as a Calculator-type result.
    // Returns true when a conversion result was added so Search() can skip
    // the record searches entirely.

    local procedure TryGetCurrencyConversion(Query: Text; var Results: JsonArray): Boolean
    var
        GLSetup: Record "General Ledger Setup";
        Obj: JsonObject;
        Amount: Decimal;
        FromCode: Text;
        ToCode: Text;
        FromRate: Decimal;
        ToRate: Decimal;
        ConvertedAmount: Decimal;
        LCYCode: Text;
    begin
        if not ParseCurrencyQuery(Query, Amount, FromCode, ToCode) then
            exit(false);

        if not GLSetup.Get() then
            exit(false);
        LCYCode := GLSetup."LCY Code";

        if not GetLCYRateForCurrency(FromCode, LCYCode, FromRate) then
            exit(false);
        if not GetLCYRateForCurrency(ToCode, LCYCode, ToRate) then
            exit(false);
        if ToRate = 0 then
            exit(false);

        ConvertedAmount := Amount * FromRate / ToRate;

        Clear(Obj);
        Obj.Add('type', 'Calculator');
        Obj.Add('id', 'calc');
        Obj.Add('title', Format(Round(ConvertedAmount, 0.01)) + ' ' + ToCode);
        if Amount = 1 then
            Obj.Add('subtitle', '1 ' + FromCode + ' = ' + Format(Round(FromRate / ToRate, 0.0001)) + ' ' + ToCode)
        else
            Obj.Add('subtitle', Format(Amount) + ' ' + FromCode + ' · 1 ' + FromCode + ' = ' + Format(Round(FromRate / ToRate, 0.0001)) + ' ' + ToCode);
        Obj.Add('score', 200);
        Results.Add(Obj);
        exit(true);
    end;

    local procedure ParseCurrencyQuery(Query: Text; var Amount: Decimal; var FromCode: Text; var ToCode: Text): Boolean
    var
        Parts: List of [Text];
    begin
        // Accepted: "100 GBP to EUR"  |  "100 GBP in EUR"  |  "GBP to EUR"  |  "GBP in EUR"
        Parts := Query.Trim().Split(' ');

        case Parts.Count() of
            3:
                begin
                    // "GBP to EUR" — amount defaults to 1
                    Amount := 1;
                    FromCode := Parts.Get(1).ToUpper();
                    ToCode := Parts.Get(3).ToUpper();
                    if (Parts.Get(2).ToUpper() <> 'TO') and (Parts.Get(2).ToUpper() <> 'IN') then
                        exit(false);
                end;
            4:
                begin
                    // "100 GBP to EUR"
                    if not Evaluate(Amount, Parts.Get(1)) then
                        exit(false);
                    if Amount <= 0 then
                        exit(false);
                    FromCode := Parts.Get(2).ToUpper();
                    ToCode := Parts.Get(4).ToUpper();
                    if (Parts.Get(3).ToUpper() <> 'TO') and (Parts.Get(3).ToUpper() <> 'IN') then
                        exit(false);
                end;
            else
                exit(false);
        end;

        if StrLen(FromCode) <> 3 then exit(false);
        if StrLen(ToCode) <> 3 then exit(false);

        exit(true);
    end;

    /// Returns the LCY exchange rate for CurrencyCode (units of LCY per 1 FCY).
    /// When CurrencyCode equals the company's LCY the rate is 1 by definition.
    local procedure GetLCYRateForCurrency(CurrencyCode: Text; LCYCode: Text; var Rate: Decimal): Boolean
    var
        CurrExchRate: Record "Currency Exchange Rate";
    begin
        if CurrencyCode = LCYCode then begin
            Rate := 1;
            exit(true);
        end;

        CurrExchRate.SetRange("Currency Code", CurrencyCode);
        if not CurrExchRate.FindLast() then
            exit(false);
        if CurrExchRate."Exchange Rate Amount" = 0 then
            exit(false);

        // Rate = LCY per 1 unit of FCY
        Rate := CurrExchRate."Relational Exch. Rate Amount" / CurrExchRate."Exchange Rate Amount";
        exit(true);
    end;

    local procedure AddTopResult(var TopResultJsons: array[25] of Text; var TopScores: array[25] of Integer; var TopCount: Integer; MaxResults: Integer; ResultObj: JsonObject; Score: Integer)
    var
        CandidateJson: Text;
        InsertAt: Integer;
        i: Integer;
    begin
        ResultObj.Add('score', Score);
        ResultObj.WriteTo(CandidateJson);

        InsertAt := TopCount + 1;
        for i := 1 to TopCount do
            if Score > TopScores[i] then begin
                InsertAt := i;
                break;
            end;

        if InsertAt > MaxResults then
            exit;

        if TopCount < MaxResults then
            TopCount += 1;

        for i := TopCount downto InsertAt + 1 do begin
            TopScores[i] := TopScores[i - 1];
            TopResultJsons[i] := TopResultJsons[i - 1];
        end;

        TopScores[InsertAt] := Score;
        TopResultJsons[InsertAt] := CandidateJson;
    end;

    local procedure FlushTopResults(var TopResultJsons: array[25] of Text; TopCount: Integer; var Results: JsonArray)
    var
        Obj: JsonObject;
        i: Integer;
    begin
        for i := 1 to TopCount do begin
            Clear(Obj);
            Obj.ReadFrom(TopResultJsons[i]);
            Results.Add(Obj);
        end;
    end;

    /// Aliases: space-separated alternative terms, e.g. 'suppliers supplier ap creditors'.
    /// '/' is stripped from both query and target so "gl" matches "G/L Accounts".
    local procedure AddNavResult(PageId: Integer; Title: Text; Category: Text; Aliases: Text; Query: Text; MaxResults: Integer; var TopResultJsons: array[25] of Text; var TopScores: array[25] of Integer; var TopCount: Integer)
    var
        Obj: JsonObject;
        SearchTarget: Text;
        TitleTarget: Text;
        QueryTarget: Text;
        QueryTokenCount: Integer;
        TitleMatchCount: Integer;
        TargetMatchCount: Integer;
        Score: Integer;
    begin
        QueryTarget := NormalizeSearchText(Query);
        TitleTarget := NormalizeSearchText(Title);

        if QueryTarget = '' then
            exit;

        // Full search target: title + category + aliases.
        SearchTarget := TitleTarget + ' ' + NormalizeSearchText(Category) + ' ' + NormalizeSearchText(Aliases);
        QueryTokenCount := CountTokens(QueryTarget);
        TitleMatchCount := CountMatchingTokens(QueryTarget, TitleTarget);
        TargetMatchCount := CountMatchingTokens(QueryTarget, SearchTarget);

        if (StrPos(SearchTarget, QueryTarget) = 0) and (TargetMatchCount < QueryTokenCount) then
            exit;

        // Score: exact title > title starts-with > title token coverage in order >
        // title token coverage in any order > broad target phrase > broad token coverage.
        if TitleTarget = QueryTarget then
            Score := 100
        else if StrPos(TitleTarget, QueryTarget) = 1 then
            Score := 90
        else if (TitleMatchCount = QueryTokenCount) and TokensMatchInOrder(QueryTarget, TitleTarget) then
            Score := 82
        else if TitleMatchCount = QueryTokenCount then
            Score := 74
        else if StrPos(SearchTarget, QueryTarget) > 0 then
            Score := 66
        else if TokensMatchInOrder(QueryTarget, SearchTarget) then
            Score := 58
        else
            Score := 50;

        Clear(Obj);
        Obj.Add('type', 'Navigation');
        Obj.Add('id', Format(PageId));
        Obj.Add('title', Title);
        Obj.Add('subtitle', Category);

        AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, Score);
    end;

    local procedure AddActionResult(ActionId: Text; Title: Text; Aliases: Text; Query: Text; MaxResults: Integer; var TopResultJsons: array[25] of Text; var TopScores: array[25] of Integer; var TopCount: Integer)
    var
        Obj: JsonObject;
        SearchTarget: Text;
        TitleTarget: Text;
        QueryTarget: Text;
        QueryTokenCount: Integer;
        TitleMatchCount: Integer;
        TargetMatchCount: Integer;
        Score: Integer;
    begin
        QueryTarget := NormalizeSearchText(Query);
        TitleTarget := NormalizeSearchText(Title);

        if QueryTarget = '' then
            exit;

        SearchTarget := TitleTarget + ' ' + NormalizeSearchText(Aliases);
        QueryTokenCount := CountTokens(QueryTarget);
        TitleMatchCount := CountMatchingTokens(QueryTarget, TitleTarget);
        TargetMatchCount := CountMatchingTokens(QueryTarget, SearchTarget);

        if (StrPos(SearchTarget, QueryTarget) = 0) and (TargetMatchCount < QueryTokenCount) then
            exit;

        if TitleTarget = QueryTarget then
            Score := 100
        else if StrPos(TitleTarget, QueryTarget) = 1 then
            Score := 90
        else if (TitleMatchCount = QueryTokenCount) and TokensMatchInOrder(QueryTarget, TitleTarget) then
            Score := 82
        else if TitleMatchCount = QueryTokenCount then
            Score := 74
        else if StrPos(SearchTarget, QueryTarget) > 0 then
            Score := 66
        else if TokensMatchInOrder(QueryTarget, SearchTarget) then
            Score := 58
        else
            Score := 50;

        Clear(Obj);
        Obj.Add('type', 'Action');
        Obj.Add('id', ActionId);
        Obj.Add('title', Title);
        Obj.Add('subtitle', 'Create');

        AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, Score);
    end;

    local procedure AddParsedActionResult(ActionId: Text; Title: Text; MaxResults: Integer; var TopResultJsons: array[25] of Text; var TopScores: array[25] of Integer; var TopCount: Integer)
    var
        Obj: JsonObject;
    begin
        Clear(Obj);
        Obj.Add('type', 'Action');
        Obj.Add('id', ActionId);
        Obj.Add('title', Title);
        Obj.Add('subtitle', 'Create');

        // A parameterized action has already been explicitly recognized, so
        // emit it directly at the top instead of re-running text matching
        // against the expanded display title.
        AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, 110);
    end;

    local procedure AddStandaloneParsedActionResult(ActionId: Text; Title: Text; var Results: JsonArray)
    var
        Obj: JsonObject;
    begin
        Clear(Obj);
        Obj.Add('type', 'Action');
        Obj.Add('id', ActionId);
        Obj.Add('title', Title);
        Obj.Add('subtitle', 'Create');
        Obj.Add('score', 110);
        Results.Add(Obj);
    end;

    local procedure BuildLocationSubtitle(City: Text; CountryCode: Text): Text
    begin
        if (City = '') and (CountryCode = '') then exit('');
        if City = '' then exit(CountryCode);
        if CountryCode = '' then exit(City);
        exit(City + ', ' + CountryCode);
    end;

    local procedure BuildContactSubtitle(CompanyName: Text; PhoneNo: Text): Text
    begin
        if (CompanyName = '') and (PhoneNo = '') then exit('');
        if CompanyName = '' then exit(PhoneNo);
        if PhoneNo = '' then exit(CompanyName);
        exit(CompanyName + ' · ' + PhoneNo);
    end;

    local procedure BuildJobSubtitle(JobNo: Text; CustomerName: Text): Text
    begin
        if CustomerName = '' then exit(JobNo);
        exit(JobNo + ' · ' + CustomerName);
    end;

    local procedure NormalizeSearchText(Input: Text): Text
    var
        InputLower: Text;
        Result: Text;
        Ch: Text[1];
        i: Integer;
        PreviousWasSpace: Boolean;
    begin
        InputLower := LowerCase(Input);

        for i := 1 to StrLen(InputLower) do begin
            Ch := CopyStr(InputLower, i, 1);
            case Ch of
                'a' .. 'z', '0' .. '9':
                    begin
                        Result := Result + Ch;
                        PreviousWasSpace := false;
                    end;
                '&':
                    begin
                        if (Result <> '') and (not PreviousWasSpace) then
                            Result := Result + ' ';
                        Result := Result + 'and ';
                        PreviousWasSpace := true;
                    end;
                else begin
                    if (Result <> '') and (not PreviousWasSpace) then
                        Result := Result + ' ';
                    PreviousWasSpace := true;
                end;
            end;
        end;

        exit(DelChr(Result, '<>', ' '));
    end;

    local procedure CountTokens(Input: Text): Integer
    var
        Remaining: Text;
        Token: Text;
        Count: Integer;
    begin
        Remaining := Input;
        repeat
            Token := NextToken(Remaining);
            if Token <> '' then
                Count += 1;
        until Token = '';

        exit(Count);
    end;

    local procedure CountMatchingTokens(Query: Text; Target: Text): Integer
    var
        Remaining: Text;
        Token: Text;
        Count: Integer;
    begin
        Remaining := Query;
        repeat
            Token := NextToken(Remaining);
            if Token <> '' then
                if IsTokenMatch(Target, Token) then
                    Count += 1;
        until Token = '';

        exit(Count);
    end;

    local procedure TokensMatchInOrder(Query: Text; Target: Text): Boolean
    var
        Remaining: Text;
        Token: Text;
        PaddedTarget: Text;
        TargetTokens: List of [Text];
        SearchFromIdx: Integer;
        i: Integer;
        found: Boolean;
    begin
        TargetTokens := NormalizeSearchText(Target).Split(' ');
        Remaining := Query;
        SearchFromIdx := 1;

        repeat
            Token := NextToken(Remaining);
            if Token <> '' then begin
                found := false;
                for i := SearchFromIdx to TargetTokens.Count() do
                    if IsTokenMatch(TargetTokens.Get(i), Token) then begin
                        SearchFromIdx := i + 1;
                        found := true;
                        break;
                    end;
                if not found then exit(false);
            end;
        until Token = '';

        exit(true);
    end;

    local procedure IsTokenMatch(Target: Text; Token: Text): Boolean
    var
        TargetTokens: List of [Text];
        T: Text;
    begin
        // If Target contains multiple words, check each one
        TargetTokens := Target.Split(' ');
        foreach T in TargetTokens do
            if IsSingleTokenMatch(T, Token) then
                exit(true);
        exit(false);
    end;

    local procedure IsSingleTokenMatch(TargetToken: Text; QueryToken: Text): Boolean
    begin
        if (TargetToken = '') or (QueryToken = '') then exit(false);

        // 1. Exact or Prefix
        if StrPos(TargetToken, QueryToken) = 1 then exit(true);

        // 2. Fuzzy match (Levenshtein distance 1) for tokens with at least 4 chars
        if (StrLen(QueryToken) >= 4) and (Abs(StrLen(TargetToken) - StrLen(QueryToken)) <= 1) then
            if CalculateLevenshteinDistance(TargetToken, QueryToken) <= 1 then
                exit(true);

        exit(false);
    end;

    local procedure HasTokenPrefix(Target: Text; Token: Text): Boolean
    begin
        exit(IsTokenMatch(Target, Token));
    end;

    local procedure NextToken(var Remaining: Text): Text
    var
        SpacePos: Integer;
        Token: Text;
    begin
        Remaining := DelChr(Remaining, '<>', ' ');
        if Remaining = '' then
            exit('');

        SpacePos := StrPos(Remaining, ' ');
        if SpacePos = 0 then begin
            Token := Remaining;
            Remaining := '';
            exit(Token);
        end;

        Token := CopyStr(Remaining, 1, SpacePos - 1);
        Remaining := CopyStr(Remaining, SpacePos + 1);
        exit(Token);
    end;

    local procedure BuildTokenFilter(Query: Text): Text
    var
        Remaining: Text;
        Token: Text;
        FilterStr: Text;
    begin
        Remaining := Query;
        while Remaining <> '' do begin
            Token := NextToken(Remaining);
            if StrLen(Token) >= 2 then begin
                if FilterStr <> '' then
                    FilterStr += ' & ';
                FilterStr += '@*' + Token + '*';
            end;
        end;
        exit(FilterStr);
    end;

    local procedure CalculateLevenshteinDistance(s: Text; t: Text): Integer
    var
        d: array[101, 101] of Integer;
        n, m, i, j, cost : Integer;
    begin
        n := StrLen(s);
        m := StrLen(t);
        if n > 100 then n := 100;
        if m > 100 then m := 100;
        if n = 0 then exit(m);
        if m = 0 then exit(n);

        for i := 0 to n do d[i + 1, 1] := i;
        for j := 0 to m do d[1, j + 1] := j;

        for i := 1 to n do
            for j := 1 to m do begin
                if CopyStr(s, i, 1) = CopyStr(t, j, 1) then
                    cost := 0
                else
                    cost := 1;
                d[i + 1, j + 1] := CalculateMinimum(d[i, j + 1] + 1, d[i + 1, j] + 1, d[i, j] + cost);
            end;
        exit(d[n + 1, m + 1]);
    end;

    local procedure CalculateMinimum(a: Integer; b: Integer; c: Integer): Integer
    begin
        if (a <= b) and (a <= c) then exit(a);
        if (b <= a) and (b <= c) then exit(b);
        exit(c);
    end;
}
