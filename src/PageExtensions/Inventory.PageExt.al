namespace PowerSearch.BusinessCentral;

using Microsoft.Inventory.Item;
using Microsoft.Inventory.Tracking;
using Microsoft.Inventory.Item.Substitution;
using Microsoft.Foundation.UOM;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Journal;
using Microsoft.Inventory.Counting.Journal;
using Microsoft.Inventory.Transfer;
using Microsoft.Inventory.Location;
using Microsoft.Inventory.Setup;
using Microsoft.Inventory.Requisition;

// ── Items ───────────────────────────────────────────────────────────────────

pageextension 61565 "PS Item List" extends "Item List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61574 "PS Item Card" extends "Item Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61605 "PS Item Ledg Entries" extends "Item Ledger Entries"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Journals ────────────────────────────────────────────────────────────────

pageextension 61593 "PS Item Journal" extends "Item Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61594 "PS Phys Inventory Jnl" extends "Phys. Inventory Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Transfers ───────────────────────────────────────────────────────────────

pageextension 61595 "PS Transfer Orders" extends "Transfer Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61631 "PS Transfer Order Card" extends "Transfer Order"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Locations ───────────────────────────────────────────────────────────────

pageextension 61596 "PS Location List" extends "Location List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61632 "PS Location Card" extends "Location Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Setup ───────────────────────────────────────────────────────────────────

pageextension 61735 "PS Inventory Posting Setup" extends "Inventory Posting Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61638 "PS Inventory Setup" extends "Inventory Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── Planning ─────────────────────────────────────────────────────────────────

pageextension 61669 "PS Planning Worksheet" extends "Planning Worksheet"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

// ── SKUs & costing ───────────────────────────────────────────────────────────

pageextension 61744 "PS Stockkeeping Unit List" extends "Stockkeeping Unit List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61745 "PS Item Charges" extends "Item Charges"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61746 "PS Item Tracking Lines" extends "Item Tracking Lines"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61747 "PS Item Substitutions" extends "Item Substitutions"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61749 "PS Units of Measure" extends "Units of Measure"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}
