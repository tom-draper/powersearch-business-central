namespace PowerSearch.BusinessCentral;

using Microsoft.Sales.Customer;
using Microsoft.Purchases.Vendor;
using Microsoft.Inventory.Item;
using Microsoft.CRM.Contact;
using Microsoft.Sales.Document;
using Microsoft.Purchases.Document;
using Microsoft.Sales.History;
using Microsoft.Purchases.History;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Bank.BankAccount;
using Microsoft.Projects.Project.Job;

// Embeds the PowerSearch part into common list and card pages so the
// AL↔JS bridge stays active regardless of where the user navigates.
// The addin is visually invisible via 0×0 dimensions + VerticalShrink/HorizontalShrink
// on the ControlAddin — do NOT set Visible = false here, that prevents JS from running.

// ── List pages ─────────────────────────────────────────────────────────────

pageextension 61563 "PS Customer List" extends "Customer List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61564 "PS Vendor List" extends "Vendor List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61565 "PS Item List" extends "Item List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61566 "PS Contact List" extends "Contact List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61567 "PS Sales Orders List" extends "Sales Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61568 "PS Purch. Orders List" extends "Purchase Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61569 "PS Posted Sales Inv List" extends "Posted Sales Invoices"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61570 "PS Posted Purch Inv List" extends "Posted Purchase Invoices"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61571 "PS Chart of Accounts" extends "Chart of Accounts"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

// ── Card pages ─────────────────────────────────────────────────────────────

pageextension 61572 "PS Contact Card" extends "Contact Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61577 "PS Customer Card" extends "Customer Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61573 "PS Vendor Card" extends "Vendor Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61574 "PS Item Card" extends "Item Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61575 "PS Sales Order Card" extends "Sales Order"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61576 "PS Purchase Order Card" extends "Purchase Order"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 61578 "PS Sales Invoice Card" extends "Sales Invoice"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}
