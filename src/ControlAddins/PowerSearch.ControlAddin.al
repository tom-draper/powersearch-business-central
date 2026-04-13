namespace PowerSearch.BusinessCentral;

controladdin PowerSearch
{
    // The addin iframe is collapsed to 0×0 px and takes no space in the layout.
    // The real UI is injected as a fixed overlay into window.parent.document by the JavaScript.
    RequestedHeight = 0;
    RequestedWidth = 0;
    MinimumHeight = 0;
    MinimumWidth = 0;
    MaximumHeight = 0;
    MaximumWidth = 0;
    VerticalShrink = true;
    HorizontalShrink = true;

    Scripts = 'src/js/powerSearch.js';

    // ── Events  (JavaScript → AL) ───────────────────────────────────────────
    /// Fired once the addin DOM is ready.
    event ControlReady();

    /// Fired when the user types a search query (debounced 250 ms).
    event OnSearch(Query: Text);

    /// Fired when the user picks a result.
    /// RecordType: 'Customer' | 'Vendor' | 'Item' | 'Contact' |
    ///             'SalesOrder' | 'PurchaseOrder' | 'SalesInvoice' | 'PurchaseInvoice' |
    ///             'GLAccount' | 'BankAccount' | 'Job'
    event OnNavigate(RecordType: Text; RecordId: Text);

    // ── Procedures  (AL → JavaScript) ──────────────────────────────────────
    /// Push search results JSON to the UI.
    procedure SetSearchResults(ResultsJson: Text);

    /// Push the user's recent search history (JSON array of strings) to the UI.
    /// Called once on ControlReady so the overlay can show recents before the first query.
    procedure SetRecentSearches(RecentJson: Text);

    /// Programmatically open the search overlay.
    procedure ShowSearch();

    /// Programmatically close the search overlay.
    procedure HideSearch();
}
