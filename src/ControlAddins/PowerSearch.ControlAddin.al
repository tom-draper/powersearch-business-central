namespace PowerSearch.BusinessCentral;

controladdin PowerSearch
{
    // The addin iframe is 1×1 px — invisible in practice but large enough that
    // BC creates the iframe and runs the script even inside a FactBox area.
    // Setting any dimension to 0 causes BC to skip iframe creation entirely.
    // The real UI is injected as a fixed overlay into window.parent.document by the JavaScript.
    RequestedHeight = 1;
    RequestedWidth = 1;
    MinimumHeight = 1;
    MinimumWidth = 1;
    MaximumHeight = 1;
    MaximumWidth = 1;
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

    /// Fired by JS after init to load recent searches in the background.
    /// Decoupled from ControlReady so BC can dismiss the loading spinner
    /// immediately without waiting for the IsolatedStorage read.
    event OnRequestRecentSearches();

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

    /// Update the text in the search input box.
    procedure SetSearchQuery(Query: Text);
}
