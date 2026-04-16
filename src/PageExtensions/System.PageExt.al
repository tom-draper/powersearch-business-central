namespace PowerSearch.BusinessCentral;

using System.Security.User;

pageextension 61610 "PS User Setup" extends "User Setup"
{ layout { addfirst(factboxes) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
