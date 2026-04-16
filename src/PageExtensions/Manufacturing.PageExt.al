namespace PowerSearch.BusinessCentral;

using Microsoft.Manufacturing.WorkCenter;
using Microsoft.Manufacturing.MachineCenter;
using Microsoft.Manufacturing.Routing;
using Microsoft.Manufacturing.ProductionBOM;
using Microsoft.Manufacturing.Document;
using Microsoft.Manufacturing.Setup;
using Microsoft.Manufacturing.Capacity;
using Microsoft.Manufacturing.Forecast;
using Microsoft.Manufacturing.Journal;

pageextension 61656 "PS Manufacturing Setup" extends "Manufacturing Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61657 "PS Planned Production Orders" extends "Planned Production Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61658 "PS Firm Planned Prod. Orders" extends "Firm Planned Prod. Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61659 "PS Released Production Orders" extends "Released Production Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61660 "PS Finished Production Orders" extends "Finished Production Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61661 "PS Released Production Order" extends "Released Production Order"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61662 "PS Work Center List" extends "Work Center List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61663 "PS Work Center Card" extends "Work Center Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61664 "PS Machine Center List" extends "Machine Center List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61665 "PS Machine Center Card" extends "Machine Center Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61666 "PS Routing List" extends "Routing List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61667 "PS Production BOM List" extends "Production BOM List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61668 "PS Capacity Ledger Entries" extends "Capacity Ledger Entries"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61670 "PS Demand Forecast" extends "Demand Forecast Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61741 "PS Production Journal" extends "Production Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61742 "PS Output Journal" extends "Output Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61743 "PS Consumption Journal" extends "Consumption Journal"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
