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

// Embeds the (invisible) PowerSearch part into common list and card pages so the
// AL↔JS bridge stays active regardless of where the user navigates.
// Visible = false suppresses the empty FactBox panel while still mounting the addin.

// ── List pages ─────────────────────────────────────────────────────────────

pageextension 50107 "PS Customer List" extends "Customer List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50108 "PS Vendor List" extends "Vendor List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50109 "PS Item List" extends "Item List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50110 "PS Contact List" extends "Contact List"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50111 "PS Sales Orders List" extends "Sales Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50112 "PS Purch. Orders List" extends "Purchase Orders"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50113 "PS Posted Sales Inv List" extends "Posted Sales Invoices"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50114 "PS Posted Purch Inv List" extends "Posted Purchase Invoices"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50115 "PS Chart of Accounts" extends "Chart of Accounts"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

// ── Card pages ─────────────────────────────────────────────────────────────

pageextension 50116 "PS Customer Card" extends "Customer Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50117 "PS Vendor Card" extends "Vendor Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50118 "PS Item Card" extends "Item Card"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50119 "PS Sales Order Card" extends "Sales Order"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}

pageextension 50120 "PS Purchase Order Card" extends "Purchase Order"
{
    layout
    {
        addfirst(factboxes)
        {
            part(PowerSearchPart; "PS Part") { ApplicationArea = All; Visible = false; }
        }
    }
}
