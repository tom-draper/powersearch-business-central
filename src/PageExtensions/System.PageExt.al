namespace PowerSearch.BusinessCentral;

using System.Security.User;

pageextension 61610 "PS User Setup" extends "User Setup"
{ layout { addlast(content) { part(PowerSearchPart; "PS Part") { ApplicationArea = All; } } } }
