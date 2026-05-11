namespace PowerSearch.BusinessCentral;

using Microsoft.Purchases.Vendor;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Payables;
using Microsoft.Purchases.Setup;

// ── Vendors ─────────────────────────────────────────────────────────────────

pageextension 61564 "PS Vendor List" extends "Vendor List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61573 "PS Vendor Card" extends "Vendor Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Orders ──────────────────────────────────────────────────────────────────

pageextension 61568 "PS Purch. Orders List" extends "Purchase Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61576 "PS Purchase Order Card" extends "Purchase Order"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Quotes ──────────────────────────────────────────────────────────────────

pageextension 61588 "PS Purchase Quotes" extends "Purchase Quotes"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61617 "PS Purchase Quote Card" extends "Purchase Quote"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Invoices ────────────────────────────────────────────────────────────────

pageextension 61589 "PS Purchase Invoices" extends "Purchase Invoices"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61570 "PS Posted Purch Inv List" extends "Posted Purchase Invoices"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Credit memos ────────────────────────────────────────────────────────────

pageextension 61590 "PS Purchase Credit Memos" extends "Purchase Credit Memos"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61618 "PS Purchase Credit Memo Card" extends "Purchase Credit Memo"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61608 "PS Posted Purch CrMemos" extends "Posted Purchase Credit Memos"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61625 "PS Posted Purch. Credit Memo" extends "Posted Purchase Credit Memo"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Return orders ───────────────────────────────────────────────────────────

pageextension 61619 "PS Purchase Return Orders" extends "Purchase Return Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61620 "PS Purchase Return Order Card" extends "Purchase Return Order"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Blanket orders ──────────────────────────────────────────────────────────

pageextension 61592 "PS Blanket Purchase Ord" extends "Blanket Purchase Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61621 "PS Blanket Purchase Order Card" extends "Blanket Purchase Order"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Receipts ────────────────────────────────────────────────────────────────

pageextension 61591 "PS Posted Purchase Rcpts" extends "Posted Purchase Receipts"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61626 "PS Posted Purchase Receipt" extends "Posted Purchase Receipt"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Payables & setup ────────────────────────────────────────────────────────

pageextension 61604 "PS Vend Ledg Entries" extends "Vendor Ledger Entries"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61637 "PS Purchases & Payables Setup" extends "Purchases & Payables Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61734 "PS Vendor Posting Groups" extends "Vendor Posting Groups"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }


pageextension 61760 "PS Posted Purchase Return Shipments" extends "Posted Purchase Return Shipments"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61761 "PS Shopify Shops" extends "Shopify Shops"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61762 "PS Shopify Orders" extends "Shopify Orders"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61763 "PS Shopify Returns" extends "Shopify Returns"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}
