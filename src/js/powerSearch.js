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
        if (parentDoc.getElementById('ps-overlay')) return; // already mounted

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
            // ── Custom properties (light mode) ──
            ':root{',
            '--ps-backdrop:rgba(10,10,20,.55);',
            '--ps-modal-bg:#ffffff;',
            '--ps-modal-shadow:0 32px 64px rgba(0,0,0,.28),0 0 0 1px rgba(0,0,0,.06);',
            '--ps-border:#eeeeee;',
            '--ps-input-color:#111111;',
            '--ps-placeholder:#aaaaaa;',
            '--ps-caret:#2563eb;',
            '--ps-search-icon:#9ca3af;',
            '--ps-kbd-bg:#f3f4f6;',
            '--ps-kbd-border:#e5e7eb;',
            '--ps-kbd-color:#374151;',
            '--ps-group-header:#6b7280;',
            '--ps-result-hover:#f0f4ff;',
            '--ps-title:#111111;',
            '--ps-sub:#6b7280;',
            '--ps-footer-bg:#fafafa;',
            '--ps-footer-border:#f3f4f6;',
            '--ps-status:#9ca3af;',
            '--ps-empty:#9ca3af;',
            '--ps-spinner-border:#e5e7eb;',
            '--ps-spinner-top:#2563eb;',
            '--ps-error:#dc2626;',
            '}',

            // ── Dark mode overrides ──
            '@media(prefers-color-scheme:dark){:root{',
            '--ps-backdrop:rgba(0,0,0,.70);',
            '--ps-modal-bg:#1e1e2e;',
            '--ps-modal-shadow:0 32px 64px rgba(0,0,0,.55),0 0 0 1px rgba(255,255,255,.07);',
            '--ps-border:#333344;',
            '--ps-input-color:#e2e8f0;',
            '--ps-placeholder:#64748b;',
            '--ps-caret:#60a5fa;',
            '--ps-search-icon:#64748b;',
            '--ps-kbd-bg:#2d2d3f;',
            '--ps-kbd-border:#444455;',
            '--ps-kbd-color:#94a3b8;',
            '--ps-group-header:#64748b;',
            '--ps-result-hover:#252537;',
            '--ps-title:#e2e8f0;',
            '--ps-sub:#64748b;',
            '--ps-footer-bg:#181825;',
            '--ps-footer-border:#252537;',
            '--ps-status:#64748b;',
            '--ps-empty:#64748b;',
            '--ps-spinner-border:#333344;',
            '--ps-spinner-top:#60a5fa;',
            '--ps-error:#f87171;',
            '}}',

            // ── Overlay / backdrop ──
            '#ps-overlay{position:fixed;inset:0;z-index:2147483647;display:flex;',
            'align-items:flex-start;justify-content:center;padding-top:10vh;',
            'box-sizing:border-box;pointer-events:none;opacity:0;',
            'transition:opacity .15s ease;}',

            '#ps-overlay.ps-visible{pointer-events:all;opacity:1;}',

            '#ps-backdrop{position:absolute;inset:0;',
            'background:var(--ps-backdrop);',
            'backdrop-filter:blur(6px);-webkit-backdrop-filter:blur(6px);}',

            // ── Modal ──
            '#ps-modal{position:relative;width:100%;max-width:660px;margin:0 16px;',
            'background:var(--ps-modal-bg);border-radius:14px;',
            'box-shadow:var(--ps-modal-shadow);overflow:hidden;',
            'transform:translateY(-12px) scale(.97);',
            'transition:transform .18s cubic-bezier(.22,1,.36,1);}',

            '#ps-overlay.ps-visible #ps-modal{transform:translateY(0) scale(1);}',

            // ── Search bar ──
            '#ps-search-bar{display:flex;align-items:center;gap:12px;',
            'padding:14px 18px;border-bottom:1px solid var(--ps-border);}',

            '#ps-search-icon{flex-shrink:0;color:var(--ps-search-icon);display:flex;}',

            '#ps-input{flex:1;border:none;outline:none;font-size:17px;',
            'color:var(--ps-input-color);background:transparent;',
            'caret-color:var(--ps-caret);}',

            '#ps-input::placeholder{color:var(--ps-placeholder);}',

            '#ps-kbd{flex-shrink:0;font-size:11px;color:var(--ps-kbd-color);',
            'background:var(--ps-kbd-bg);border:1px solid var(--ps-kbd-border);',
            'border-radius:5px;padding:2px 6px;font-family:monospace;}',

            // ── Results container ──
            '#ps-results{max-height:460px;overflow-y:auto;}',

            '.ps-empty,.ps-loading,.ps-hint,.ps-error-msg{display:flex;align-items:center;',
            'justify-content:center;gap:8px;padding:28px 18px;font-size:14px;}',

            '.ps-empty,.ps-hint{color:var(--ps-empty);}',
            '.ps-loading{color:var(--ps-empty);}',
            '.ps-error-msg{color:var(--ps-error);}',

            // ── Spinner ──
            '.ps-spinner{width:16px;height:16px;border:2px solid var(--ps-spinner-border);',
            'border-top-color:var(--ps-spinner-top);border-radius:50%;',
            'animation:ps-spin .6s linear infinite;}',

            '@keyframes ps-spin{to{transform:rotate(360deg)}}',

            // ── Group header ──
            '.ps-group-header{padding:10px 18px 4px;font-size:11px;font-weight:600;',
            'letter-spacing:.06em;text-transform:uppercase;color:var(--ps-group-header);}',

            // ── Result / recent item ──
            '.ps-result,.ps-recent-item{display:flex;align-items:center;gap:12px;',
            'padding:10px 18px;cursor:pointer;transition:background .08s;}',

            '.ps-result:hover,.ps-result.ps-selected,',
            '.ps-recent-item:hover,.ps-recent-item.ps-selected{background:var(--ps-result-hover);}',

            '.ps-result-icon{width:34px;height:34px;border-radius:8px;',
            'display:flex;align-items:center;justify-content:center;',
            'font-size:16px;flex-shrink:0;}',

            // ── Icon backgrounds (light; dark mode dims them) ──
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
            '.ps-icon-recent{background:var(--ps-kbd-bg);color:var(--ps-sub);}',

            // ── Dark mode icon background tints ──
            '@media(prefers-color-scheme:dark){',
            '.ps-icon-customer{background:rgba(219,234,254,.15);}',
            '.ps-icon-vendor{background:rgba(254,243,199,.12);}',
            '.ps-icon-item{background:rgba(209,250,229,.12);}',
            '.ps-icon-contact{background:rgba(252,231,243,.12);}',
            '.ps-icon-salesorder{background:rgba(237,233,254,.12);}',
            '.ps-icon-purchaseorder{background:rgba(255,228,230,.12);}',
            '.ps-icon-salesinvoice{background:rgba(220,252,231,.12);}',
            '.ps-icon-purchaseinvoice{background:rgba(255,247,237,.12);}',
            '.ps-icon-glaccount{background:rgba(243,244,246,.10);}',
            '.ps-icon-bankaccount{background:rgba(224,231,255,.12);}',
            '.ps-icon-job{background:rgba(236,253,245,.10);}',
            '}',

            // ── Result body ──
            '.ps-result-body{flex:1;min-width:0;}',

            '.ps-result-title{font-size:14px;font-weight:500;color:var(--ps-title);',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}',

            '.ps-result-sub{font-size:12px;color:var(--ps-sub);',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}',

            // ── Badges ──
            '.ps-badge{flex-shrink:0;font-size:10px;font-weight:600;',
            'letter-spacing:.04em;text-transform:uppercase;',
            'padding:2px 7px;border-radius:99px;}',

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

            // ── Dark mode badge tints ──
            '@media(prefers-color-scheme:dark){',
            '.ps-badge-customer{background:rgba(219,234,254,.2);color:#93c5fd;}',
            '.ps-badge-vendor{background:rgba(254,243,199,.15);color:#fcd34d;}',
            '.ps-badge-item{background:rgba(209,250,229,.15);color:#6ee7b7;}',
            '.ps-badge-contact{background:rgba(252,231,243,.15);color:#f9a8d4;}',
            '.ps-badge-salesorder{background:rgba(237,233,254,.15);color:#c4b5fd;}',
            '.ps-badge-purchaseorder{background:rgba(255,228,230,.15);color:#fca5a5;}',
            '.ps-badge-salesinvoice{background:rgba(220,252,231,.15);color:#86efac;}',
            '.ps-badge-purchaseinvoice{background:rgba(255,247,237,.15);color:#fdba74;}',
            '.ps-badge-glaccount{background:rgba(243,244,246,.12);color:#9ca3af;}',
            '.ps-badge-bankaccount{background:rgba(224,231,255,.15);color:#a5b4fc;}',
            '.ps-badge-job{background:rgba(236,253,245,.12);color:#6ee7b7;}',
            '}',

            // ── Footer ──
            '#ps-footer{display:flex;align-items:center;gap:16px;',
            'padding:8px 18px;border-top:1px solid var(--ps-footer-border);',
            'background:var(--ps-footer-bg);font-size:11px;color:var(--ps-status);}',

            '#ps-footer kbd{background:var(--ps-kbd-bg);border:1px solid var(--ps-kbd-border);',
            'border-radius:4px;padding:1px 5px;font-size:10px;',
            'font-family:monospace;color:var(--ps-kbd-color);}',

            '.ps-footer-spacer{flex:1;}',

            '#ps-status{font-size:11px;color:var(--ps-status);}',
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
            '    <div class="ps-hint">' + iconSearch() + ' Press <strong>&nbsp;/&nbsp;</strong> anywhere to search</div>' +
            '  </div>' +
            '  <div id="ps-footer">' +
            '    <kbd>\u2191</kbd><kbd>\u2193</kbd> navigate' +
            '    &nbsp;&nbsp;<kbd>\u21b5</kbd> open' +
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
        if (e.key === '/' && !isVisible && !isEditable(e.target)) {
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

        showLoading();

        debounceTimer = setTimeout(function () {
            Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('OnSearch', [q]);

            // If AL doesn't respond within 8 seconds, show an error.
            searchTimeoutTimer = setTimeout(function () {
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
    }

    function hide() {
        if (!isVisible) return;
        isVisible = false;
        clearTimeout(debounceTimer);
        clearTimeout(searchTimeoutTimer);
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
            'Customer', 'Vendor', 'Item', 'Contact',
            'SalesOrder', 'PurchaseOrder', 'SalesInvoice', 'PurchaseInvoice',
            'GLAccount', 'BankAccount', 'Job'
        ];
        var typeLabel = {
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
        Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('OnNavigate', [r.type, r.id]);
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
        renderResults(data);
    };

    window.SetRecentSearches = function (json) {
        try { recentSearches = JSON.parse(json); } catch (e) { recentSearches = []; }
        // If the overlay is already open and the input is empty, re-render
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
