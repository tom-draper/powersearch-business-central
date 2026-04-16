namespace PowerSearch.BusinessCentral;

using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.GeneralLedger.Budget;
using Microsoft.Sales.Customer;
using Microsoft.Inventory.Item;
using Microsoft.Purchases.Vendor;
using Microsoft.Finance.Dimension;
using Microsoft.Finance.Currency;

// ── Chart of accounts ───────────────────────────────────────────────────────

pageextension 61571 "PS Chart of Accounts" extends "Chart of Accounts"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61633 "PS G/L Account Card" extends "G/L Account Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61602 "PS General Ledg Entries" extends "General Ledger Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Journals ────────────────────────────────────────────────────────────────

pageextension 61597 "PS General Journal" extends "General Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61598 "PS Payment Journal" extends "Payment Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61599 "PS Cash Receipt Jnl" extends "Cash Receipt Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61634 "PS Sales Journal" extends "Sales Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61635 "PS Purchase Journal" extends "Purchase Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Dimensions & currencies ─────────────────────────────────────────────────

pageextension 61609 "PS Dimension List" extends "Dimension List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61640 "PS Currencies" extends "Currencies"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Setup ───────────────────────────────────────────────────────────────────

pageextension 61636 "PS General Ledger Setup" extends "General Ledger Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61732 "PS General Posting Setup" extends "General Posting Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61733 "PS Customer Posting Groups" extends "Customer Posting Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61734 "PS Vendor Posting Groups" extends "Vendor Posting Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61735 "PS Inventory Posting Setup" extends "Inventory Posting Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Budgets ──────────────────────────────────────────────────────────────────

pageextension 61753 "PS G/L Budget Names" extends "G/L Budget Names"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
