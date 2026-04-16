namespace PowerSearch.BusinessCentral;

using Microsoft.Assembly.Document;
using Microsoft.Assembly.History;
using Microsoft.Assembly.Setup;

pageextension 61686 "PS Assembly Setup" extends "Assembly Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61687 "PS Assembly Orders" extends "Assembly Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61688 "PS Assembly Order" extends "Assembly Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61689 "PS Assembly Quotes" extends "Assembly Quotes"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61690 "PS Blanket Assembly Orders" extends "Blanket Assembly Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61691 "PS Posted Assembly Orders" extends "Posted Assembly Orders"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61692 "PS Posted Assembly Order" extends "Posted Assembly Order"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
