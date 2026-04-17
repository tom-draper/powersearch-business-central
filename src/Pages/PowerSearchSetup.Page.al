namespace PowerSearch.BusinessCentral;

page 61551 "PowerSearch Setup"
{
    PageType = Card;
    Caption = 'PowerSearch Setup';
    ApplicationArea = All;
    UsageCategory = Administration;
    SourceTable = "PowerSearch Setup";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(content)
        {
            group(General)
            {
                Caption = 'General';
                field("Max Results Per Type"; Rec."Max Results Per Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Maximum number of results returned per entity type (1–25). Increase this if users regularly need to see more matches.';
                }
            }
            group(EntityTypes)
            {
                Caption = 'Entity Types to Search';
                field("Search Customers"; Rec."Search Customers")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include customers in search results.';
                }
                field("Search Vendors"; Rec."Search Vendors")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include vendors in search results.';
                }
                field("Search Items"; Rec."Search Items")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include items/products in search results.';
                }
                field("Search Contacts"; Rec."Search Contacts")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include CRM contacts in search results.';
                }
                field("Search Sales Orders"; Rec."Search Sales Orders")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include open sales orders in search results.';
                }
                field("Search Purchase Orders"; Rec."Search Purchase Orders")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include open purchase orders in search results.';
                }
                field("Search Sales Invoices"; Rec."Search Sales Invoices")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include posted sales invoices in search results.';
                }
                field("Search Purchase Invoices"; Rec."Search Purchase Invoices")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include posted purchase invoices in search results.';
                }
                field("Search G/L Accounts"; Rec."Search G/L Accounts")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include general ledger accounts in search results.';
                }
                field("Search Bank Accounts"; Rec."Search Bank Accounts")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include bank accounts in search results.';
                }
                field("Search Jobs"; Rec."Search Jobs")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include projects / jobs in search results.';
                }
                field("Search Employees"; Rec."Search Employees")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include employees in search results.';
                }
                field("Search Fixed Assets"; Rec."Search Fixed Assets")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include fixed assets in search results.';
                }
                field("Search Resources"; Rec."Search Resources")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include resources in search results.';
                }
                field("Search Reports"; Rec."Search Reports")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include reports (Aged Accounts Payable, Aged Accounts Receivable, etc.) in search results.';
                }
                field("Search Posted Sales Cr. Memos"; Rec."Search Posted Sales Cr. Memos")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include posted sales credit memos in search results.';
                }
                field("Search Posted Sales Shipments"; Rec."Search Posted Sales Shipments")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include posted sales shipments in search results.';
                }
                field("Search Posted Purch. Receipts"; Rec."Search Posted Purch. Receipts")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include posted purchase receipts in search results.';
                }
                field("Search Posted Purch. Cr. Memos"; Rec."Search Posted Purch. Cr. Memos")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include posted purchase credit memos in search results.';
                }
                field("Search Transfer Orders"; Rec."Search Transfer Orders")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include transfer orders in search results.';
                }
                field("Search Navigation"; Rec."Search Navigation")
                {
                    ApplicationArea = All;
                    ToolTip = 'Include BC pages (Customer List, Sales Orders, Chart of Accounts, etc.) so users can jump directly to a list or page.';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        if not Rec.Get('') then
            Rec := Rec.GetOrCreate();
    end;
}
