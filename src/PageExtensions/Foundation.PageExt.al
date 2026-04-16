namespace PowerSearch.BusinessCentral;

using Microsoft.Foundation.Company;

pageextension 61607 "PS Company Information" extends "Company Information"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
