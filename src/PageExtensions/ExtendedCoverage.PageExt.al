namespace PowerSearch.BusinessCentral;
using Microsoft.Bank.BankAccount;
using Microsoft.Sales.Document;
using Microsoft.HumanResources.Employee;
using Microsoft.FixedAssets.FixedAsset;
using Microsoft.Sales.Receivables;
using Microsoft.Bank.Ledger;
using Microsoft.Inventory.Ledger;
using Microsoft.Purchases.Payables;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Bank.Reconciliation;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Foundation.Company;
using Microsoft.Finance.Dimension;
using System.Security.User;
using Microsoft.Sales.Setup;
using Microsoft.Inventory.Location;
using Microsoft.Inventory.Transfer;
using Microsoft.Inventory.Counting.Journal;
using Microsoft.Inventory.Journal;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Document;
using Microsoft.Sales.History;
using Microsoft.Projects.Project.Job;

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
