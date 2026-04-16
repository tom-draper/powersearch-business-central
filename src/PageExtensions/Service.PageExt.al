namespace PowerSearch.BusinessCentral;

using Microsoft.Service.Item;
using Microsoft.Service.Contract;
using Microsoft.Service.Document;
using Microsoft.Service.Setup;
using Microsoft.Service.History;

pageextension 61671 "PS Service Setup" extends "Service Mgt. Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61672 "PS Service Orders" extends "Service Orders"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61673 "PS Service Order" extends "Service Order"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61674 "PS Service Quotes" extends "Service Quotes"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61675 "PS Service Quote" extends "Service Quote"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61676 "PS Service Item List" extends "Service Item List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61677 "PS Service Item Card" extends "Service Item Card"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61678 "PS Service Contract List" extends "Service Contract List"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61679 "PS Service Contract" extends "Service Contract"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61680 "PS Service Invoices" extends "Service Invoices"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61681 "PS Service Invoice" extends "Service Invoice"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61682 "PS Service Credit Memos" extends "Service Credit Memos"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61683 "PS Posted Service Invoices" extends "Posted Service Invoices"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61684 "PS Posted Service Credit Memos" extends "Posted Service Credit Memos"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }

pageextension 61685 "PS Posted Service Shipments" extends "Posted Service Shipments"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
