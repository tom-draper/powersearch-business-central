namespace PowerSearch.BusinessCentral;

using Microsoft.Finance.RoleCenters;
using Microsoft.RoleCenters;
using Microsoft.Sales.RoleCenters;
using Microsoft.Warehouse.RoleCenters;
using Microsoft.Projects.RoleCenters;

// Embeds the PowerSearch part (and its JavaScript addin) into common role centers.
// The part is 1×1 px — all UI is the JS overlay injected into the BC shell.
// Add further role center extensions here if your users have custom ones.

pageextension 61556 "PS Business Mgr RC" extends "Business Manager Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61557 "PS Team Member RC" extends "Team Member Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61558 "PS Order Processor RC" extends "Order Processor Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61559 "PS Accountant RC" extends "Accountant Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61560 "PS Sales Manager RC" extends "Sales Manager Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61561 "PS Warehouse RC" extends "Whse. WMS Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61562 "PS Project Manager RC" extends "Project Manager Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}
