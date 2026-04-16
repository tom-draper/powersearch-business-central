namespace PowerSearch.BusinessCentral;

using Microsoft.CRM.Contact;

pageextension 61566 "PS Contact List" extends "Contact List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61572 "PS Contact Card" extends "Contact Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
