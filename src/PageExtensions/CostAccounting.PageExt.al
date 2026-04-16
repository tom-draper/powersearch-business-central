namespace PowerSearch.BusinessCentral;

using Microsoft.CostAccounting.Account;
using Microsoft.CostAccounting.Budget;
using Microsoft.CostAccounting.Allocation;
using Microsoft.CostAccounting.Journal;
using Microsoft.CostAccounting.Ledger;
using Microsoft.CostAccounting.Setup;

pageextension 61724 "PS Cost Type List" extends "Cost Type List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61725 "PS Chart of Cost Centers" extends "Chart of Cost Centers"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61726 "PS Chart of Cost Objects" extends "Chart of Cost Objects"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61727 "PS Cost Budget Names" extends "Cost Budget Names"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61728 "PS Cost Allocation Sources" extends "Cost Allocation Sources"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61729 "PS Cost Journal" extends "Cost Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61730 "PS Cost Entries" extends "Cost Entries"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61731 "PS Cost Accounting Setup" extends "Cost Accounting Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
