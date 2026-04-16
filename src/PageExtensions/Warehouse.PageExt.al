namespace PowerSearch.BusinessCentral;

using Microsoft.Warehouse.Setup;
using Microsoft.Warehouse.Document;
using Microsoft.Warehouse.Activity;
using Microsoft.Warehouse.InternalDocument;
using Microsoft.Warehouse.Structure;
using Microsoft.Warehouse.History;

pageextension 61641 "PS Warehouse Setup" extends "Warehouse Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61642 "PS Warehouse Employees" extends "Warehouse Employees"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61643 "PS Warehouse Receipts" extends "Warehouse Receipts"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61644 "PS Warehouse Receipt" extends "Warehouse Receipt"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61645 "PS Warehouse Shipment List" extends "Warehouse Shipment List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61646 "PS Warehouse Shipment" extends "Warehouse Shipment"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61647 "PS Warehouse Activity List" extends "Warehouse Activity List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61648 "PS Warehouse Put-aways" extends "Warehouse Put-aways"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61649 "PS Warehouse Pick List" extends "Warehouse Picks"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61650 "PS Bin List" extends "Bin List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61651 "PS Zone List" extends "Zone List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61652 "PS Posted Whse. Receipt List" extends "Posted Whse. Receipt List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61653 "PS Posted Whse. Shipment List" extends "Posted Whse. Shipment List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61654 "PS Inventory Movement List" extends "Inventory Movements"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61655 "PS Internal Movement List" extends "Internal Movement List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
