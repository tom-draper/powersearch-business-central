namespace PowerSearch.BusinessCentral;

using Microsoft.FixedAssets.FixedAsset;
using Microsoft.FixedAssets.Ledger;
using Microsoft.FixedAssets.Journal;
using Microsoft.FixedAssets.Insurance;
using Microsoft.FixedAssets.Depreciation;

pageextension 61601 "PS Fixed Asset List" extends "Fixed Asset List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61627 "PS Fixed Asset Card" extends "Fixed Asset Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61736 "PS FA Ledger Entries" extends "FA Ledger Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61737 "PS Fixed Asset Journal" extends "Fixed Asset Journal"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61738 "PS Insurance List" extends "Insurance List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61739 "PS Insurance Card" extends "Insurance Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61740 "PS Depreciation Book List" extends "Depreciation Book List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
