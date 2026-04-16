namespace PowerSearch.BusinessCentral;

using Microsoft.Finance.VAT.Setup;
using Microsoft.Finance.VAT.Reporting;
using Microsoft.Finance.VAT.Registration;
using Microsoft.Finance.VAT.Ledger;

pageextension 61693 "PS VAT Posting Setup" extends "VAT Posting Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61694 "PS VAT Statement" extends "VAT Statement"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61695 "PS VAT Report List" extends "VAT Report List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61696 "PS VAT Returns" extends "VAT Return Period List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61697 "PS VAT Entries" extends "VAT Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61698 "PS VAT Business Posting Groups" extends "VAT Business Posting Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61699 "PS VAT Product Posting Groups" extends "VAT Product Posting Groups"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61700 "PS EC Sales List Reports" extends "EC Sales List Reports"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
