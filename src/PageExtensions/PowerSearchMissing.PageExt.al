namespace PowerSearch.BusinessCentral;

using Microsoft.Bank.Statement;
using Microsoft.CashFlow.Setup;
using Microsoft.EServices.EDocument;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.FixedAssets.Setup;
using Microsoft.Inventory.Item;
using Microsoft.Sales.FinanceCharge;
using System.Email;
using System.IO;
using System.Automation;
using System.Threading;

pageextension 61900 "PS Approval User Setup" extends "Approval User Setup"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61901 "PS Bank Account Statement" extends "Bank Account Statement"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61902 "PS Cash Flow Setup" extends "Cash Flow Setup"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61903 "PS Cash Flow Manual Revenues" extends "Cash Flow Manual Revenues"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61904 "PS Cash Flow Manual Expenses" extends "Cash Flow Manual Expenses"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61905 "PS Config Packages" extends "Config. Packages"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61906 "PS Config Questionnaire" extends "Config. Questionnaire"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61907 "PS Config Worksheet" extends "Config. Worksheet"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61908 "PS Data Exch Def List" extends "Data Exch Def List"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61909 "PS Data Exch Mapping Card" extends "Data Exch Mapping Card"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61910 "PS Doc. Exch. Service Setup" extends "Doc. Exch. Service Setup"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61911 "PS Email Outbox" extends "Email Outbox"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61913 "PS Finance Charge Terms" extends "Finance Charge Terms"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61914 "PS Fixed Asset Setup" extends "Fixed Asset Setup"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61915 "PS Gen. Bus. Posting Groups" extends "Gen. Business Posting Groups"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61916 "PS Gen. Product Posting Groups" extends "Gen. Product Posting Groups"
{
    layout
    {
        addlast(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61917 "PS Incoming Documents" extends "Incoming Documents"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61918 "PS Inventory Posting Groups" extends "Inventory Posting Groups"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61919 "PS Job Queue Entries" extends "Job Queue Entries"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

pageextension 61920 "PS Job Queue Log Entries" extends "Job Queue Log Entries"
{
    layout
    {
        addfirst(content)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}
