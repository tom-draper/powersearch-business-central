namespace PowerSearch.BusinessCentral;

using Microsoft.Foundation.Company;

pageextension 61607 "PS Company Information" extends "Company Information"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
