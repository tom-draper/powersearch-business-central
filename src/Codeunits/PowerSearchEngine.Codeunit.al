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
using Microsoft.Sales.Setup;
using Microsoft.HumanResources.Employee;
using Microsoft.Foundation.NoSeries;
using System.Security.User;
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
using Microsoft.Inventory.Ledger;
using Microsoft.Purchases.Payables;
using Microsoft.Sales.Receivables;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Bank.BankAccount;
using Microsoft.Projects.Project.Job;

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

        if Setup."Search Navigation" then SearchNavigation(Query, MaxPerType, ResultArray);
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
        Setup."Search Navigation" := true;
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
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'Customer');
                Obj.Add('id', Customer."No.");
                Obj.Add('title', Customer.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Customer.City, Customer."Country/Region Code"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Customer."No.", Customer.Name, Query));
            until Customer.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchVendors(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Vendor: Record Vendor;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'Vendor');
                Obj.Add('id', Vendor."No.");
                Obj.Add('title', Vendor.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Vendor.City, Vendor."Country/Region Code"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Vendor."No.", Vendor.Name, Query));
            until Vendor.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchItems(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Item: Record Item;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'Item');
                Obj.Add('id', Item."No.");
                Obj.Add('title', Item.Description);
                Obj.Add('subtitle', Item."No." + ' · ' + Format(Item."Base Unit of Measure"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Item."No.", Item.Description, Query));
            until Item.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchContacts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Contact: Record Contact;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'Contact');
                Obj.Add('id', Contact."No.");
                Obj.Add('title', Contact.Name);
                Obj.Add('subtitle', BuildContactSubtitle(Contact."Company Name", Contact."Phone No."));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Contact."No.", Contact.Name, Query));
            until Contact.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchSalesOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesHeader: Record "Sales Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'SalesOrder');
                Obj.Add('id', SalesHeader."No.");
                Obj.Add('title', 'SO ' + SalesHeader."No.");
                Obj.Add('subtitle', SalesHeader."Sell-to Customer Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(SalesHeader."No.", SalesHeader."Sell-to Customer Name", Query));
            until SalesHeader.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchPurchaseOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchaseHeader: Record "Purchase Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'PurchaseOrder');
                Obj.Add('id', PurchaseHeader."No.");
                Obj.Add('title', 'PO ' + PurchaseHeader."No.");
                Obj.Add('subtitle', PurchaseHeader."Buy-from Vendor Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(PurchaseHeader."No.", PurchaseHeader."Buy-from Vendor Name", Query));
            until PurchaseHeader.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchSalesInvoices(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesInvHeader: Record "Sales Invoice Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'SalesInvoice');
                Obj.Add('id', SalesInvHeader."No.");
                Obj.Add('title', 'SI ' + SalesInvHeader."No.");
                Obj.Add('subtitle', SalesInvHeader."Sell-to Customer Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(SalesInvHeader."No.", SalesInvHeader."Sell-to Customer Name", Query));
            until SalesInvHeader.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchPurchaseInvoices(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchInvHeader: Record "Purch. Inv. Header";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
    begin
        PurchInvHeader.SetLoadFields("No.", "Buy-from Vendor Name");
        PurchInvHeader.ReadIsolation := IsolationLevel::ReadUncommitted;
        PurchInvHeader.FilterGroup(-1);
        PurchInvHeader.SetFilter("No.", '@' + Query + '*');
        PurchInvHeader.SetFilter("Buy-from Vendor Name", '@*' + Query + '*');
        PurchInvHeader.FilterGroup(0);

        if PurchInvHeader.FindSet() then
            repeat
                Clear(Obj);
                Obj.Add('type', 'PurchaseInvoice');
                Obj.Add('id', PurchInvHeader."No.");
                Obj.Add('title', 'PI ' + PurchInvHeader."No.");
                Obj.Add('subtitle', PurchInvHeader."Buy-from Vendor Name");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(PurchInvHeader."No.", PurchInvHeader."Buy-from Vendor Name", Query));
            until PurchInvHeader.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchGLAccounts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        GLAccount: Record "G/L Account";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
    begin
        GLAccount.SetLoadFields("No.", Name, "Account Type");
        GLAccount.ReadIsolation := IsolationLevel::ReadUncommitted;
        GLAccount.FilterGroup(-1);
        GLAccount.SetFilter("No.", '@' + Query + '*');
        GLAccount.SetFilter(Name, '@*' + Query + '*');
        GLAccount.FilterGroup(0);

        if GLAccount.FindSet() then
            repeat
                Clear(Obj);
                Obj.Add('type', 'GLAccount');
                Obj.Add('id', GLAccount."No.");
                Obj.Add('title', GLAccount.Name);
                Obj.Add('subtitle', GLAccount."No." + ' · ' + Format(GLAccount."Account Type"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(GLAccount."No.", GLAccount.Name, Query));
            until GLAccount.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchBankAccounts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        BankAccount: Record "Bank Account";
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'BankAccount');
                Obj.Add('id', BankAccount."No.");
                Obj.Add('title', BankAccount.Name);
                Obj.Add('subtitle', BankAccount."Bank Account No.");
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(BankAccount."No.", BankAccount.Name, Query));
            until BankAccount.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchJobs(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Job: Record Job;
        Obj: JsonObject;
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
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
                Clear(Obj);
                Obj.Add('type', 'Job');
                Obj.Add('id', Job."No.");
                Obj.Add('title', Job.Description);
                Obj.Add('subtitle', BuildJobSubtitle(Job."No.", Job."Bill-to Name"));
                AddTopResult(TopResultJsons, TopScores, TopCount, MaxResults, Obj, CalcScore(Job."No.", Job.Description, Query));
            until Job.Next() = 0;

        FlushTopResults(TopResultJsons, TopCount, Results);
    end;

    local procedure SearchNavigation(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        TopResultJsons: array[25] of Text;
        TopScores: array[25] of Integer;
        TopCount: Integer;
    begin
        // ── Master Data ──────────────────────────────────────────────────────
        AddNavResult(Page::"Customer List",            'Customers',               'Master Data', 'clients client accounts receivable ar debtors buyers',                                         Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Vendor List",              'Vendors',                 'Master Data', 'suppliers supplier accounts payable ap creditors sellers payables',                            Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Item List",                'Items',                   'Master Data', 'products product parts part inventory stock articles goods sku catalog',                       Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Contact List",             'Contacts',                'Master Data', 'crm people leads persons directory addresses',                                                 Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bank Account List",        'Bank Accounts',           'Master Data', 'banks bank cash treasury',                                                                     Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Job List",                 'Projects / Jobs',         'Master Data', 'projects project jobs engagements contracts work orders tasks',                                Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Sales ────────────────────────────────────────────────────────────
        AddNavResult(Page::"Sales Orders",             'Sales Orders',            'Sales',       'customer orders client orders so open orders',                                                 Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Quotes",             'Sales Quotes',            'Sales',       'quotes quote estimates proposals bids offers tenders',                                         Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Invoice",         'Sales Invoices',          'Sales',       'draft invoices open invoices proforma pro forma unposted',                                     Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Credit Memos",       'Sales Credit Memos',      'Sales',       'credit notes credits returns adjustments rebates credit memo',                                 Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales Return Orders",       'Sales Return Orders',          'Sales',       'returns rma return authorizations customer returns',                                           Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Blanket Sales Orders",      'Blanket Sales Orders',         'Sales',       'blanket orders frame agreements standing orders long term agreements contract',               Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Sales Shipments",    'Posted Sales Shipments',       'Sales',       'deliveries delivery notes shipments despatches dispatches goods out',                          Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Sales Invoices",     'Posted Sales Invoices',        'Sales',       'customer invoices ar invoices billed invoiced history',                                        Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Sales Credit Memos", 'Posted Sales Credit Memos',   'Sales',       'posted credits posted credit notes history',                                                   Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Purchasing ───────────────────────────────────────────────────────
        AddNavResult(Page::"Purchase Orders",          'Purchase Orders',         'Purchasing',  'supplier orders vendor orders po procurement orders buying',                                   Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Quotes",          'Purchase Quotes',         'Purchasing',  'supplier quotes vendor quotes request for quote rfq inquiry',                                  Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Invoices",        'Purchase Invoices',       'Purchasing',  'bills supplier invoices vendor invoices draft payable expenses unposted',                      Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Purchase Credit Memos",    'Purchase Credit Memos',   'Purchasing',  'supplier credits vendor credits supplier returns refunds',                                     Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Purchase Receipts", 'Posted Purchase Receipts', 'Purchasing', 'goods received grn receiving receipts goods receipt notes delivery',                          Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Purchase Invoices", 'Posted Purchase Invoices', 'Purchasing', 'supplier invoices vendor invoices paid bills ap invoices history expenses',                    Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Posted Purchase Credit Memos",  'Posted Purchase Credit Memos',  'Purchasing', 'posted supplier credits posted vendor credits history',                              Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Blanket Purchase Orders",        'Blanket Purchase Orders',       'Purchasing', 'blanket orders frame agreements standing orders long term contract supplier',            Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Inventory ────────────────────────────────────────────────────────
        AddNavResult(Page::"Item Journal",                'Item Journal',             'Inventory', 'stock adjustment journal inventory adjustment recount write off',                             Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Phys. Inventory Journal",     'Phys. Inventory Journal',  'Inventory', 'physical inventory journal stock count stocktake cycle count',                               Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Transfer Orders",             'Transfer Orders',          'Inventory', 'stock transfer location transfer inter site inter-site movement',                             Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Location List",                   'Locations',                'Inventory', 'warehouses warehouse sites stores depots bins',                                               Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Finance ──────────────────────────────────────────────────────────
        AddNavResult(Page::"Chart of Accounts",           'Chart of Accounts',        'Finance', 'gl general ledger coa accounts ledger nominal accounts account list',                         Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"General Journal",             'General Journal',          'Finance', 'journal journals gl journal general ledger journal postings manual entries',                   Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Payment Journal",             'Payment Journal',          'Finance', 'vendor payments supplier payments payment run bacs ach wire transfer pay',                     Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Cash Receipt Journal",        'Cash Receipt Journal',     'Finance', 'customer receipts customer payments cash receipts collections remittances',                    Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bank Acc. Reconciliation List", 'Bank Reconciliation',    'Finance', 'bank recon statement reconciliation match bank statement',                                     Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Fixed Asset List",            'Fixed Assets',             'Finance', 'assets equipment machinery furniture vehicles fa depreciation tangible',                       Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"General Ledger Entries",      'G/L Entries',              'Finance', 'gl entries general ledger entries ledger transactions journal entries postings',               Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Customer Ledger Entries",     'Customer Ledger Entries',  'Finance', 'receivables ar entries accounts receivable transactions debtors',                              Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Vendor Ledger Entries",       'Vendor Ledger Entries',    'Finance', 'payables ap entries accounts payable transactions creditors suppliers',                        Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Item Ledger Entries",         'Item Ledger Entries',      'Finance', 'stock ledger inventory entries stock movements transactions',                                  Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Bank Account Ledger Entries", 'Bank Acc. Ledger Entries', 'Finance', 'bank transactions bank entries payments receipts',                                             Query, MaxResults, TopResultJsons, TopScores, TopCount);

        // ── Setup / Admin ────────────────────────────────────────────────────
        AddNavResult(Page::"Company Information",         'Company Information',      'Setup',   'company settings administration details address info',                                         Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::Currencies,                  'Currencies',               'Setup',   'foreign currency exchange rates fx multi currency rates euro dollar pound',                                      Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Dimension List",                  'Dimensions',               'Setup',   'cost centers departments analysis codes financial dimensions segments',                         Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"User Setup",                  'User Setup',               'Setup',   'users access permissions posting dates allowed dates',                                         Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"No. Series",                  'Number Series',            'Setup',   'numbering sequences auto numbers document numbers',                                             Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Employee List",               'Employees',                'Setup',   'staff people hr human resources workers personnel',                                             Query, MaxResults, TopResultJsons, TopScores, TopCount);
        AddNavResult(Page::"Sales & Receivables Setup",   'Sales & Receivables Setup','Setup',   'sales setup receivables setup order setup invoice setup customer setup ar setup order management sales and receivables', Query, MaxResults, TopResultJsons, TopScores, TopCount);

        FlushTopResults(TopResultJsons, TopCount, Results);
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
                else
                    begin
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
                if HasTokenPrefix(Target, Token) then
                    Count += 1;
        until Token = '';

        exit(Count);
    end;

    local procedure TokensMatchInOrder(Query: Text; Target: Text): Boolean
    var
        Remaining: Text;
        Token: Text;
        PaddedTarget: Text;
        SearchFrom: Integer;
        RelativePos: Integer;
    begin
        PaddedTarget := ' ' + Target + ' ';
        Remaining := Query;
        SearchFrom := 1;

        repeat
            Token := NextToken(Remaining);
            if Token <> '' then begin
                RelativePos := StrPos(CopyStr(PaddedTarget, SearchFrom), ' ' + Token);
                if RelativePos = 0 then
                    exit(false);
                SearchFrom := SearchFrom + RelativePos + StrLen(Token);
            end;
        until Token = '';

        exit(true);
    end;

    local procedure HasTokenPrefix(Target: Text; Token: Text): Boolean
    begin
        exit(StrPos(' ' + Target + ' ', ' ' + Token) > 0);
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
}
