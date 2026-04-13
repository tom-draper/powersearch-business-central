namespace PowerSearch.BusinessCentral;

using Microsoft.Sales.Customer;
using Microsoft.Purchases.Vendor;
using Microsoft.Inventory.Item;
using Microsoft.Sales.Document;
using Microsoft.Purchases.Document;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.CRM.Contact;
using Microsoft.Sales.History;
using Microsoft.Purchases.History;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Bank.Ledger;
using Microsoft.Inventory.Ledger;
using Microsoft.Purchases.Payables;
using Microsoft.Sales.Receivables;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Bank.BankAccount;
using Microsoft.Projects.Project.Job;

codeunit 50100 "PowerSearch Engine"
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
    begin
        if StrLen(Query) < 2 then
            exit('[]');

        TryGetSetup(Setup);

        if MaxPerType <= 0 then
            MaxPerType := Setup."Max Results Per Type";
        if MaxPerType <= 0 then
            MaxPerType := 5;

        if Setup."Search Customers" then SearchCustomers(Query, MaxPerType, ResultArray);
        if Setup."Search Vendors" then SearchVendors(Query, MaxPerType, ResultArray);
        if Setup."Search Items" then SearchItems(Query, MaxPerType, ResultArray);
        if Setup."Search Contacts" then SearchContacts(Query, MaxPerType, ResultArray);
        if Setup."Search Sales Orders" then SearchSalesOrders(Query, MaxPerType, ResultArray);
        if Setup."Search Purchase Orders" then SearchPurchaseOrders(Query, MaxPerType, ResultArray);
        if Setup."Search Sales Invoices" then SearchSalesInvoices(Query, MaxPerType, ResultArray);
        if Setup."Search Purchase Invoices" then SearchPurchaseInvoices(Query, MaxPerType, ResultArray);
        if Setup."Search G/L Accounts" then SearchGLAccounts(Query, MaxPerType, ResultArray);
        if Setup."Search Bank Accounts" then SearchBankAccounts(Query, MaxPerType, ResultArray);
        if Setup."Search Jobs" then SearchJobs(Query, MaxPerType, ResultArray);

        ResultArray.WriteTo(ResultText);

        Telemetry.LogSearch(StrLen(Query), ResultArray.Count());

        exit(ResultText);
    end;

    /// Reads the setup record, falling back to all-enabled defaults if absent.
    /// Does NOT write to the database — use Setup page to create the record.
    local procedure TryGetSetup(var Setup: Record "PowerSearch Setup")
    begin
        if Setup.Get('') then
            exit;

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
    end;

    /// Score a result for relevance ranking (higher = more relevant).
    /// Scores: exact No. match=100, No. starts-with=80, exact title=70,
    ///         title starts-with=60, contains-only=40.
    local procedure CalcScore(RecNo: Text; RecTitle: Text; Query: Text): Integer
    var
        NoLower: Text;
        TitleLower: Text;
        QueryLower: Text;
    begin
        NoLower := LowerCase(RecNo);
        TitleLower := LowerCase(RecTitle);
        QueryLower := LowerCase(Query);
        if NoLower = QueryLower then exit(100);
        if StrPos(NoLower, QueryLower) = 1 then exit(80);
        if TitleLower = QueryLower then exit(70);
        if StrPos(TitleLower, QueryLower) = 1 then exit(60);
        exit(40);
    end;

    local procedure SearchCustomers(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Customer: Record Customer;
        Obj: JsonObject;
        Count: Integer;
    begin
        Customer.SetLoadFields("No.", Name, City, "Country/Region Code", "Phone No.", "E-Mail", Contact);
        Customer.ReadIsolation := IsolationLevel::ReadUncommitted;
        Customer.FilterGroup(-1);
        Customer.SetFilter("No.", '@' + Query + '*');
        Customer.SetFilter(Name, '@*' + Query + '*');
        Customer.SetFilter("Phone No.", '@*' + Query + '*');
        Customer.SetFilter("E-Mail", '@*' + Query + '*');
        Customer.SetFilter(Contact, '@*' + Query + '*');
        Customer.FilterGroup(0);

        if Customer.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Customer');
                Obj.Add('id', Customer."No.");
                Obj.Add('title', Customer.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Customer.City, Customer."Country/Region Code"));
                Obj.Add('score', CalcScore(Customer."No.", Customer.Name, Query));
                Results.Add(Obj);
            until (Customer.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchVendors(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Vendor: Record Vendor;
        Obj: JsonObject;
        Count: Integer;
    begin
        Vendor.SetLoadFields("No.", Name, City, "Country/Region Code", "Phone No.", Contact);
        Vendor.ReadIsolation := IsolationLevel::ReadUncommitted;
        Vendor.FilterGroup(-1);
        Vendor.SetFilter("No.", '@' + Query + '*');
        Vendor.SetFilter(Name, '@*' + Query + '*');
        Vendor.SetFilter("Phone No.", '@*' + Query + '*');
        Vendor.SetFilter(Contact, '@*' + Query + '*');
        Vendor.FilterGroup(0);

        if Vendor.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Vendor');
                Obj.Add('id', Vendor."No.");
                Obj.Add('title', Vendor.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Vendor.City, Vendor."Country/Region Code"));
                Obj.Add('score', CalcScore(Vendor."No.", Vendor.Name, Query));
                Results.Add(Obj);
            until (Vendor.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchItems(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Item: Record Item;
        Obj: JsonObject;
        Count: Integer;
    begin
        Item.SetLoadFields("No.", Description, "Description 2", "Vendor Item No.", "Base Unit of Measure");
        Item.ReadIsolation := IsolationLevel::ReadUncommitted;
        Item.FilterGroup(-1);
        Item.SetFilter("No.", '@' + Query + '*');
        Item.SetFilter(Description, '@*' + Query + '*');
        Item.SetFilter("Description 2", '@*' + Query + '*');
        Item.SetFilter("Vendor Item No.", '@*' + Query + '*');
        Item.FilterGroup(0);

        if Item.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Item');
                Obj.Add('id', Item."No.");
                Obj.Add('title', Item.Description);
                Obj.Add('subtitle', Item."No." + ' · ' + Format(Item."Base Unit of Measure"));
                Obj.Add('score', CalcScore(Item."No.", Item.Description, Query));
                Results.Add(Obj);
            until (Item.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchContacts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Contact: Record Contact;
        Obj: JsonObject;
        Count: Integer;
    begin
        Contact.SetLoadFields("No.", Name, "Phone No.", "E-Mail", "Company Name");
        Contact.ReadIsolation := IsolationLevel::ReadUncommitted;
        Contact.FilterGroup(-1);
        Contact.SetFilter("No.", '@' + Query + '*');
        Contact.SetFilter(Name, '@*' + Query + '*');
        Contact.SetFilter("Phone No.", '@*' + Query + '*');
        Contact.SetFilter("E-Mail", '@*' + Query + '*');
        Contact.FilterGroup(0);

        if Contact.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Contact');
                Obj.Add('id', Contact."No.");
                Obj.Add('title', Contact.Name);
                Obj.Add('subtitle', BuildContactSubtitle(Contact."Company Name", Contact."Phone No."));
                Obj.Add('score', CalcScore(Contact."No.", Contact.Name, Query));
                Results.Add(Obj);
            until (Contact.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchSalesOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesHeader: Record "Sales Header";
        Obj: JsonObject;
        Count: Integer;
    begin
        SalesHeader.SetLoadFields("No.", "Document Type", "Sell-to Customer Name", "External Document No.");
        SalesHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        SalesHeader.SetRange("Document Type", SalesHeader."Document Type"::Order);
        SalesHeader.FilterGroup(-1);
        SalesHeader.SetFilter("No.", '@' + Query + '*');
        SalesHeader.SetFilter("Sell-to Customer Name", '@*' + Query + '*');
        SalesHeader.SetFilter("External Document No.", '@*' + Query + '*');
        SalesHeader.FilterGroup(0);

        if SalesHeader.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'SalesOrder');
                Obj.Add('id', SalesHeader."No.");
                Obj.Add('title', 'SO ' + SalesHeader."No.");
                Obj.Add('subtitle', SalesHeader."Sell-to Customer Name");
                Obj.Add('score', CalcScore(SalesHeader."No.", SalesHeader."Sell-to Customer Name", Query));
                Results.Add(Obj);
            until (SalesHeader.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchPurchaseOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchaseHeader: Record "Purchase Header";
        Obj: JsonObject;
        Count: Integer;
    begin
        PurchaseHeader.SetLoadFields("No.", "Document Type", "Buy-from Vendor Name", "Vendor Order No.");
        PurchaseHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        PurchaseHeader.SetRange("Document Type", PurchaseHeader."Document Type"::Order);
        PurchaseHeader.FilterGroup(-1);
        PurchaseHeader.SetFilter("No.", '@' + Query + '*');
        PurchaseHeader.SetFilter("Buy-from Vendor Name", '@*' + Query + '*');
        PurchaseHeader.SetFilter("Vendor Order No.", '@*' + Query + '*');
        PurchaseHeader.FilterGroup(0);

        if PurchaseHeader.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'PurchaseOrder');
                Obj.Add('id', PurchaseHeader."No.");
                Obj.Add('title', 'PO ' + PurchaseHeader."No.");
                Obj.Add('subtitle', PurchaseHeader."Buy-from Vendor Name");
                Obj.Add('score', CalcScore(PurchaseHeader."No.", PurchaseHeader."Buy-from Vendor Name", Query));
                Results.Add(Obj);
            until (PurchaseHeader.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchSalesInvoices(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesInvHeader: Record "Sales Invoice Header";
        Obj: JsonObject;
        Count: Integer;
    begin
        SalesInvHeader.SetLoadFields("No.", "Sell-to Customer Name", "External Document No.");
        SalesInvHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        SalesInvHeader.FilterGroup(-1);
        SalesInvHeader.SetFilter("No.", '@' + Query + '*');
        SalesInvHeader.SetFilter("Sell-to Customer Name", '@*' + Query + '*');
        SalesInvHeader.SetFilter("External Document No.", '@*' + Query + '*');
        SalesInvHeader.FilterGroup(0);

        if SalesInvHeader.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'SalesInvoice');
                Obj.Add('id', SalesInvHeader."No.");
                Obj.Add('title', 'SI ' + SalesInvHeader."No.");
                Obj.Add('subtitle', SalesInvHeader."Sell-to Customer Name");
                Obj.Add('score', CalcScore(SalesInvHeader."No.", SalesInvHeader."Sell-to Customer Name", Query));
                Results.Add(Obj);
            until (SalesInvHeader.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchPurchaseInvoices(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchInvHeader: Record "Purch. Inv. Header";
        Obj: JsonObject;
        Count: Integer;
    begin
        PurchInvHeader.SetLoadFields("No.", "Buy-from Vendor Name");
        PurchInvHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        PurchInvHeader.FilterGroup(-1);
        PurchInvHeader.SetFilter("No.", '@' + Query + '*');
        PurchInvHeader.SetFilter("Buy-from Vendor Name", '@*' + Query + '*');
        PurchInvHeader.FilterGroup(0);

        if PurchInvHeader.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'PurchaseInvoice');
                Obj.Add('id', PurchInvHeader."No.");
                Obj.Add('title', 'PI ' + PurchInvHeader."No.");
                Obj.Add('subtitle', PurchInvHeader."Buy-from Vendor Name");
                Obj.Add('score', CalcScore(PurchInvHeader."No.", PurchInvHeader."Buy-from Vendor Name", Query));
                Results.Add(Obj);
            until (PurchInvHeader.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchGLAccounts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        GLAccount: Record "G/L Account";
        Obj: JsonObject;
        Count: Integer;
    begin
        GLAccount.SetLoadFields("No.", Name, "Account Type");
        GLAccount.ReadIsolation := IsolationLevel::ReadUncommitted;
        GLAccount.FilterGroup(-1);
        GLAccount.SetFilter("No.", '@' + Query + '*');
        GLAccount.SetFilter(Name, '@*' + Query + '*');
        GLAccount.FilterGroup(0);

        if GLAccount.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'GLAccount');
                Obj.Add('id', GLAccount."No.");
                Obj.Add('title', GLAccount.Name);
                Obj.Add('subtitle', GLAccount."No." + ' · ' + Format(GLAccount."Account Type"));
                Obj.Add('score', CalcScore(GLAccount."No.", GLAccount.Name, Query));
                Results.Add(Obj);
            until (GLAccount.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchBankAccounts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        BankAccount: Record "Bank Account";
        Obj: JsonObject;
        Count: Integer;
    begin
        BankAccount.SetLoadFields("No.", Name, "Bank Account No.");
        BankAccount.ReadIsolation := IsolationLevel::ReadUncommitted;
        BankAccount.FilterGroup(-1);
        BankAccount.SetFilter("No.", '@' + Query + '*');
        BankAccount.SetFilter(Name, '@*' + Query + '*');
        BankAccount.SetFilter("Bank Account No.", '@*' + Query + '*');
        BankAccount.FilterGroup(0);

        if BankAccount.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'BankAccount');
                Obj.Add('id', BankAccount."No.");
                Obj.Add('title', BankAccount.Name);
                Obj.Add('subtitle', BankAccount."Bank Account No.");
                Obj.Add('score', CalcScore(BankAccount."No.", BankAccount.Name, Query));
                Results.Add(Obj);
            until (BankAccount.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchJobs(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Job: Record Job;
        Obj: JsonObject;
        Count: Integer;
    begin
        Job.SetLoadFields("No.", Description, "Bill-to Name");
        Job.ReadIsolation := IsolationLevel::ReadUncommitted;
        Job.FilterGroup(-1);
        Job.SetFilter("No.", '@' + Query + '*');
        Job.SetFilter(Description, '@*' + Query + '*');
        Job.SetFilter("Bill-to Name", '@*' + Query + '*');
        Job.FilterGroup(0);

        if Job.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Job');
                Obj.Add('id', Job."No.");
                Obj.Add('title', Job.Description);
                Obj.Add('subtitle', BuildJobSubtitle(Job."No.", Job."Bill-to Name"));
                Obj.Add('score', CalcScore(Job."No.", Job.Description, Query));
                Results.Add(Obj);
            until (Job.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchNavigation(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Count: Integer;
    begin
        // ── Master Data ──────────────────────────────────────────────────────
        AddNavResult(Page::"Customer List",            'Customers',                     'Master Data', Query, MaxResults, Count, Results);
        AddNavResult(Page::"Vendor List",              'Vendors',                       'Master Data', Query, MaxResults, Count, Results);
        AddNavResult(Page::"Item List",                'Items',                         'Master Data', Query, MaxResults, Count, Results);
        AddNavResult(Page::"Contact List",             'Contacts',                      'Master Data', Query, MaxResults, Count, Results);
        AddNavResult(Page::"Bank Account List",        'Bank Accounts',                 'Master Data', Query, MaxResults, Count, Results);
        AddNavResult(Page::"Job List",                 'Projects / Jobs',               'Master Data', Query, MaxResults, Count, Results);

        // ── Sales ────────────────────────────────────────────────────────────
        AddNavResult(Page::"Sales Orders",             'Sales Orders',                  'Sales',       Query, MaxResults, Count, Results);
        AddNavResult(Page::"Sales Quotes",             'Sales Quotes',                  'Sales',       Query, MaxResults, Count, Results);
        AddNavResult(Page::"Sales Invoice",           'Sales Invoices',                'Sales',       Query, MaxResults, Count, Results);
        AddNavResult(Page::"Sales Credit Memos",       'Sales Credit Memos',            'Sales',       Query, MaxResults, Count, Results);
        AddNavResult(Page::"Sales Return Orders",      'Sales Return Orders',           'Sales',       Query, MaxResults, Count, Results);
        AddNavResult(Page::"Posted Sales Shipments",   'Posted Sales Shipments',        'Sales',       Query, MaxResults, Count, Results);
        AddNavResult(Page::"Posted Sales Invoices",    'Posted Sales Invoices',         'Sales',       Query, MaxResults, Count, Results);
        AddNavResult(Page::"Posted Sales Credit Memos", 'Posted Sales Credit Memos',   'Sales',       Query, MaxResults, Count, Results);

        // ── Purchasing ───────────────────────────────────────────────────────
        AddNavResult(Page::"Purchase Orders",          'Purchase Orders',               'Purchasing',  Query, MaxResults, Count, Results);
        AddNavResult(Page::"Purchase Quotes",          'Purchase Quotes',               'Purchasing',  Query, MaxResults, Count, Results);
        AddNavResult(Page::"Purchase Invoices",        'Purchase Invoices',             'Purchasing',  Query, MaxResults, Count, Results);
        AddNavResult(Page::"Purchase Credit Memos",    'Purchase Credit Memos',         'Purchasing',  Query, MaxResults, Count, Results);
        AddNavResult(Page::"Posted Purchase Receipts", 'Posted Purchase Receipts',      'Purchasing',  Query, MaxResults, Count, Results);
        AddNavResult(Page::"Posted Purchase Invoices", 'Posted Purchase Invoices',      'Purchasing',  Query, MaxResults, Count, Results);
        AddNavResult(Page::"Posted Purchase Credit Memos", 'Posted Purchase Credit Memos', 'Purchasing', Query, MaxResults, Count, Results);

        // ── Finance ──────────────────────────────────────────────────────────
        AddNavResult(Page::"Chart of Accounts",        'Chart of Accounts',             'Finance',     Query, MaxResults, Count, Results);
        AddNavResult(Page::"General Journal",          'General Journal',               'Finance',     Query, MaxResults, Count, Results);
        AddNavResult(Page::"General Ledger Entries",   'G/L Entries',                   'Finance',     Query, MaxResults, Count, Results);
        AddNavResult(Page::"Customer Ledger Entries",  'Customer Ledger Entries',       'Finance',     Query, MaxResults, Count, Results);
        AddNavResult(Page::"Vendor Ledger Entries",    'Vendor Ledger Entries',         'Finance',     Query, MaxResults, Count, Results);
        AddNavResult(Page::"Item Ledger Entries",      'Item Ledger Entries',           'Finance',     Query, MaxResults, Count, Results);
        AddNavResult(Page::"Bank Account Ledger Entries", 'Bank Acc. Ledger Entries',   'Finance',     Query, MaxResults, Count, Results);
    end;

    local procedure AddNavResult(PageId: Integer; Title: Text; Category: Text; Query: Text; MaxResults: Integer; var Count: Integer; var Results: JsonArray)
    var
        Obj: JsonObject;
        SearchTarget: Text;
        TitleLower: Text;
        QueryLower: Text;
    begin
        if Count >= MaxResults then exit;

        QueryLower := LowerCase(Query);
        TitleLower := LowerCase(Title);
        // Match against title + category so e.g. "sales" hits all Sales pages
        SearchTarget := TitleLower + ' ' + LowerCase(Category);
        if StrPos(SearchTarget, QueryLower) = 0 then exit;

        Count += 1;
        Clear(Obj);
        Obj.Add('type', 'Navigation');
        Obj.Add('id', Format(PageId));
        Obj.Add('title', Title);
        Obj.Add('subtitle', Category);
        // Score: exact title = 100, title starts-with = 80, contains = 40
        if TitleLower = QueryLower then
            Obj.Add('score', 100)
        else
            if StrPos(TitleLower, QueryLower) = 1 then
                Obj.Add('score', 80)
            else
                Obj.Add('score', 40);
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
}
