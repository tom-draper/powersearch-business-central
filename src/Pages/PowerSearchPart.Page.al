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

                /// Addin is mounted: push recent searches so the overlay can show them
                /// before the user has typed anything.
                trigger ControlReady()
                var
                    RecentSearches: Codeunit "PowerSearch Recent Searches";
                begin
                    CurrPage.SearchAddin.SetRecentSearches(RecentSearches.GetRecentSearches());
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
        BankAccount: Record "Bank Account";
        Job: Record Job;
        NavPageId: Integer;
    begin
        case RecordType of
            'Action':
                case RecordId of
                    'NewSalesOrder':
                        begin
                            SalesHeader.Init();
                            SalesHeader."Document Type" := SalesHeader."Document Type"::Order;
                            SalesHeader.Insert(true);
                            Page.Run(Page::"Sales Order", SalesHeader);
                        end;
                    'NewPurchaseOrder':
                        begin
                            PurchaseHeader.Init();
                            PurchaseHeader."Document Type" := PurchaseHeader."Document Type"::Order;
                            PurchaseHeader.Insert(true);
                            Page.Run(Page::"Purchase Order", PurchaseHeader);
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
        end;
    end;
}
