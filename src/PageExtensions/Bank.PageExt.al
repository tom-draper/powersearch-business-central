namespace PowerSearch.BusinessCentral;

using Microsoft.Bank.BankAccount;
using Microsoft.Bank.Ledger;
using Microsoft.Bank.Reconciliation;
using Microsoft.Bank.Check;
using Microsoft.Bank.Payment;

pageextension 61581 "PS Bank Account List" extends "Bank Account List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61630 "PS Bank Account Card" extends "Bank Account Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61606 "PS Bank Acc Ledg Entries" extends "Bank Account Ledger Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61600 "PS Bank Rec List" extends "Bank Acc. Reconciliation List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61754 "PS Check Ledger Entries" extends "Check Ledger Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61755 "PS Payment Registration" extends "Payment Registration"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
