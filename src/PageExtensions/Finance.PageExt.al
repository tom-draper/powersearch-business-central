namespace PowerSearch.BusinessCentral;

using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.GeneralLedger.Budget;
using Microsoft.Foundation.PaymentTerms;
using Microsoft.Inventory.Location;
using Microsoft.Foundation.Shipping;
using Microsoft.Finance.Dimension;
using Microsoft.Finance.Currency;

// ── Chart of accounts ───────────────────────────────────────────────────────

pageextension 61571 "PS Chart of Accounts" extends "Chart of Accounts"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61633 "PS G/L Account Card" extends "G/L Account Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61602 "PS General Ledg Entries" extends "General Ledger Entries"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Journals ────────────────────────────────────────────────────────────────

pageextension 61597 "PS General Journal" extends "General Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61598 "PS Payment Journal" extends "Payment Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61599 "PS Cash Receipt Jnl" extends "Cash Receipt Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61634 "PS Sales Journal" extends "Sales Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61635 "PS Purchase Journal" extends "Purchase Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Dimensions & currencies ─────────────────────────────────────────────────

pageextension 61609 "PS Dimension List" extends "Dimension List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61640 "PS Currencies" extends "Currencies"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Setup ───────────────────────────────────────────────────────────────────

pageextension 61636 "PS General Ledger Setup" extends "General Ledger Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61732 "PS General Posting Setup" extends "General Posting Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Budgets ──────────────────────────────────────────────────────────────────

pageextension 61753 "PS G/L Budget Names" extends "G/L Budget Names"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61754 "PS Payment Terms" extends "Payment Terms"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}


pageextension 61756 "PS Responsibility Center" extends "Responsibility Center Card"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61757 "PS Shipping Agents" extends "Shipping Agents"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}
