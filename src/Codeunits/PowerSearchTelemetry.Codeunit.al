namespace PowerSearch.BusinessCentral;

codeunit 50101 "PowerSearch Telemetry"
{
    Access = Internal;

    var
        CategoryTok: Label 'PowerSearch', Locked = true;

    /// Log that a search was performed and how many results it returned.
    procedure LogSearch(QueryLength: Integer; ResultCount: Integer)
    begin
        Session.LogMessage(
            'PS-0001',
            StrSubstNo(
                'PowerSearch query performed. Query length: %1. Results returned: %2.',
                QueryLength, ResultCount),
            Verbosity::Normal,
            DataClassification::SystemMetadata,
            TelemetryScope::ExtensionPublisher,
            'Category', CategoryTok
        );
    end;

    /// Log that the user navigated to a result of the given type.
    procedure LogNavigate(RecordType: Text)
    begin
        Session.LogMessage(
            'PS-0002',
            StrSubstNo('PowerSearch result selected. Type: %1.', RecordType),
            Verbosity::Normal,
            DataClassification::SystemMetadata,
            TelemetryScope::ExtensionPublisher,
            'Category', CategoryTok
        );
    end;
}
