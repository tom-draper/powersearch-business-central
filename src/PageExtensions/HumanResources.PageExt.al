namespace PowerSearch.BusinessCentral;

using Microsoft.HumanResources.Employee;
using Microsoft.HumanResources.Setup;
using Microsoft.HumanResources.Absence;

pageextension 61611 "PS Employee List" extends "Employee List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61628 "PS Employee Card" extends "Employee Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61639 "PS Human Resources Setup" extends "Human Resources Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61720 "PS Causes of Absence" extends "Causes of Absence"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61721 "PS Employee Absences" extends "Employee Absences"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61722 "PS Misc. Article Information" extends "Misc. Article Information"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61723 "PS Confidential Information" extends "Confidential Information"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
