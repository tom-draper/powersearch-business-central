namespace PowerSearch.BusinessCentral;

using Microsoft.FixedAssets.FixedAsset;

pageextension 61601 "PS Fixed Asset List" extends "Fixed Asset List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61627 "PS Fixed Asset Card" extends "Fixed Asset Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
