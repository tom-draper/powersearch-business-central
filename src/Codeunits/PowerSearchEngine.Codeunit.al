namespace PowerSearch.BusinessCentral;

using Microsoft.Sales.Customer;
using Microsoft.Purchases.Vendor;
using Microsoft.Inventory.Item;
using Microsoft.Sales.Document;
using Microsoft.Purchases.Document;
using Microsoft.Finance.GeneralLedger.Account;

codeunit 50100 "PowerSearch Engine"
{
    /// Returns a JSON array of search results across common BC entities.
    /// Query must be at least 2 characters; MaxPerType caps hits per entity type.
    procedure Search(Query: Text; MaxPerType: Integer): Text
    var
        ResultArray: JsonArray;
        ResultText: Text;
    begin
        if StrLen(Query) < 2 then
            exit('[]');

        if MaxPerType <= 0 then
            MaxPerType := 5;

        SearchCustomers(Query, MaxPerType, ResultArray);
        SearchVendors(Query, MaxPerType, ResultArray);
        SearchItems(Query, MaxPerType, ResultArray);
        SearchSalesOrders(Query, MaxPerType, ResultArray);
        SearchPurchaseOrders(Query, MaxPerType, ResultArray);
        SearchGLAccounts(Query, MaxPerType, ResultArray);

        ResultArray.WriteTo(ResultText);
        exit(ResultText);
    end;

    local procedure SearchCustomers(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Customer: Record Customer;
        Obj: JsonObject;
        Count: Integer;
    begin
        Customer.FilterGroup(-1); // OR across fields
        Customer.SetFilter("No.", '@*' + Query + '*');
        Customer.SetFilter(Name, '@*' + Query + '*');
        Customer.FilterGroup(0);

        if Customer.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Customer');
                Obj.Add('id', Customer."No.");
                Obj.Add('title', Customer.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Customer.City, Customer."Country/Region Code"));
                Results.Add(Obj);
            until (Customer.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchVendors(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Vendor: Record Vendor;
        Obj: JsonObject;
        Count: Integer;
    begin
        Vendor.FilterGroup(-1);
        Vendor.SetFilter("No.", '@*' + Query + '*');
        Vendor.SetFilter(Name, '@*' + Query + '*');
        Vendor.FilterGroup(0);

        if Vendor.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Vendor');
                Obj.Add('id', Vendor."No.");
                Obj.Add('title', Vendor.Name);
                Obj.Add('subtitle', BuildLocationSubtitle(Vendor.City, Vendor."Country/Region Code"));
                Results.Add(Obj);
            until (Vendor.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchItems(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        Item: Record Item;
        Obj: JsonObject;
        Count: Integer;
    begin
        Item.FilterGroup(-1);
        Item.SetFilter("No.", '@*' + Query + '*');
        Item.SetFilter(Description, '@*' + Query + '*');
        Item.FilterGroup(0);

        if Item.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'Item');
                Obj.Add('id', Item."No.");
                Obj.Add('title', Item.Description);
                Obj.Add('subtitle', Item."No." + ' · ' + Format(Item."Base Unit of Measure"));
                Results.Add(Obj);
            until (Item.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchSalesOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        SalesHeader: Record "Sales Header";
        Obj: JsonObject;
        Count: Integer;
    begin
        SalesHeader.SetRange("Document Type", SalesHeader."Document Type"::Order);
        SalesHeader.FilterGroup(-1);
        SalesHeader.SetFilter("No.", '@*' + Query + '*');
        SalesHeader.SetFilter("Sell-to Customer Name", '@*' + Query + '*');
        SalesHeader.FilterGroup(0);

        if SalesHeader.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'SalesOrder');
                Obj.Add('id', SalesHeader."No.");
                Obj.Add('title', 'SO ' + SalesHeader."No.");
                Obj.Add('subtitle', SalesHeader."Sell-to Customer Name");
                Results.Add(Obj);
            until (SalesHeader.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchPurchaseOrders(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        PurchaseHeader: Record "Purchase Header";
        Obj: JsonObject;
        Count: Integer;
    begin
        PurchaseHeader.SetRange("Document Type", PurchaseHeader."Document Type"::Order);
        PurchaseHeader.FilterGroup(-1);
        PurchaseHeader.SetFilter("No.", '@*' + Query + '*');
        PurchaseHeader.SetFilter("Buy-from Vendor Name", '@*' + Query + '*');
        PurchaseHeader.FilterGroup(0);

        if PurchaseHeader.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'PurchaseOrder');
                Obj.Add('id', PurchaseHeader."No.");
                Obj.Add('title', 'PO ' + PurchaseHeader."No.");
                Obj.Add('subtitle', PurchaseHeader."Buy-from Vendor Name");
                Results.Add(Obj);
            until (PurchaseHeader.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure SearchGLAccounts(Query: Text; MaxResults: Integer; var Results: JsonArray)
    var
        GLAccount: Record "G/L Account";
        Obj: JsonObject;
        Count: Integer;
    begin
        GLAccount.FilterGroup(-1);
        GLAccount.SetFilter("No.", '@*' + Query + '*');
        GLAccount.SetFilter(Name, '@*' + Query + '*');
        GLAccount.FilterGroup(0);

        if GLAccount.FindSet() then
            repeat
                Count += 1;
                Clear(Obj);
                Obj.Add('type', 'GLAccount');
                Obj.Add('id', GLAccount."No.");
                Obj.Add('title', GLAccount.Name);
                Obj.Add('subtitle', GLAccount."No." + ' · ' + Format(GLAccount."Account Type"));
                Results.Add(Obj);
            until (GLAccount.Next() = 0) or (Count >= MaxResults);
    end;

    local procedure BuildLocationSubtitle(City: Text; CountryCode: Text): Text
    begin
        if (City = '') and (CountryCode = '') then
            exit('');
        if City = '' then
            exit(CountryCode);
        if CountryCode = '' then
            exit(City);
        exit(City + ', ' + CountryCode);
    end;
}
