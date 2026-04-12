/**
 * PowerSearch for Business Central
 * Injects a global / -triggered search overlay into the BC web client.
 */
(function () {
    'use strict';

    // ── State ──────────────────────────────────────────────────────────────
    var isVisible = false;
    var selectedIndex = -1;
    var results = [];
    var debounceTimer = null;

    // We escape the addin iframe and operate in the BC shell document.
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

    // ── Styles (injected into parent document) ─────────────────────────────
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

            '.ps-empty,.ps-loading,.ps-hint{display:flex;align-items:center;',
            'justify-content:center;gap:8px;padding:28px 18px;',
            'color:#9ca3af;font-size:14px;}',

            /* spinner */
            '.ps-spinner{width:16px;height:16px;border:2px solid #e5e7eb;',
            'border-top-color:#2563eb;border-radius:50%;',
            'animation:ps-spin .6s linear infinite;}',

            '@keyframes ps-spin{to{transform:rotate(360deg)}}',

            /* group */
            '.ps-group-header{padding:10px 18px 4px;font-size:11px;font-weight:600;',
            'letter-spacing:.06em;text-transform:uppercase;color:#6b7280;}',

            /* result item */
            '.ps-result{display:flex;align-items:center;gap:12px;',
            'padding:10px 18px;cursor:pointer;transition:background .08s;}',

            '.ps-result:hover,.ps-result.ps-selected{background:#f0f4ff;}',

            '.ps-result-icon{width:34px;height:34px;border-radius:8px;',
            'display:flex;align-items:center;justify-content:center;',
            'font-size:16px;flex-shrink:0;}',

            '.ps-icon-customer{background:#dbeafe;}',
            '.ps-icon-vendor{background:#fef3c7;}',
            '.ps-icon-item{background:#d1fae5;}',
            '.ps-icon-salesorder{background:#ede9fe;}',
            '.ps-icon-purchaseorder{background:#ffe4e6;}',
            '.ps-icon-glaccount{background:#f3f4f6;}',

            '.ps-result-body{flex:1;min-width:0;}',

            '.ps-result-title{font-size:14px;font-weight:500;color:#111;',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}',

            '.ps-result-sub{font-size:12px;color:#6b7280;',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;}',

            '.ps-badge{flex-shrink:0;font-size:10px;font-weight:600;',
            'letter-spacing:.04em;text-transform:uppercase;',
            'padding:2px 7px;border-radius:99px;}',

            '.ps-badge-customer{background:#dbeafe;color:#1d4ed8;}',
            '.ps-badge-vendor{background:#fef3c7;color:#92400e;}',
            '.ps-badge-item{background:#d1fae5;color:#065f46;}',
            '.ps-badge-salesorder{background:#ede9fe;color:#6d28d9;}',
            '.ps-badge-purchaseorder{background:#ffe4e6;color:#be123c;}',
            '.ps-badge-glaccount{background:#f3f4f6;color:#374151;}',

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
            '    <div class="ps-hint">' + iconSearch() + ' Press <strong>&nbsp;/&nbsp;</strong> anywhere to search</div>' +
            '  </div>' +
            '  <div id="ps-footer">' +
            '    <kbd>↑</kbd><kbd>↓</kbd> navigate' +
            '    &nbsp;&nbsp;<kbd>↵</kbd> open' +
            '    &nbsp;&nbsp;<kbd>ESC</kbd> close' +
            '    <span class="ps-footer-spacer"></span>' +
            '    <span id="ps-status"></span>' +
            '  </div>' +
            '</div>';

        parentDoc.body.appendChild(overlay);

        searchInput    = parentDoc.getElementById('ps-input');
        resultsContainer = parentDoc.getElementById('ps-results');
        statusEl       = parentDoc.getElementById('ps-status');
    }

    // ── Events ─────────────────────────────────────────────────────────────
    function bindEvents() {
        // Catch "/" on the parent window (BC shell) and inside this iframe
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
        // BC uses div[role=textbox] cells
        if (el.getAttribute && el.getAttribute('role') === 'textbox') return true;
        return false;
    }

    function onInput() {
        clearTimeout(debounceTimer);
        var q = searchInput.value.trim();
        if (q.length === 0) {
            setStatus('');
            resultsContainer.innerHTML = '<div class="ps-hint">' + iconSearch() + ' Type to search across your Business Central data</div>';
            return;
        }
        if (q.length < 2) {
            resultsContainer.innerHTML = '<div class="ps-hint">Type at least 2 characters\u2026</div>';
            return;
        }
        showLoading();
        debounceTimer = setTimeout(function () {
            Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('OnSearch', [q]);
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
        resultsContainer.innerHTML = '<div class="ps-hint">' + iconSearch() + ' Type to search across your Business Central data</div>';
        overlay.classList.add('ps-visible');
        // Defer focus so the keydown "/" doesn't land in the input
        setTimeout(function () { searchInput.focus(); }, 30);
    }

    function hide() {
        if (!isVisible) return;
        isVisible = false;
        overlay.classList.remove('ps-visible');
        searchInput.blur();
    }

    // ── Loading / Results ──────────────────────────────────────────────────
    function showLoading() {
        setStatus('');
        resultsContainer.innerHTML = '<div class="ps-loading"><div class="ps-spinner"></div>Searching\u2026</div>';
    }

    function renderResults(data) {
        results = data;
        selectedIndex = results.length > 0 ? 0 : -1;

        if (results.length === 0) {
            setStatus('No results');
            resultsContainer.innerHTML = '<div class="ps-empty">' + iconEmpty() + ' No results found</div>';
            return;
        }

        setStatus(results.length + ' result' + (results.length !== 1 ? 's' : ''));

        // Group by type
        var order   = ['Customer','Vendor','Item','SalesOrder','PurchaseOrder','GLAccount'];
        var groups  = {};
        var typeLabel = {
            Customer: 'Customers', Vendor: 'Vendors', Item: 'Items',
            SalesOrder: 'Sales Orders', PurchaseOrder: 'Purchase Orders', GLAccount: 'G/L Accounts'
        };
        results.forEach(function (r) {
            if (!groups[r.type]) groups[r.type] = [];
            groups[r.type].push(r);
        });

        var html = '';
        order.forEach(function (type) {
            if (!groups[type]) return;
            var typeKey = type.toLowerCase();
            html += '<div class="ps-group">';
            html += '<div class="ps-group-header">' + (typeLabel[type] || type) + '</div>';
            groups[type].forEach(function (r) {
                var idx = results.indexOf(r);
                html += '<div class="ps-result' + (idx === 0 ? ' ps-selected' : '') + '" data-index="' + idx + '">';
                html += '<div class="ps-result-icon ps-icon-' + typeKey + '">' + typeIcon(type) + '</div>';
                html += '<div class="ps-result-body">';
                html += '<div class="ps-result-title">' + esc(r.title) + '</div>';
                if (r.subtitle) html += '<div class="ps-result-sub">' + esc(r.subtitle) + '</div>';
                html += '</div>';
                html += '<span class="ps-badge ps-badge-' + typeKey + '">' + (typeLabel[type] || type) + '</span>';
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

    var TYPE_ICONS = {
        Customer:      '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#1d4ed8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>',
        Vendor:        '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#92400e" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 7V5a2 2 0 0 0-4 0v2M8 7V5a2 2 0 0 0-4 0v2"/></svg>',
        Item:          '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#065f46" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73L13 2.27a2 2 0 0 0-2 0L4 6.27A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4.27a2 2 0 0 0 2 0l7-4.27A2 2 0 0 0 21 16z"/></svg>',
        SalesOrder:    '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#6d28d9" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>',
        PurchaseOrder: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#be123c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/></svg>',
        GLAccount:     '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="#374151" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>',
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
    // These names MUST match the `procedure` declarations in PowerSearch.ControlAddin.al
    window.SetSearchResults = function (json) {
        var data;
        try { data = JSON.parse(json); } catch (e) { data = []; }
        renderResults(data);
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
