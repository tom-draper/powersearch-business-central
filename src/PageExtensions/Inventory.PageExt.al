namespace PowerSearch.BusinessCentral;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Journal;
using Microsoft.Inventory.Counting.Journal;
using Microsoft.Inventory.Transfer;
using Microsoft.Inventory.Location;
using Microsoft.Inventory.Setup;
using Microsoft.Inventory.Requisition;

// ── Items ───────────────────────────────────────────────────────────────────

pageextension 61565 "PS Item List" extends "Item List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61574 "PS Item Card" extends "Item Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61605 "PS Item Ledg Entries" extends "Item Ledger Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Journals ────────────────────────────────────────────────────────────────

pageextension 61593 "PS Item Journal" extends "Item Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61594 "PS Phys Inventory Jnl" extends "Phys. Inventory Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Transfers ───────────────────────────────────────────────────────────────

pageextension 61595 "PS Transfer Orders" extends "Transfer Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61631 "PS Transfer Order Card" extends "Transfer Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Locations ───────────────────────────────────────────────────────────────

pageextension 61596 "PS Location List" extends "Location List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61632 "PS Location Card" extends "Location Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Setup ───────────────────────────────────────────────────────────────────

pageextension 61735 "PS Inventory Posting Setup" extends "Inventory Posting Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61638 "PS Inventory Setup" extends "Inventory Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Planning ─────────────────────────────────────────────────────────────────

pageextension 61669 "PS Planning Worksheet" extends "Planning Worksheet"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── SKUs & costing ───────────────────────────────────────────────────────────

pageextension 61744 "PS Stockkeeping Unit List" extends "Stockkeeping Unit List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61745 "PS Item Charges" extends "Item Charges"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
