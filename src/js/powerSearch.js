/**
 * PowerSearch for Business Central
 * Injects a global / -triggered search overlay into the BC web client.
 *
 * Features:
 *  - Dark mode via CSS custom properties + prefers-color-scheme
 *  - Recent searches (pushed from AL via SetRecentSearches)
 *  - 8-second search timeout with error feedback
 *  - Score-based result ranking within each group
 *  - 11 entity types: Customer, Vendor, Item, Contact, SalesOrder,
 *    PurchaseOrder, SalesInvoice, PurchaseInvoice, GLAccount, BankAccount, Job
 */
(function () {
    'use strict';

    // ── State ──────────────────────────────────────────────────────────────
    var isVisible = false;
    var selectedIndex = -1;
    var results = [];
    var recentSearches = [];
    var debounceTimer = null;
    var searchTimeoutTimer = null;
    // The query string sent to AL in the most recent OnSearch call.
    // Used by SetSearchResults to cache results against the correct key and to
    // discard responses that arrived after the user cleared the input.
    var inflightQuery = null;

    // Client-side query cache — keyed by trimmed query string, capped at 10 entries.
    // Stored on parentWin.__ps.cache so it survives addin re-initialisation on
    // page navigation (the new addin instance inherits the same populated cache).
    var CACHE_MAX = 10;

    // Escape the addin iframe and operate in the BC shell document.
    var parentDoc;
    var parentWin;
    try {
        parentDoc = window.parent.document;
        parentWin = window.parent;
    } catch (e) {
        parentDoc = document;
        parentWin = window;
    }

    var overlay, searchInput, resultsContainer, statusEl;

    // ── Bootstrap ──────────────────────────────────────────────────────────
    function init() {
        // Always (re-)register this addin instance as the active AL bridge.
        // When the user navigates to a new page a fresh addin loads and takes
        // ownership, so InvokeExtensibilityMethod is always called from the
        // currently active AL page context.
        if (!parentWin.__ps) parentWin.__ps = {};
        parentWin.__ps.invoke = function (method, args) {
            Microsoft.Dynamics.NAV.InvokeExtensibilityMethod(method, args);
        };
        // Ensure cache map exists (may already be populated from prior page).
        if (!parentWin.__ps.cache) parentWin.__ps.cache = { keys: [], map: {} };

        if (parentDoc.getElementById('ps-overlay')) {
            // Overlay already in the shell DOM from an earlier addin instance.
            // Fire ControlReady so AL pushes fresh recent searches to this instance.
            Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('ControlReady', []);
            return;
        }

        injectStyles();
        injectHTML();
        bindEvents();

        Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('ControlReady', []);
    }

    // ── Styles ─────────────────────────────────────────────────────────────
    function injectStyles() {
        var style = parentDoc.createElement('style');
        style.id = 'ps-styles';
        style.textContent = [
            /* overlay / backdrop */
            '#ps-overlay{position:fixed;inset:0;z-index:2147483647;display:flex;',
            'align-items:flex-start;justify-content:center;padding-top:10vh;',
            'box-sizing:border-box;pointer-events:none;opacity:0;',
            'transition:opacity .15s ease;}',

            '#ps-overlay.ps-visible{pointer-events:all;opacity:1;}',

            '#ps-backdrop{position:absolute;inset:0;background:rgba(10,10,20,.55);',
            'backdrop-filter:blur(6px);-webkit-backdrop-filter:blur(6px);}',

            /* modal */
            '#ps-modal{position:relative;width:100%;max-width:660px;margin:0 16px;',
            'background:#ffffff;border-radius:14px;',
            'box-shadow:0 32px 64px rgba(0,0,0,.28),0 0 0 1px rgba(0,0,0,.06);',
            'overflow:hidden;',
            'transform:translateY(-12px) scale(.97);',
            'transition:transform .18s cubic-bezier(.22,1,.36,1);}',

            '#ps-overlay.ps-visible #ps-modal{transform:translateY(0) scale(1);}',

            /* search bar */
            '#ps-search-bar{display:flex;align-items:center;gap:12px;',
            'padding:14px 18px;border-bottom:1px solid #eee;}',

            '#ps-search-icon{flex-shrink:0;color:#9ca3af;display:flex;}',

            '#ps-input{flex:1;border:none;outline:none;font-size:17px;',
            'color:#111;background:transparent;caret-color:#2563eb;}',

            '#ps-input::placeholder{color:#aaa;}',

            '#ps-kbd{flex-shrink:0;font-size:11px;color:#9ca3af;',
            'background:#f3f4f6;border:1px solid #e5e7eb;border-radius:5px;',
            'padding:2px 6px;font-family:monospace;}',

            /* results */
            '#ps-results{max-height:460px;overflow-y:auto;}',

            '.ps-empty,.ps-loading,.ps-hint,.ps-error-msg{display:flex;align-items:center;',
            'justify-content:center;gap:8px;padding:28px 18px;font-size:14px;}',

            '.ps-empty,.ps-loading,.ps-hint{color:#9ca3af;}',
            '.ps-error-msg{color:#dc2626;}',

            /* spinner */
            '.ps-spinner{width:16px;height:16px;border:2px solid #e5e7eb;',
            'border-top-color:#2563eb;border-radius:50%;',
            'animation:ps-spin .6s linear infinite;}',

            '@keyframes ps-spin{to{transform:rotate(360deg)}}',

            /* group */
            '.ps-group-header{padding:10px 18px 4px;font-size:11px;font-weight:600;',
            'letter-spacing:.06em;text-transform:uppercase;color:#6b7280;}',

            /* result / recent item */
            '.ps-result,.ps-recent-item{display:flex;align-items:center;gap:12px;',
            'padding:10px 18px;cursor:pointer;transition:background .08s;}',

            '.ps-result:hover,.ps-result.ps-selected,',
            '.ps-recent-item:hover,.ps-recent-item.ps-selected{background:#f0f4ff;}',

            '.ps-result-icon{width:34px;height:34px;border-radius:8px;',
            'display:flex;align-items:center;justify-content:center;',
            'font-size:16px;flex-shrink:0;}',

            '.ps-icon-customer{background:#dbeafe;}',
            '.ps-icon-vendor{background:#fef3c7;}',
            '.ps-icon-item{background:#d1fae5;}',
            '.ps-icon-contact{background:#fce7f3;}',
            '.ps-icon-salesorder{background:#ede9fe;}',
            '.ps-icon-purchaseorder{background:#ffe4e6;}',
            '.ps-icon-salesinvoice{background:#dcfce7;}',
            '.ps-icon-purchaseinvoice{background:#fff7ed;}',
            '.ps-icon-glaccount{background:#f3f4f6;}',
            '.ps-icon-bankaccount{background:#e0e7ff;}',
            '.ps-icon-job{background:#ecfdf5;}',
            '.ps-icon-navigation{background:#ede9fe;}',
            '.ps-icon-recent{background:#f3f4f6;color:#6b7280;}',

            '.ps-result-body{flex:1;min-width:0;}',

            '.ps-result-title{font-size:14px;font-weight:500;color:#111;',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}',

            '.ps-result-sub{font-size:12px;color:#6b7280;',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}',

            /* badges */
            '.ps-badge{flex-shrink:0;font-size:10px;font-weight:600;',
            'letter-spacing:.04em;text-transform:uppercase;',
            'padding:2px 7px;border-radius:99px;}',

            '.ps-badge-navigation{background:#ede9fe;color:#4338ca;}',
            '.ps-badge-customer{background:#dbeafe;color:#1d4ed8;}',
            '.ps-badge-vendor{background:#fef3c7;color:#92400e;}',
            '.ps-badge-item{background:#d1fae5;color:#065f46;}',
            '.ps-badge-contact{background:#fce7f3;color:#be185d;}',
            '.ps-badge-salesorder{background:#ede9fe;color:#6d28d9;}',
            '.ps-badge-purchaseorder{background:#ffe4e6;color:#be123c;}',
            '.ps-badge-salesinvoice{background:#dcfce7;color:#15803d;}',
            '.ps-badge-purchaseinvoice{background:#fff7ed;color:#c2410c;}',
            '.ps-badge-glaccount{background:#f3f4f6;color:#374151;}',
            '.ps-badge-bankaccount{background:#e0e7ff;color:#3730a3;}',
            '.ps-badge-job{background:#ecfdf5;color:#166534;}',

            /* footer */
            '#ps-footer{display:flex;align-items:center;gap:16px;',
            'padding:8px 18px;border-top:1px solid #f3f4f6;',
            'background:#fafafa;font-size:11px;color:#9ca3af;}',

            '#ps-footer kbd{background:#f3f4f6;border:1px solid #e5e7eb;',
            'border-radius:4px;padding:1px 5px;font-size:10px;',
            'font-family:monospace;color:#374151;}',

            '.ps-footer-spacer{flex:1;}',

            '#ps-status{font-size:11px;color:#9ca3af;}',
        ].join('');
        parentDoc.head.appendChild(style);
    }

    // ── HTML ───────────────────────────────────────────────────────────────
    function injectHTML() {
        overlay = parentDoc.createElement('div');
        overlay.id = 'ps-overlay';
        overlay.innerHTML =
            '<div id="ps-backdrop"></div>' +
            '<div id="ps-modal">' +
            '  <div id="ps-search-bar">' +
            '    <div id="ps-search-icon">' + iconSearch() + '</div>' +
            '    <input id="ps-input" type="text" autocomplete="off"' +
            '           autocorrect="off" spellcheck="false"' +
            '           placeholder="Search customers, items, orders\u2026" />' +
            '    <span id="ps-kbd">ESC</span>' +
            '  </div>' +
            '  <div id="ps-results">' +
            '    <div class="ps-hint">' + iconSearch() + ' Press <strong>&nbsp;/&nbsp;</strong> or <strong>&nbsp;Ctrl+/&nbsp;</strong> anywhere to search</div>' +
            '  </div>' +
            '  <div id="ps-footer">' +
            '    <kbd>/</kbd> or <kbd>Ctrl+/</kbd> open' +
            '    &nbsp;&nbsp;<kbd>\u2191</kbd><kbd>\u2193</kbd> navigate' +
            '    &nbsp;&nbsp;<kbd>\u21b5</kbd> select' +
            '    &nbsp;&nbsp;<kbd>ESC</kbd> close' +
            '    <span class="ps-footer-spacer"></span>' +
            '    <span id="ps-status"></span>' +
            '  </div>' +
            '</div>';

        parentDoc.body.appendChild(overlay);

        searchInput      = parentDoc.getElementById('ps-input');
        resultsContainer = parentDoc.getElementById('ps-results');
        statusEl         = parentDoc.getElementById('ps-status');
    }

    // ── Events ─────────────────────────────────────────────────────────────
    function bindEvents() {
        parentWin.addEventListener('keydown', onGlobalKey, true);
        window.addEventListener('keydown', onGlobalKey, true);

        searchInput.addEventListener('input', onInput);
        searchInput.addEventListener('keydown', onInputNav);

        parentDoc.getElementById('ps-backdrop').addEventListener('click', hide);
    }

    function onGlobalKey(e) {
        if (e.key === 'Escape' && isVisible) {
            e.stopPropagation();
            e.preventDefault();
            hide();
            return;
        }
        // Ctrl+/ opens from anywhere — including when an input has focus.
        if (e.key === '/' && e.ctrlKey && !isVisible) {
            e.stopPropagation();
            e.preventDefault();
            show();
            return;
        }
        // Bare / opens only when focus is not in an editable element.
        if (e.key === '/' && !e.ctrlKey && !isVisible && !isEditable(e.target)) {
            e.stopPropagation();
            e.preventDefault();
            show();
        }
    }

    function isEditable(el) {
        if (!el) return false;
        var tag = (el.tagName || '').toLowerCase();
        if (tag === 'input' || tag === 'textarea' || tag === 'select') return true;
        if (el.isContentEditable) return true;
        if (el.getAttribute && el.getAttribute('role') === 'textbox') return true;
        return false;
    }

    function onInput() {
        clearTimeout(debounceTimer);
        clearTimeout(searchTimeoutTimer);

        var q = searchInput.value.trim();

        if (q.length === 0) {
            setStatus('');
            renderEmpty();
            return;
        }
        if (q.length < 2) {
            setStatus('');
            resultsContainer.innerHTML = '<div class="ps-hint">Type at least 2 characters\u2026</div>';
            return;
        }

        // Serve from cache if this exact query was seen before.
        var cache = parentWin.__ps && parentWin.__ps.cache;
        if (cache && Object.prototype.hasOwnProperty.call(cache.map, q)) {
            renderResults(cache.map[q]);
            return;
        }

        showLoading();

        debounceTimer = setTimeout(function () {
            inflightQuery = q;
            parentWin.__ps.invoke('OnSearch', [q]);

            // If AL doesn't respond within 8 seconds, show an error.
            searchTimeoutTimer = setTimeout(function () {
                inflightQuery = null;
                resultsContainer.innerHTML =
                    '<div class="ps-error-msg">' + iconError() +
                    ' Search timed out. Please try again.</div>';
                setStatus('');
            }, 8000);
        }, 250);
    }

    function onInputNav(e) {
        if (e.key === 'ArrowDown')  { e.preventDefault(); moveSelection(1); }
        if (e.key === 'ArrowUp')    { e.preventDefault(); moveSelection(-1); }
        if (e.key === 'Enter')      { e.preventDefault(); activateSelected(); }
    }

    // ── Show / Hide ────────────────────────────────────────────────────────
    function show() {
        if (isVisible) return;
        isVisible = true;
        results = [];
        selectedIndex = -1;
        searchInput.value = '';
        setStatus('');
        renderEmpty();
        overlay.classList.add('ps-visible');
        setTimeout(function () { searchInput.focus(); }, 30);
        // Clear the query cache on each new open — data may have changed since
        // the last session, and the cache is only useful within a single session.
        if (parentWin.__ps && parentWin.__ps.cache) {
            parentWin.__ps.cache = { keys: [], map: {} };
        }
    }

    function hide() {
        if (!isVisible) return;
        isVisible = false;
        clearTimeout(debounceTimer);
        clearTimeout(searchTimeoutTimer);
        inflightQuery = null;
        overlay.classList.remove('ps-visible');
        searchInput.blur();
    }

    function renderEmpty() {
        if (recentSearches.length > 0) {
            renderRecent();
        } else {
            resultsContainer.innerHTML =
                '<div class="ps-hint">' + iconSearch() +
                ' Type to search across your Business Central data</div>';
        }
    }

    // ── Loading / Results ──────────────────────────────────────────────────
    function showLoading() {
        setStatus('');
        resultsContainer.innerHTML =
            '<div class="ps-loading"><div class="ps-spinner"></div>Searching\u2026</div>';
    }

    function renderResults(data) {
        clearTimeout(searchTimeoutTimer);
        results = data;
        selectedIndex = results.length > 0 ? 0 : -1;

        if (results.length === 0) {
            setStatus('No results');
            resultsContainer.innerHTML =
                '<div class="ps-empty">' + iconEmpty() + ' No results found</div>';
            return;
        }

        setStatus(results.length + ' result' + (results.length !== 1 ? 's' : ''));

        var order = [
            'Navigation',
            'Customer', 'Vendor', 'Item', 'Contact',
            'SalesOrder', 'PurchaseOrder', 'SalesInvoice', 'PurchaseInvoice',
            'GLAccount', 'BankAccount', 'Job'
        ];
        var typeLabel = {
            Navigation: 'Go to Page',
            Customer: 'Customers', Vendor: 'Vendors', Item: 'Items', Contact: 'Contacts',
            SalesOrder: 'Sales Orders', PurchaseOrder: 'Purchase Orders',
            SalesInvoice: 'Sales Invoices', PurchaseInvoice: 'Purchase Invoices',
            GLAccount: 'G/L Accounts', BankAccount: 'Bank Accounts', Job: 'Projects / Jobs'
        };

        // Group by type
        var groups = {};
        results.forEach(function (r) {
            if (!groups[r.type]) groups[r.type] = [];
            groups[r.type].push(r);
        });

        // Sort each group by score descending
        order.forEach(function (type) {
            if (groups[type]) {
                groups[type].sort(function (a, b) {
                    return (b.score || 0) - (a.score || 0);
                });
            }
        });

        // Rebuild results array in display order (for keyboard nav)
        results = [];
        order.forEach(function (type) {
            if (groups[type]) {
                groups[type].forEach(function (r) { results.push(r); });
            }
        });
        selectedIndex = results.length > 0 ? 0 : -1;

        var html = '';
        order.forEach(function (type) {
            if (!groups[type]) return;
            var typeKey = type.toLowerCase();
            html += '<div class="ps-group">';
            html += '<div class="ps-group-header">' + (typeLabel[type] || type) + '</div>';
            groups[type].forEach(function (r) {
                var idx = results.indexOf(r);
                html += '<div class="ps-result' + (idx === 0 ? ' ps-selected' : '') +
                        '" data-index="' + idx + '">';
                html += '<div class="ps-result-icon ps-icon-' + typeKey + '">' +
                        typeIcon(type) + '</div>';
                html += '<div class="ps-result-body">';
                html += '<div class="ps-result-title">' + esc(r.title) + '</div>';
                if (r.subtitle) {
                    html += '<div class="ps-result-sub">' + esc(r.subtitle) + '</div>';
                }
                html += '</div>';
                html += '<span class="ps-badge ps-badge-' + typeKey + '">' +
                        (typeLabel[type] || type) + '</span>';
                html += '</div>';
            });
            html += '</div>';
        });

        resultsContainer.innerHTML = html;

        parentDoc.querySelectorAll('#ps-results .ps-result').forEach(function (el) {
            el.addEventListener('click', function () {
                navigate(results[parseInt(el.dataset.index, 10)]);
            });
            el.addEventListener('mouseenter', function () {
                setSelected(parseInt(el.dataset.index, 10));
            });
        });
    }

    // ── Recent searches ────────────────────────────────────────────────────
    function renderRecent() {
        var html = '<div class="ps-group">';
        html += '<div class="ps-group-header">Recent Searches</div>';
        recentSearches.forEach(function (q) {
            html += '<div class="ps-recent-item" data-query="' + esc(q) + '">';
            html += '<div class="ps-result-icon ps-icon-recent">' + iconClock() + '</div>';
            html += '<div class="ps-result-body">';
            html += '<div class="ps-result-title">' + esc(q) + '</div>';
            html += '</div>';
            html += '</div>';
        });
        html += '</div>';
        resultsContainer.innerHTML = html;

        parentDoc.querySelectorAll('#ps-results .ps-recent-item').forEach(function (el) {
            el.addEventListener('click', function () {
                searchInput.value = el.dataset.query;
                onInput();
                searchInput.focus();
            });
        });
    }

    // ── Keyboard navigation ────────────────────────────────────────────────
    function moveSelection(delta) {
        if (results.length === 0) return;
        setSelected((selectedIndex + delta + results.length) % results.length);
    }

    function setSelected(idx) {
        selectedIndex = idx;
        parentDoc.querySelectorAll('#ps-results .ps-result').forEach(function (el) {
            var match = parseInt(el.dataset.index, 10) === idx;
            el.classList.toggle('ps-selected', match);
            if (match) el.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
        });
    }

    function activateSelected() {
        if (selectedIndex >= 0 && selectedIndex < results.length) {
            navigate(results[selectedIndex]);
        }
    }

    function navigate(r) {
        hide();
        parentWin.__ps.invoke('OnNavigate', [r.type, r.id]);
    }

    function setStatus(msg) {
        if (statusEl) statusEl.textContent = msg;
    }

    // ── Icons (inline SVG) ─────────────────────────────────────────────────
    function iconSearch() {
        return '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>';
    }
    function iconEmpty() {
        return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="8" y1="12" x2="16" y2="12"/></svg>';
    }
    function iconError() {
        return '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>';
    }
    function iconClock() {
        return '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>';
    }

    var TYPE_ICONS = {
        Navigation:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#4338ca" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/></svg>',
        Customer:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#1d4ed8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>',
        Vendor:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#92400e" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 7V5a2 2 0 0 0-4 0v2M8 7V5a2 2 0 0 0-4 0v2"/></svg>',
        Item:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#065f46" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73L13 2.27a2 2 0 0 0-2 0L4 6.27A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4.27a2 2 0 0 0 2 0l7-4.27A2 2 0 0 0 21 16z"/></svg>',
        Contact:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#be185d" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>',
        SalesOrder:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#6d28d9" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>',
        PurchaseOrder:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#be123c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/></svg>',
        SalesInvoice:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#15803d" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><polyline points="9 15 11 17 15 13"/></svg>',
        PurchaseInvoice:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#c2410c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="4" width="22" height="16" rx="2"/><line x1="1" y1="10" x2="23" y2="10"/></svg>',
        GLAccount:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#374151" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>',
        BankAccount:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#3730a3" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 9 12 2 21 9"/><rect x="3" y="9" width="18" height="12" rx="0"/><line x1="3" y1="21" x2="21" y2="21"/><line x1="9" y1="21" x2="9" y2="13"/><line x1="15" y1="21" x2="15" y2="13"/></svg>',
        Job:
            '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#166534" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 7V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v2"/><line x1="12" y1="12" x2="12" y2="17"/><line x1="9.5" y1="14.5" x2="14.5" y2="14.5"/></svg>',
    };

    function typeIcon(type) {
        return TYPE_ICONS[type] || TYPE_ICONS.GLAccount;
    }

    // ── Helpers ────────────────────────────────────────────────────────────
    function esc(str) {
        var d = parentDoc.createElement('span');
        d.appendChild(parentDoc.createTextNode(str || ''));
        return d.innerHTML;
    }

    // ── Public API called from AL ──────────────────────────────────────────
    // Names MUST match the `procedure` declarations in PowerSearch.ControlAddin.al

    window.SetSearchResults = function (json) {
        var data;
        try { data = JSON.parse(json); } catch (e) { data = []; }

        // Discard if the response is for a query that's no longer current
        // (user typed more while AL was processing the previous request).
        var currentQ = searchInput ? searchInput.value.trim() : '';
        if (inflightQuery !== null && inflightQuery !== currentQ) {
            inflightQuery = null;
            return;
        }

        // Cache against the query that triggered this AL call (not the current
        // input value, which may have changed during the round-trip).
        var cacheKey = inflightQuery || currentQ;
        inflightQuery = null;

        if (cacheKey.length >= 2) {
            var cache = parentWin.__ps.cache;
            if (!Object.prototype.hasOwnProperty.call(cache.map, cacheKey)) {
                cache.keys.push(cacheKey);
                // Evict oldest entry when over the limit.
                if (cache.keys.length > CACHE_MAX) {
                    delete cache.map[cache.keys.shift()];
                }
            }
            cache.map[cacheKey] = data;
        }

        renderResults(data);
    };

    window.SetRecentSearches = function (json) {
        if (!parentWin.__ps) parentWin.__ps = {};
        try { parentWin.__ps.recentSearches = JSON.parse(json); } catch (e) { parentWin.__ps.recentSearches = []; }
        recentSearches = parentWin.__ps.recentSearches;
        if (isVisible && searchInput && searchInput.value.trim() === '') {
            renderEmpty();
        }
    };

    window.ShowSearch = function () { show(); };
    window.HideSearch = function () { hide(); };

    // ── Init ───────────────────────────────────────────────────────────────
    if (parentDoc.readyState === 'loading') {
        parentDoc.addEventListener('DOMContentLoaded', init);
    } else {
        init();
    }
})();
