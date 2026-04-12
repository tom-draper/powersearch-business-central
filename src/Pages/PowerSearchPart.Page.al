namespace PowerSearch.BusinessCentral;

using Microsoft.Sales.Customer;
using Microsoft.Purchases.Vendor;
using Microsoft.Inventory.Item;
using Microsoft.Sales.Document;
using Microsoft.Purchases.Document;
using Microsoft.Finance.GeneralLedger.Account;

page 50100 "PowerSearch Part"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'PowerSearch';
    // Keep the part invisible — it exists purely to mount the JS addin.
    // Visible = true;

    layout
    {
        area(content)
        {
            usercontrol(SearchAddin; PowerSearch)
            {
                ApplicationArea = All;

                trigger ControlReady()
                begin
                    // Addin is mounted and listening for "/" keystrokes.
                end;

                /// JS fires this when the user types a search query (debounced).
                trigger OnSearch(Query: Text)
                var
                    Engine: Codeunit "PowerSearch Engine";
                    ResultsJson: Text;
                begin
                    ResultsJson := Engine.Search(Query, 5);
                    CurrPage.SearchAddin.SetSearchResults(ResultsJson);
                end;

                /// JS fires this when the user selects a result.
                trigger OnNavigate(RecordType: Text; RecordId: Text)
                begin
                    NavigateTo(RecordType, RecordId);
                end;
            }
        }
    }

    local procedure NavigateTo(RecordType: Text; RecordId: Text)
    var
        Customer: Record Customer;
        Vendor: Record Vendor;
        Item: Record Item;
        SalesHeader: Record "Sales Header";
        PurchaseHeader: Record "Purchase Header";
        GLAccount: Record "G/L Account";
    begin
        case RecordType of
            'Customer':
                if Customer.Get(RecordId) then
                    Page.Run(Page::"Customer Card", Customer);

            'Vendor':
                if Vendor.Get(RecordId) then
                    Page.Run(Page::"Vendor Card", Vendor);

            'Item':
                if Item.Get(RecordId) then
                    Page.Run(Page::"Item Card", Item);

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

            'GLAccount':
                if GLAccount.Get(RecordId) then
                    Page.Run(Page::"G/L Account Card", GLAccount);
        end;
    end;
}
