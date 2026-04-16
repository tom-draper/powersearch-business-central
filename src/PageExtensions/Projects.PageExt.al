namespace PowerSearch.BusinessCentral;

using Microsoft.Projects.Project.Job;

pageextension 61582 "PS Job List" extends "Job List"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61629 "PS Job Card" extends "Job Card"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
