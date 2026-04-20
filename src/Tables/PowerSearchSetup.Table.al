namespace PowerSearch.BusinessCentral;

table 61581 "PowerSearch Setup"
{
    Caption = 'PowerSearch Setup';
    DataClassification = CustomerContent;
    Access = Public;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
        }
        field(10; "Max Results Per Type"; Integer)
        {
            Caption = 'Max Results Per Type';
            InitValue = 5;
            MinValue = 1;
            MaxValue = 25;
            ToolTip = 'Maximum number of results to return per entity type (1–25). Default is 5.';
        }
        field(20; "Search Customers"; Boolean)
        {
            Caption = 'Search Customers';
            InitValue = true;
        }
        field(21; "Search Vendors"; Boolean)
        {
            Caption = 'Search Vendors';
            InitValue = true;
        }
        field(22; "Search Items"; Boolean)
        {
            Caption = 'Search Items';
            InitValue = true;
        }
        field(23; "Search Sales Orders"; Boolean)
        {
            Caption = 'Search Sales Orders';
            InitValue = true;
        }
        field(24; "Search Purchase Orders"; Boolean)
        {
            Caption = 'Search Purchase Orders';
            InitValue = true;
        }
        field(25; "Search G/L Accounts"; Boolean)
        {
            Caption = 'Search G/L Accounts';
            InitValue = true;
        }
        field(26; "Search Contacts"; Boolean)
        {
            Caption = 'Search Contacts';
            InitValue = true;
        }
        field(27; "Search Sales Invoices"; Boolean)
        {
            Caption = 'Search Sales Invoices';
            InitValue = true;
        }
        field(28; "Search Purchase Invoices"; Boolean)
        {
            Caption = 'Search Purchase Invoices';
            InitValue = true;
        }
        field(29; "Search Bank Accounts"; Boolean)
        {
            Caption = 'Search Bank Accounts';
            InitValue = true;
        }
        field(30; "Search Jobs"; Boolean)
        {
            Caption = 'Search Projects / Jobs';
            InitValue = true;
        }
        field(31; "Search Navigation"; Boolean)
        {
            Caption = 'Search Pages / Navigation';
            InitValue = true;
        }
        field(32; "Search Employees"; Boolean)
        {
            Caption = 'Search Employees';
            InitValue = true;
        }
        field(33; "Search Fixed Assets"; Boolean)
        {
            Caption = 'Search Fixed Assets';
            InitValue = true;
        }
        field(34; "Search Resources"; Boolean)
        {
            Caption = 'Search Resources';
            InitValue = true;
        }
        field(35; "Search Reports"; Boolean)
        {
            Caption = 'Search Reports';
            InitValue = true;
        }
        field(36; "Search Posted Sales Cr. Memos"; Boolean)
        {
            Caption = 'Search Posted Sales Cr. Memos';
            InitValue = true;
        }
        field(37; "Search Posted Sales Shipments"; Boolean)
        {
            Caption = 'Search Posted Sales Shipments';
            InitValue = true;
        }
        field(38; "Search Posted Purch. Receipts"; Boolean)
        {
            Caption = 'Search Posted Purch. Receipts';
            InitValue = true;
        }
        field(39; "Search Posted Purch. Cr. Memos"; Boolean)
        {
            Caption = 'Search Posted Purch. Cr. Memos';
            InitValue = true;
        }
        field(40; "Search Transfer Orders"; Boolean)
        {
            Caption = 'Search Transfer Orders';
            InitValue = true;
        }
    }

    keys
    {
        key(PK; "Primary Key") { Clustered = true; }
    }

    trigger OnInsert()
    var
        SessionState: Codeunit "PowerSearch Session State";
    begin
        SessionState.ClearSetupCache();
    end;

    trigger OnModify()
    var
        SessionState: Codeunit "PowerSearch Session State";
    begin
        SessionState.ClearSetupCache();
    end;

    /// Returns the singleton setup record. Creates it with defaults if absent.
    procedure GetOrCreate(): Record "PowerSearch Setup"
    var
        Setup: Record "PowerSearch Setup";
    begin
        if not Setup.Get('') then begin
            Setup.Init();
            Setup."Primary Key" := '';
            Setup."Max Results Per Type" := 5;
            Setup."Search Customers" := true;
            Setup."Search Vendors" := true;
            Setup."Search Items" := true;
            Setup."Search Sales Orders" := true;
            Setup."Search Purchase Orders" := true;
            Setup."Search G/L Accounts" := true;
            Setup."Search Contacts" := true;
            Setup."Search Sales Invoices" := true;
            Setup."Search Purchase Invoices" := true;
            Setup."Search Bank Accounts" := true;
            Setup."Search Jobs" := true;
            Setup."Search Navigation" := true;
            Setup."Search Employees" := true;
            Setup."Search Fixed Assets" := true;
            Setup."Search Resources" := true;
            Setup."Search Reports" := true;
            Setup."Search Posted Sales Cr. Memos" := true;
            Setup."Search Posted Sales Shipments" := true;
            Setup."Search Posted Purch. Receipts" := true;
            Setup."Search Posted Purch. Cr. Memos" := true;
            Setup."Search Transfer Orders" := true;
            Setup.Insert();
        end;
        exit(Setup);
    end;
}
