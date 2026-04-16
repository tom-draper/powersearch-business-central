namespace PowerSearch.BusinessCentral;

using Microsoft.CRM.Contact;
using Microsoft.CRM.Opportunity;
using Microsoft.CRM.Campaign;
using Microsoft.CRM.Task;
using Microsoft.CRM.Setup;
using Microsoft.CRM.Team;
using Microsoft.CRM.Segment;
using Microsoft.CRM.Interaction;

pageextension 61566 "PS Contact List" extends "Contact List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61572 "PS Contact Card" extends "Contact Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61701 "PS Opportunity List" extends "Opportunity List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61702 "PS Opportunity Card" extends "Opportunity Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61703 "PS Campaign List" extends "Campaign List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61704 "PS Campaign Card" extends "Campaign Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61705 "PS Task List" extends "Task List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61706 "PS Salesperson/Purchaser List" extends "Salespersons/Purchasers"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61707 "PS Segment List" extends "Segment List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61708 "PS Interaction Log Entries" extends "Interaction Log Entries"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61709 "PS Marketing Setup" extends "Marketing Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
