namespace PowerSearch.BusinessCentral;

codeunit 50102 "PowerSearch Recent Searches"
{
    Access = Internal;

    var
        StorageKeyTok: Label 'PowerSearch_Recent', Locked = true;
        MaxRecentCount: Integer;

    /// Returns a JSON array (text) of the user's most recent queries, newest first.
    procedure GetRecentSearches(): Text
    var
        StoredJson: Text;
    begin
        MaxRecentCount := 8;
        if IsolatedStorage.Contains(StorageKeyTok, DataScope::User) then begin
            IsolatedStorage.Get(StorageKeyTok, DataScope::User, StoredJson);
            exit(StoredJson);
        end;
        exit('[]');
    end;

    /// Prepends Query to the stored list, removing any existing case-insensitive duplicate,
    /// and caps the list at 8 entries.
    procedure AddRecentSearch(Query: Text)
    var
        ExistingArray: JsonArray;
        DeduplicatedArray: JsonArray;
        ResultArray: JsonArray;
        Token: JsonToken;
        StoredJson: Text;
        ResultJson: Text;
        QueryLower: Text;
        i: Integer;
    begin
        if Query.Trim() = '' then
            exit;

        QueryLower := LowerCase(Query);

        if IsolatedStorage.Contains(StorageKeyTok, DataScope::User) then begin
            IsolatedStorage.Get(StorageKeyTok, DataScope::User, StoredJson);
            if not ExistingArray.ReadFrom(StoredJson) then
                Clear(ExistingArray);
        end;

        // Rebuild without case-insensitive duplicate of the new query
        for i := 0 to ExistingArray.Count() - 1 do begin
            ExistingArray.Get(i, Token);
            if LowerCase(Token.AsValue().AsText()) <> QueryLower then
                DeduplicatedArray.Add(Token.AsValue().AsText());
        end;

        // Prepend new query, then append the deduplicated tail (cap at 8 total)
        ResultArray.Add(Query);
        for i := 0 to DeduplicatedArray.Count() - 1 do begin
            if ResultArray.Count() >= 8 then
                break;
            DeduplicatedArray.Get(i, Token);
            ResultArray.Add(Token.AsValue().AsText());
        end;

        ResultArray.WriteTo(ResultJson);
        IsolatedStorage.Set(StorageKeyTok, ResultJson, DataScope::User);
    end;
}
