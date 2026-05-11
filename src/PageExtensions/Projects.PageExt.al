namespace PowerSearch.BusinessCentral;

using Microsoft.Projects.Project.Job;
using Microsoft.Projects.Project.Journal;
using Microsoft.Projects.Project.Ledger;
using Microsoft.Projects.Project.Planning;
using Microsoft.Projects.Project.Setup;
using Microsoft.Projects.Resources.Resource;
using Microsoft.Projects.Resources.Ledger;
using Microsoft.Projects.Resources.Setup;
using Microsoft.Projects.TimeSheet;

pageextension 61582 "PS Job List" extends "Job List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61629 "PS Job Card" extends "Job Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61710 "PS Job Journal" extends "Job Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61711 "PS Job Ledger Entries" extends "Job Ledger Entries"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61712 "PS Job Planning Lines" extends "Job Planning Lines"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61713 "PS Jobs Setup" extends "Jobs Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61714 "PS Resource List" extends "Resource List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61715 "PS Resource Card" extends "Resource Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61716 "PS Resource Ledger Entries" extends "Resource Ledger Entries"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61717 "PS Resources Setup" extends "Resources Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61718 "PS Time Sheet List" extends "Time Sheet List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61719 "PS Manager Time Sheet List" extends "Manager Time Sheet List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }


pageextension 61720 "PS Job Queue Categories" extends "Job Queue Categories"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61721 "PS Job Responsibilities" extends "Job Responsibilities"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}
