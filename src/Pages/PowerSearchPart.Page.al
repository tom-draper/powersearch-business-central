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
using Microsoft.Bank.BankAccount;
using Microsoft.Projects.Project.Job;
using Microsoft.Inventory.Transfer;
using Microsoft.Manufacturing.Document;

page 61550 "PS Part"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = ' ';
    // 1×1 px — all UI is the JS overlay injected into the BC shell.

    layout
    {
        area(content)
        {
            usercontrol(SearchAddin; PowerSearch)
            {
                ApplicationArea = All;

                /// JS fires this once after init (only when not already cached in
                /// shared state) to load recent searches without blocking ControlReady.
                trigger OnRequestRecentSearches()
                var
                    RecentSearches: Codeunit "PowerSearch Recent Searches";
                    SessionState: Codeunit "PowerSearch Session State";
                begin
                    if SessionState.IsRecentSearchesLoaded() then
                        exit;
                    CurrPage.SearchAddin.SetRecentSearches(RecentSearches.GetRecentSearches());
                    SessionState.MarkRecentSearchesLoaded();
                end;

                /// JS fires this when the user types a search query (debounced 250 ms).
                trigger OnSearch(Query: Text)
                var
                    Engine: Codeunit "PowerSearch Engine";
                    ResultsJson: Text;
                begin
                    LastQuery := Query;
                    ResultsJson := Engine.Search(Query, 0); // 0 = honour setup
                    CurrPage.SearchAddin.SetSearchResults(ResultsJson);
                end;

                /// JS fires this when the user selects a result.
                trigger OnNavigate(RecordType: Text; RecordId: Text)
                var
                    RecentSearches: Codeunit "PowerSearch Recent Searches";
                    Telemetry: Codeunit "PowerSearch Telemetry";
                begin
                    if LastQuery <> '' then
                        RecentSearches.AddRecentSearch(LastQuery);
                    Telemetry.LogNavigate(RecordType);
                    Commit(); // Finalize write transaction for RecentSearches/Telemetry before Modal calls
                    NavigateTo(RecordType, RecordId);
                end;
            }
        }
    }

    var
        LastQuery: Text;

    local procedure NavigateTo(RecordType: Text; RecordId: Text)
    var
        Customer: Record Customer;
        Vendor: Record Vendor;
        Item: Record Item;
        SalesHeader: Record "Sales Header";
        PurchaseHeader: Record "Purchase Header";
        GLAccount: Record "G/L Account";
        Contact: Record Contact;
        SalesInvHeader: Record "Sales Invoice Header";
        PurchInvHeader: Record "Purch. Inv. Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        SalesShipmentHeader: Record "Sales Shipment Header";
        PurchRcptHeader: Record "Purch. Rcpt. Header";
        PurchCrMemoHeader: Record "Purch. Cr. Memo Hdr.";
        BankAccount: Record "Bank Account";
        Job: Record Job;
        TransferHeader: Record "Transfer Header";
        ProductionOrder: Record "Production Order";
        NavPageId: Integer;
        ReportId: Integer;
        ActionParam: Text;
        BaseActionId: Text;
    begin
        case RecordType of
            'Calculator':
                CurrPage.SearchAddin.SetSearchQuery(RecordId);
            'Report':
                if Evaluate(ReportId, RecordId) then
                    Report.RunModal(ReportId);
            'Action':
                begin
                    BaseActionId := RecordId;
                    if RecordId.Contains(':') then begin
                        ActionParam := RecordId.Substring(RecordId.IndexOf(':') + 1);
                        BaseActionId := RecordId.Substring(1, RecordId.IndexOf(':') - 1);
                    end;

                    case BaseActionId of
                        'NewSalesOrder':
                            begin
                                SalesHeader.Init();
                                SalesHeader."Document Type" := SalesHeader."Document Type"::Order;
                                if ActionParam <> '' then
                                    SalesHeader.Validate("Sell-to Customer No.", ActionParam);
                                SalesHeader.Insert(true);
                                Page.Run(Page::"Sales Order", SalesHeader);
                            end;
                        'NewPurchaseOrder':
                            begin
                                PurchaseHeader.Init();
                                PurchaseHeader."Document Type" := PurchaseHeader."Document Type"::Order;
                                if ActionParam <> '' then
                                    PurchaseHeader.Validate("Buy-from Vendor No.", ActionParam);
                                PurchaseHeader.Insert(true);
                                Page.Run(Page::"Purchase Order", PurchaseHeader);
                            end;
                        'NewSalesQuote':
                            begin
                                SalesHeader.Init();
                                SalesHeader."Document Type" := SalesHeader."Document Type"::Quote;
                                if ActionParam <> '' then
                                    SalesHeader.Validate("Sell-to Customer No.", ActionParam);
                                SalesHeader.Insert(true);
                                Page.Run(Page::"Sales Quote", SalesHeader);
                            end;
                        'NewSalesInvoice':
                            begin
                                SalesHeader.Init();
                                SalesHeader."Document Type" := SalesHeader."Document Type"::Invoice;
                                if ActionParam <> '' then
                                    SalesHeader.Validate("Sell-to Customer No.", ActionParam);
                                SalesHeader.Insert(true);
                                Page.Run(Page::"Sales Invoice", SalesHeader);
                            end;
                        'NewPurchaseInvoice':
                            begin
                                PurchaseHeader.Init();
                                PurchaseHeader."Document Type" := PurchaseHeader."Document Type"::Invoice;
                                if ActionParam <> '' then
                                    PurchaseHeader.Validate("Buy-from Vendor No.", ActionParam);
                                PurchaseHeader.Insert(true);
                                Page.Run(Page::"Purchase Invoice", PurchaseHeader);
                            end;
                        'NewCustomer':
                            begin
                                Customer.Init();
                                Customer.Insert(true);
                                Page.Run(Page::"Customer Card", Customer);
                            end;
                        'NewVendor':
                            begin
                                Vendor.Init();
                                Vendor.Insert(true);
                                Page.Run(Page::"Vendor Card", Vendor);
                            end;
                        'NewItem':
                            begin
                                Item.Init();
                                Item.Insert(true);
                                Page.Run(Page::"Item Card", Item);
                            end;
                        'NewContact':
                            begin
                                Contact.Init();
                                Contact.Insert(true);
                                Page.Run(Page::"Contact Card", Contact);
                            end;
                        'NewTransferOrder':
                            begin
                                TransferHeader.Init();
                                TransferHeader.Insert(true);
                                Page.Run(Page::"Transfer Order", TransferHeader);
                            end;
                        'NewProductionOrder':
                            begin
                                ProductionOrder.Init();
                                ProductionOrder.Status := ProductionOrder.Status::Released;
                                ProductionOrder.Insert(true);
                                Page.Run(Page::"Released Production Order", ProductionOrder);
                            end;
                        'NewJob':
                            begin
                                Job.Init();
                                Job.Insert(true);
                                Page.Run(Page::"Job Card", Job);
                            end;
                    end;
                end;

            'Navigation':
                if Evaluate(NavPageId, RecordId) then
                    Page.Run(NavPageId);

            'Customer':
                if Customer.Get(RecordId) then
                    Page.Run(Page::"Customer Card", Customer);

            'Vendor':
                if Vendor.Get(RecordId) then
                    Page.Run(Page::"Vendor Card", Vendor);

            'Item':
                if Item.Get(RecordId) then
                    Page.Run(Page::"Item Card", Item);

            'Contact':
                if Contact.Get(RecordId) then
                    Page.Run(Page::"Contact Card", Contact);

            'SalesOrder':
                begin
                    SalesHeader.SetRange("Document Type", SalesHeader."Document Type"::Order);
                    SalesHeader.SetRange("No.", RecordId);
                    if SalesHeader.FindFirst() then
                        Page.Run(Page::"Sales Order", SalesHeader);
                end;

            'PurchaseOrder':
                begin
                    PurchaseHeader.SetRange("Document Type", PurchaseHeader."Document Type"::Order);
                    PurchaseHeader.SetRange("No.", RecordId);
                    if PurchaseHeader.FindFirst() then
                        Page.Run(Page::"Purchase Order", PurchaseHeader);
                end;

            'SalesInvoice':
                begin
                    SalesInvHeader.SetRange("No.", RecordId);
                    if SalesInvHeader.FindFirst() then
                        Page.Run(Page::"Posted Sales Invoice", SalesInvHeader);
                end;

            'PurchaseInvoice':
                begin
                    PurchInvHeader.SetRange("No.", RecordId);
                    if PurchInvHeader.FindFirst() then
                        Page.Run(Page::"Posted Purchase Invoice", PurchInvHeader);
                end;

            'GLAccount':
                if GLAccount.Get(RecordId) then
                    Page.Run(Page::"G/L Account Card", GLAccount);

            'BankAccount':
                if BankAccount.Get(RecordId) then
                    Page.Run(Page::"Bank Account Card", BankAccount);

            'Job':
                begin
                    Job.SetRange("No.", RecordId);
                    if Job.FindFirst() then
                        Page.Run(Page::"Job Card", Job);
                end;

            'PostedSalesCreditMemo':
                if SalesCrMemoHeader.Get(RecordId) then
                    Page.Run(Page::"Posted Sales Credit Memo", SalesCrMemoHeader);

            'PostedSalesShipment':
                if SalesShipmentHeader.Get(RecordId) then
                    Page.Run(Page::"Posted Sales Shipment", SalesShipmentHeader);

            'PostedPurchaseReceipt':
                if PurchRcptHeader.Get(RecordId) then
                    Page.Run(Page::"Posted Purchase Receipt", PurchRcptHeader);

            'PostedPurchaseCreditMemo':
                if PurchCrMemoHeader.Get(RecordId) then
                    Page.Run(Page::"Posted Purchase Credit Memo", PurchCrMemoHeader);

            'TransferOrder':
                if TransferHeader.Get(RecordId) then
                    Page.Run(Page::"Transfer Order", TransferHeader);
        end;
    end;
}
