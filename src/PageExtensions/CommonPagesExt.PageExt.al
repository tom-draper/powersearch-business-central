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

pageextension 50107 "PS Customer List" extends "Customer List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50108 "PS Vendor List" extends "Vendor List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50109 "PS Item List" extends "Item List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50110 "PS Contact List" extends "Contact List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50111 "PS Sales Orders List" extends "Sales Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50112 "PS Purch. Orders List" extends "Purchase Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50113 "PS Posted Sales Inv List" extends "Posted Sales Invoices"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50114 "PS Posted Purch Inv List" extends "Posted Purchase Invoices"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50115 "PS Chart of Accounts" extends "Chart of Accounts"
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

pageextension 50116 "PS Contact Card" extends "Contact Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50121 "PS Customer Card" extends "Customer Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50117 "PS Vendor Card" extends "Vendor Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50118 "PS Item Card" extends "Item Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50119 "PS Sales Order Card" extends "Sales Order"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50120 "PS Purchase Order Card" extends "Purchase Order"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}

pageextension 50122 "PS Sales Invoice Card" extends "Sales Invoice"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; }
        }
    }
}
