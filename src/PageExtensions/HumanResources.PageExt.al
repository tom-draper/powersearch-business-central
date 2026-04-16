namespace PowerSearch.BusinessCentral;

using Microsoft.HumanResources.Employee;
using Microsoft.HumanResources.Setup;

pageextension 61611 "PS Employee List" extends "Employee List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61628 "PS Employee Card" extends "Employee Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61639 "PS Human Resources Setup" extends "Human Resources Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
