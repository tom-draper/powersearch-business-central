namespace PowerSearch.BusinessCentral;

using Microsoft.Purchases.Vendor;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Payables;
using Microsoft.Purchases.Setup;

// ── Vendors ─────────────────────────────────────────────────────────────────

pageextension 61564 "PS Vendor List" extends "Vendor List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61573 "PS Vendor Card" extends "Vendor Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Orders ──────────────────────────────────────────────────────────────────

pageextension 61568 "PS Purch. Orders List" extends "Purchase Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61576 "PS Purchase Order Card" extends "Purchase Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Quotes ──────────────────────────────────────────────────────────────────

pageextension 61588 "PS Purchase Quotes" extends "Purchase Quotes"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61617 "PS Purchase Quote Card" extends "Purchase Quote"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Invoices ────────────────────────────────────────────────────────────────

pageextension 61589 "PS Purchase Invoices" extends "Purchase Invoices"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61570 "PS Posted Purch Inv List" extends "Posted Purchase Invoices"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Credit memos ────────────────────────────────────────────────────────────

pageextension 61590 "PS Purchase Credit Memos" extends "Purchase Credit Memos"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61618 "PS Purchase Credit Memo Card" extends "Purchase Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61608 "PS Posted Purch CrMemos" extends "Posted Purchase Credit Memos"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61625 "PS Posted Purch. Credit Memo" extends "Posted Purchase Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Return orders ───────────────────────────────────────────────────────────

pageextension 61619 "PS Purchase Return Orders" extends "Purchase Return Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61620 "PS Purchase Return Order Card" extends "Purchase Return Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Blanket orders ──────────────────────────────────────────────────────────

pageextension 61592 "PS Blanket Purchase Ord" extends "Blanket Purchase Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61621 "PS Blanket Purchase Order Card" extends "Blanket Purchase Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Receipts ────────────────────────────────────────────────────────────────

pageextension 61591 "PS Posted Purchase Rcpts" extends "Posted Purchase Receipts"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61626 "PS Posted Purchase Receipt" extends "Posted Purchase Receipt"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Payables & setup ────────────────────────────────────────────────────────

pageextension 61604 "PS Vend Ledg Entries" extends "Vendor Ledger Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61637 "PS Purchases & Payables Setup" extends "Purchases & Payables Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61734 "PS Vendor Posting Groups" extends "Vendor Posting Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
