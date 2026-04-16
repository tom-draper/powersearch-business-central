namespace PowerSearch.BusinessCentral;

using System.Automation;
using System.Email;
using Microsoft.Foundation.Reporting;

pageextension 61749 "PS Approval Entries" extends "Approval Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61750 "PS Workflows" extends "Workflows"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61751 "PS Email Accounts" extends "Email Accounts"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61752 "PS Document Sending Profiles" extends "Document Sending Profiles"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
