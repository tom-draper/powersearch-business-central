namespace PowerSearch.BusinessCentral;
using Microsoft.Bank.BankAccount;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;
using Microsoft.Sales.Receivables;
using Microsoft.Sales.Setup;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Payables;
using Microsoft.Purchases.Setup;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.Currency;
using Microsoft.Bank.Ledger;
using Microsoft.Bank.Reconciliation;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Journal;
using Microsoft.Inventory.Transfer;
using Microsoft.Inventory.Location;
using Microsoft.Inventory.Setup;
using Microsoft.Inventory.Counting.Journal;
using Microsoft.FixedAssets.FixedAsset;
using Microsoft.HumanResources.Employee;
using Microsoft.HumanResources.Setup;
using Microsoft.Projects.Project.Job;
using Microsoft.Foundation.Company;
using Microsoft.Finance.Dimension;
using System.Security.User;

// Broaden overlay coverage so the PS control add-in stays available after
// navigating to common setup, journal, history, and ledger pages.
// These pages are present in the BC 27 symbols this app targets.

pageextension 61581 "PS Bank Account List" extends "Bank Account List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61582 "PS Job List" extends "Job List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61583 "PS Sales Quotes List" extends "Sales Quotes"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61584 "PS Sales Credit Memos" extends "Sales Credit Memos"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61585 "PS Sales Return Orders" extends "Sales Return Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61586 "PS Blanket Sales Orders" extends "Blanket Sales Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61587 "PS Posted Sales Shipments" extends "Posted Sales Shipments"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61588 "PS Purchase Quotes" extends "Purchase Quotes"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61589 "PS Purchase Invoices" extends "Purchase Invoices"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61590 "PS Purchase Credit Memos" extends "Purchase Credit Memos"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61591 "PS Posted Purchase Rcpts" extends "Posted Purchase Receipts"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61592 "PS Blanket Purchase Ord" extends "Blanket Purchase Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61593 "PS Item Journal" extends "Item Journal"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61594 "PS Phys Inventory Jnl" extends "Phys. Inventory Journal"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61595 "PS Transfer Orders" extends "Transfer Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61596 "PS Location List" extends "Location List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61597 "PS General Journal" extends "General Journal"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61598 "PS Payment Journal" extends "Payment Journal"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61599 "PS Cash Receipt Jnl" extends "Cash Receipt Journal"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61600 "PS Bank Rec List" extends "Bank Acc. Reconciliation List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61601 "PS Fixed Asset List" extends "Fixed Asset List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61602 "PS General Ledg Entries" extends "General Ledger Entries"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61603 "PS Cust Ledg Entries" extends "Customer Ledger Entries"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61604 "PS Vend Ledg Entries" extends "Vendor Ledger Entries"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61605 "PS Item Ledg Entries" extends "Item Ledger Entries"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61606 "PS Bank Acc Ledg Entries" extends "Bank Account Ledger Entries"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61607 "PS Company Information" extends "Company Information"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61608 "PS Posted Purch CrMemos" extends "Posted Purchase Credit Memos"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61609 "PS Dimension List" extends "Dimension List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61610 "PS User Setup" extends "User Setup"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61611 "PS Employee List" extends "Employee List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61612 "PS SalesRecv Setup" extends "Sales & Receivables Setup"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

// ── Card pages missing from list-only coverage ──────────────────────────────

pageextension 61613 "PS Sales Quote Card" extends "Sales Quote"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61614 "PS Sales Credit Memo Card" extends "Sales Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61615 "PS Sales Return Order Card" extends "Sales Return Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61616 "PS Blanket Sales Order Card" extends "Blanket Sales Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61617 "PS Purchase Quote Card" extends "Purchase Quote"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61618 "PS Purchase Credit Memo Card" extends "Purchase Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61619 "PS Purchase Return Orders" extends "Purchase Return Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61620 "PS Purchase Return Order Card" extends "Purchase Return Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61621 "PS Blanket Purchase Order Card" extends "Blanket Purchase Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61622 "PS Posted Sales Credit Memos" extends "Posted Sales Credit Memos"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61623 "PS Posted Sales Credit Memo" extends "Posted Sales Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61624 "PS Posted Sales Shipment" extends "Posted Sales Shipment"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61625 "PS Posted Purch. Credit Memo" extends "Posted Purchase Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61626 "PS Posted Purchase Receipt" extends "Posted Purchase Receipt"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61627 "PS Fixed Asset Card" extends "Fixed Asset Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61628 "PS Employee Card" extends "Employee Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61629 "PS Job Card" extends "Job Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61630 "PS Bank Account Card" extends "Bank Account Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61631 "PS Transfer Order Card" extends "Transfer Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61632 "PS Location Card" extends "Location Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61633 "PS G/L Account Card" extends "G/L Account Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Additional journals ─────────────────────────────────────────────────────

pageextension 61634 "PS Sales Journal" extends "Sales Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61635 "PS Purchase Journal" extends "Purchase Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Setup & finance ─────────────────────────────────────────────────────────

pageextension 61636 "PS General Ledger Setup" extends "General Ledger Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61637 "PS Purchases & Payables Setup" extends "Purchases & Payables Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61638 "PS Inventory Setup" extends "Inventory Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61639 "PS Human Resources Setup" extends "Human Resources Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61640 "PS Currencies" extends "Currencies"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
