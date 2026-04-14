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

/// Grants read access to all tables searched by PowerSearch.
/// Assign this to every user who needs the search overlay.
permissionset 61579 "PS-USER"
{
    Assignable = true;
    Caption = 'PowerSearch - User';
    Permissions =
        tabledata Customer = R,
        tabledata Vendor = R,
        tabledata Item = R,
        tabledata "Sales Header" = R,
        tabledata "Purchase Header" = R,
        tabledata "G/L Account" = R,
        tabledata Contact = R,
        tabledata "Sales Invoice Header" = R,
        tabledata "Purch. Inv. Header" = R,
        tabledata "Bank Account" = R,
        tabledata Job = R,
        tabledata "PowerSearch Setup" = R;
}
