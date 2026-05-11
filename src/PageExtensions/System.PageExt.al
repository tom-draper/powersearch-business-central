namespace PowerSearch.BusinessCentral;

using System.Security.User;

pageextension 61610 "PS User Setup" extends "User Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61611 "PS Data Administration" extends "Data Administration"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61612 "PS Checklist Administration" extends "Checklist Administration"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61613 "PS Company Hub" extends "Company Hub"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61614 "PS Company Sizes" extends "Company Sizes"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61615 "PS Intercompany Setup" extends "Intercompany Setup"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61616 "PS Finance Charge Memos" extends "Finance Charge Memos"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61617 "PS Latest Error" extends "Latest Error"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}

pageextension 61618 "PS Test Tool" extends "Test Tool"
{
    layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } }
}
