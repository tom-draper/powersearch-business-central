namespace PowerSearch.BusinessCentral;

using Microsoft.Finance.RoleCenters;
using Microsoft.RoleCenters;
using Microsoft.Sales.RoleCenters;
using Microsoft.Warehouse.RoleCenters;
using Microsoft.Projects.RoleCenters;

// Embeds the PowerSearch part (and its JavaScript addin) into common role centers.
// The part is 1×1 px — all UI is the JS overlay injected into the BC shell.
// Add further role center extensions here if your users have custom ones.

pageextension 50100 "PowerSearch Business Mgr RC" extends "Business Manager Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PowerSearch Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 50101 "PowerSearch Team Member RC" extends "Team Member Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PowerSearch Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 50102 "PowerSearch Order Processor RC" extends "Order Processor Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PowerSearch Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 50103 "PowerSearch Accountant RC" extends "Accountant Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PowerSearch Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 50104 "PowerSearch Sales Manager RC" extends "Sales Manager Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PowerSearch Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 50105 "PowerSearch Warehouse RC" extends "Whse. WMS Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PowerSearch Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 50106 "PowerSearch Project Manager RC" extends "Project Manager Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PowerSearch Part")
            {
                ApplicationArea = All;
            }
        }
    }
}
