namespace PowerSearch.BusinessCentral;

using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;
using Microsoft.Sales.Receivables;
using Microsoft.Sales.Setup;
using Microsoft.Sales.Pricing;

// ── Customers ───────────────────────────────────────────────────────────────

pageextension 61563 "PS Customer List" extends "Customer List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61577 "PS Customer Card" extends "Customer Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Orders ──────────────────────────────────────────────────────────────────

pageextension 61567 "PS Sales Orders List" extends "Sales Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61575 "PS Sales Order Card" extends "Sales Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Quotes ──────────────────────────────────────────────────────────────────

pageextension 61583 "PS Sales Quotes List" extends "Sales Quotes"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61613 "PS Sales Quote Card" extends "Sales Quote"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Invoices ────────────────────────────────────────────────────────────────

pageextension 61578 "PS Sales Invoice Card" extends "Sales Invoice"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61569 "PS Posted Sales Inv List" extends "Posted Sales Invoices"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Credit memos ────────────────────────────────────────────────────────────

pageextension 61584 "PS Sales Credit Memos" extends "Sales Credit Memos"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61614 "PS Sales Credit Memo Card" extends "Sales Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61622 "PS Posted Sales Credit Memos" extends "Posted Sales Credit Memos"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61623 "PS Posted Sales Credit Memo" extends "Posted Sales Credit Memo"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Return orders ───────────────────────────────────────────────────────────

pageextension 61585 "PS Sales Return Orders" extends "Sales Return Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61615 "PS Sales Return Order Card" extends "Sales Return Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Blanket orders ──────────────────────────────────────────────────────────

pageextension 61586 "PS Blanket Sales Orders" extends "Blanket Sales Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61616 "PS Blanket Sales Order Card" extends "Blanket Sales Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Shipments ───────────────────────────────────────────────────────────────

pageextension 61587 "PS Posted Sales Shipments" extends "Posted Sales Shipments"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61624 "PS Posted Sales Shipment" extends "Posted Sales Shipment"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Receivables & setup ─────────────────────────────────────────────────────

pageextension 61603 "PS Cust Ledg Entries" extends "Customer Ledger Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61612 "PS SalesRecv Setup" extends "Sales & Receivables Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61733 "PS Customer Posting Groups" extends "Customer Posting Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Pricing ──────────────────────────────────────────────────────────────────

pageextension 61746 "PS Sales Price List" extends "Sales Price List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61747 "PS Customer Price Groups" extends "Customer Price Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61748 "PS Customer Discount Groups" extends "Customer Disc. Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
