/**
 * PowerSearch for Business Central
 * Injects a global / -triggered search overlay into the BC web client.
 *
 * Features:
 *  - Recent searches (pushed from AL via SetRecentSearches)
 *  - 8-second search timeout with error feedback
 *  - Score-based result ranking within each group
 *  - 12 entity types + Navigation
 */
(function () {
    'use strict';

    // ── Constants ──────────────────────────────────────────────────────────
    var CACHE_MAX = 10;

    // ── Parent document / window ───────────────────────────────────────────
    var parentDoc;
    var parentWin;
    try {
        parentDoc = window.parent.document;
        parentWin = window.parent;
    } catch (e) {
        parentDoc = document;
        parentWin = window;
    }

    // ── Shared mutable state ───────────────────────────────────────────────
    // BC loads a fresh addin iframe on every page navigation.  Without shared
    // state the old addin's event handlers (keydown, input) set inflightQuery
    // while the new addin's SetSearchResults fires with all locals at their
    // initial values — resultsContainer is undefined and results are dropped.
    //
    // Storing mutable state on parentWin.__ps._s means every instance reads
    // and writes the same object regardless of which closure is executing.
    var s; // assigned in init() to parentWin.__ps._s

    // ── Per-instance locals ────────────────────────────────────────────────
    // debounceTimer stays local: only the addin whose input listener is active
    // (always the first one that created the overlay) uses it.
    var debounceTimer = null;
    var overlay, searchInput, resultsContainer, statusEl;

    // ── Host-frame collapse ────────────────────────────────────────────────
    // BC allocates a visible grid cell for every role-center part even when
    // the addin content is 1×1 px.  After the addin initialises we walk up
    // from our iframe to the first ancestor with a meaningful rendered height
    // and zero it out so no blank space appears on the home page.
    // Using requestAnimationFrame ensures layout is settled before we read
    // bounding rects.  The try/catch is a cross-origin guard.
    function collapseHostFrame() {
        requestAnimationFrame(function () {
            try {
                var frame = window.frameElement;
                if (!frame) return;
                var el = frame.parentElement;
                while (el && el !== parentDoc.body) {
                    if (el.getBoundingClientRect().height > 2) {
                        el.style.setProperty('height',         '0',      'important');
                        el.style.setProperty('min-height',     '0',      'important');
                        el.style.setProperty('overflow',       'hidden', 'important');
                        el.style.setProperty('margin-top',     '0',      'important');
                        el.style.setProperty('margin-bottom',  '0',      'important');
                        el.style.setProperty('padding-top',    '0',      'important');
                        el.style.setProperty('padding-bottom', '0',      'important');
                        return;
                    }
                    el = el.parentElement;
                }
            } catch (e) { /* cross-origin guard */ }
        });
    }

    // ── Bootstrap ──────────────────────────────────────────────────────────
    function init() {
        collapseHostFrame();

        if (!parentWin.__ps) parentWin.__ps = {};

        // Always re-register this instance as the active AL bridge so
        // InvokeExtensibilityMethod is called from the current page context.
        parentWin.__ps.invoke = function (method, args) {
            Microsoft.Dynamics.NAV.InvokeExtensibilityMethod(method, args);
        };

        // Query cache survives page navigation.
        if (!parentWin.__ps.cache) parentWin.__ps.cache = { keys: [], map: {} };

        // Initialise or adopt shared state.
        if (!parentWin.__ps._s) {
            parentWin.__ps._s = {
                isVisible:         false,
                results:           [],
                selectedIndex:     -1,
                inflightQuery:     null,
                inflightRequestId: 0,
                searchTimeoutTimer: null,
                recentSearches:    [],
                mouseMoved:        false
            };
        }
        s = parentWin.__ps._s;

        // Always grab DOM refs so this instance can render results even when
        // the overlay was created by an earlier addin on a previous page load.
        if (parentDoc.getElementById('ps-overlay')) {
            overlay          = parentDoc.getElementById('ps-overlay');
            searchInput      = parentDoc.getElementById('ps-input');
            resultsContainer = parentDoc.getElementById('ps-results');
            statusEl         = parentDoc.getElementById('ps-status');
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
        // BC Fluent design tokens:
        //   font     : Segoe UI 13px
        //   accent   : #0078d4
        //   text     : #111 / #555 / #888
        //   hover    : rgba(0,0,0,0.04)
        //   selected : rgba(0,120,212,0.07) + #0078d4 left-border
        //   shadow   : subtle, no blur (matches sticky-notes & BC panels)
        //   radius   : 4px
        style.textContent = [
            /* overlay */
            '#ps-overlay{position:fixed;inset:0;z-index:2147483647;',
            'display:flex;align-items:flex-start;justify-content:center;',
            'padding-top:80px;box-sizing:border-box;',
            'pointer-events:none;opacity:0;transition:opacity .15s ease;}',

            '#ps-overlay.ps-visible{pointer-events:all;opacity:1;}',

            /* backdrop — plain, no blur */
            '#ps-backdrop{position:absolute;inset:0;background:rgba(0,0,0,0.35);}',

            /* modal */
            '#ps-modal{position:relative;width:100%;max-width:580px;margin:0 16px;',
            'background:#fff;border-radius:4px;',
            'border:1px solid rgba(0,0,0,0.14);',
            'box-shadow:0 1px 2px rgba(0,0,0,0.04),',
            '0 4px 8px rgba(0,0,0,0.06),0 8px 24px rgba(0,0,0,0.06);',
            'font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;font-size:13px;',
            'transform:translateY(-4px) scale(.99);',
            'transition:transform .25s cubic-bezier(.16,1,.3,1);}',

            '#ps-overlay.ps-visible #ps-modal{transform:translateY(0) scale(1);}',

            /* search bar */
            '#ps-search-bar{display:flex;align-items:center;gap:10px;',
            'padding:0 14px;height:44px;border-bottom:1px solid rgba(0,0,0,0.08);}',

            '#ps-search-icon{color:#666;display:flex;flex-shrink:0;}',

            '#ps-input{flex:1;border:none;outline:none;font-size:14px;color:#111;',
            'background:transparent;caret-color:#0078d4;',
            'font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            '#ps-input::placeholder{color:#aaa;}',

            '#ps-kbd{font-size:11px;color:#bbb;',
            'font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            /* results */
            '#ps-results{max-height:440px;overflow-y:auto;}',
            '#ps-results::-webkit-scrollbar{width:5px;}',
            '#ps-results::-webkit-scrollbar-track{background:transparent;}',
            '#ps-results::-webkit-scrollbar-thumb{background:#d0d0d0;border-radius:2px;}',

            /* status messages */
            '.ps-empty,.ps-loading,.ps-hint,.ps-error-msg{display:flex;',
            'align-items:center;justify-content:center;gap:8px;padding:22px 16px;',
            'min-height:58px;box-sizing:border-box;line-height:1.4;',
            'font-size:13px;font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            '.ps-empty,.ps-loading,.ps-hint{color:#aaa;}',
            '.ps-error-msg{color:#a80000;}',
            '.ps-empty svg,.ps-loading svg,.ps-hint svg,.ps-error-msg svg{display:block;flex:0 0 auto;}',

            /* spinner */
            '.ps-spinner{width:14px;height:14px;',
            'border:1.5px solid #e0e0e0;border-top-color:#0078d4;',
            'border-radius:50%;animation:ps-spin .65s linear infinite;flex:0 0 auto;}',

            '@keyframes ps-spin{to{transform:rotate(360deg)}}',

            /* group header */
            '.ps-group-header{padding:10px 14px 3px;',
            'font-size:11px;font-weight:600;letter-spacing:.5px;text-transform:uppercase;',
            'color:#888;font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            /* result / recent row */
            '.ps-result,.ps-recent-item{display:flex;align-items:center;gap:10px;',
            'padding:6px 12px;cursor:pointer;',
            'border-left:2px solid transparent;',
            'transition:background .06s ease,border-color .06s ease;}',

            '.ps-result:hover,.ps-recent-item:hover{background:rgba(0,0,0,0.04);}',

            '.ps-result.ps-selected,.ps-recent-item.ps-selected{',
            'background:rgba(0,120,212,0.07);border-left-color:#0078d4;}',

            /* icon — monochrome, inherits colour from parent */
            '.ps-result-icon{width:18px;height:18px;display:flex;',
            'align-items:center;justify-content:center;flex-shrink:0;color:#666;}',

            '.ps-result.ps-selected .ps-result-icon,',
            '.ps-recent-item.ps-selected .ps-result-icon{color:#0078d4;}',

            /* body */
            '.ps-result-body{flex:1;min-width:0;}',

            '.ps-result-title{font-size:13px;color:#111;',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;',
            'font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            '.ps-result-sub{font-size:11px;color:#888;',
            'white-space:nowrap;overflow:hidden;text-overflow:ellipsis;',
            'font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            /* highlight match — BC uses bold, not a coloured chip */
            '.ps-hit{font-weight:600;color:#111;}',

            /* badge — plain text label, no coloured pill */
            '.ps-badge{flex-shrink:0;font-size:11px;color:#bbb;',
            'font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            /* chevron */
            '.ps-chevron{flex-shrink:0;color:#d0d0d0;display:flex;}',
            '.ps-result:hover .ps-chevron,.ps-recent-item:hover .ps-chevron{color:#888;}',
            '.ps-result.ps-selected .ps-chevron,',
            '.ps-recent-item.ps-selected .ps-chevron{color:#0078d4;}',

            /* footer */
            '#ps-footer{display:flex;align-items:center;gap:12px;',
            'padding:7px 14px;border-top:1px solid rgba(0,0,0,0.06);',
            'background:#fafafa;font-size:11px;color:#aaa;',
            'font-family:"Segoe UI",Tahoma,Geneva,Verdana,sans-serif;}',

            '#ps-footer kbd{background:#fff;border:1px solid #d5d5d5;',
            'border-radius:3px;padding:0 4px;line-height:1.6;',
            'font-size:10px;font-family:"Segoe UI",Tahoma,sans-serif;color:#555;}',

            '.ps-footer-spacer{flex:1;}',

            '#ps-status{font-size:11px;color:#aaa;line-height:1;white-space:nowrap;}',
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
            '    <span id="ps-status">\u00a0</span>' +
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

        // Track genuine mouse movement so hover doesn't hijack keyboard selection.
        parentDoc.addEventListener('mousemove', function () { s.mouseMoved = true; });

        searchInput.addEventListener('input', onInput);
        searchInput.addEventListener('keydown', onInputNav);

        parentDoc.getElementById('ps-backdrop').addEventListener('click', hide);
    }

    function onGlobalKey(e) {
        if (e.key === 'Escape' && s.isVisible) {
            e.stopPropagation();
            e.preventDefault();
            hide();
            return;
        }
        if (e.key === '/' && e.ctrlKey && !s.isVisible) {
            e.stopPropagation();
            e.preventDefault();
            show();
            return;
        }
        if (e.key === '/' && !e.ctrlKey && !s.isVisible && !isEditable(e.target)) {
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
        parentWin.clearTimeout(s.searchTimeoutTimer);

        var q = searchInput.value.trim();

        if (q.length === 0) {
            setStatus('');
            renderEmpty();
            return;
        }
        if (q.length < 2) {
            setStatus('');
            renderEmpty();
            return;
        }

        // Serve from cache if this exact query was seen before.
        var cache = parentWin.__ps && parentWin.__ps.cache;
        if (cache && Object.prototype.hasOwnProperty.call(cache.map, q)) {
            renderResults(cache.map[q]);
            return;
        }

        debounceTimer = setTimeout(function () {
            var requestId = s.inflightRequestId + 1;
            showLoading();
            s.inflightQuery = q;
            s.inflightRequestId = requestId;
            parentWin.__ps.invoke('OnSearch', [q]);

            s.searchTimeoutTimer = parentWin.setTimeout(function () {
                if (s.inflightRequestId !== requestId || s.inflightQuery !== q) return;

                s.inflightQuery = null;
                s.inflightRequestId = 0;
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
        if (s.isVisible) return;
        s.isVisible = true;
        s.results = [];
        s.selectedIndex = -1;
        s.inflightQuery = null;
        s.inflightRequestId = 0;
        searchInput.value = '';
        setStatus('');
        renderEmpty();
        overlay.classList.add('ps-visible');
        setTimeout(function () { searchInput.focus(); }, 30);
        // Clear cache on each open so stale data from a previous session isn't served.
        if (parentWin.__ps && parentWin.__ps.cache) {
            parentWin.__ps.cache = { keys: [], map: {} };
        }
    }

    function hide() {
        if (!s.isVisible) return;
        s.isVisible = false;
        clearTimeout(debounceTimer);
        parentWin.clearTimeout(s.searchTimeoutTimer);
        s.inflightQuery = null;
        s.inflightRequestId = 0;
        overlay.classList.remove('ps-visible');
        searchInput.blur();
    }

    function renderEmpty() {
        if (s.recentSearches.length > 0) {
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
        parentWin.clearTimeout(s.searchTimeoutTimer);
        s.results = data;
        s.selectedIndex = s.results.length > 0 ? 0 : -1;
        s.mouseMoved = false; // ignore any hover until the mouse physically moves

        if (s.results.length === 0) {
            setStatus('No results');
            resultsContainer.innerHTML =
                '<div class="ps-empty">' + iconEmpty() + ' No results found</div>';
            return;
        }

        setStatus(s.results.length + ' result' + (s.results.length !== 1 ? 's' : ''));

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
        var TOP_RESULTS_COUNT = 5;
        var activeQuery = (searchInput ? searchInput.value.trim() : '').toLowerCase();

        // Group by type, sorted by score descending.
        var groups = {};
        data.forEach(function (r) {
            if (!groups[r.type]) groups[r.type] = [];
            groups[r.type].push(r);
        });
        order.forEach(function (type) {
            if (groups[type]) groups[type].sort(function (a, b) { return (b.score || 0) - (a.score || 0); });
        });

        // Top results: highest score across all types, tie-break by type order then title.
        var topResults = data.slice().sort(function (a, b) {
            var d = (b.score || 0) - (a.score || 0);
            if (d !== 0) return d;
            d = comparePriority(a, b, activeQuery);
            if (d !== 0) return d;
            var ao = order.indexOf(a.type), bo = order.indexOf(b.type);
            if (ao !== bo) return ao - bo;
            return (a.title || '').localeCompare(b.title || '');
        }).slice(0, Math.min(TOP_RESULTS_COUNT, data.length));

        var topKeys = {};
        topResults.forEach(function (r) { topKeys[rKey(r)] = true; });

        // Rebuild results array in display order for keyboard nav.
        s.results = [];
        topResults.forEach(function (r) { s.results.push(r); });
        order.forEach(function (type) {
            if (groups[type]) {
                groups[type].forEach(function (r) {
                    if (!topKeys[rKey(r)]) s.results.push(r);
                });
            }
        });
        s.selectedIndex = s.results.length > 0 ? 0 : -1;

        var html = '';
        if (topResults.length > 0) {
            html += '<div class="ps-group"><div class="ps-group-header">Top Results</div>';
            topResults.forEach(function (r) { html += renderRow(r, s.results.indexOf(r), typeLabel, activeQuery); });
            html += '</div>';
        }
        order.forEach(function (type) {
            if (!groups[type]) return;
            var rows = groups[type].filter(function (r) { return !topKeys[rKey(r)]; });
            if (!rows.length) return;
            html += '<div class="ps-group"><div class="ps-group-header">' + (typeLabel[type] || type) + '</div>';
            rows.forEach(function (r) { html += renderRow(r, s.results.indexOf(r), typeLabel, activeQuery); });
            html += '</div>';
        });

        resultsContainer.innerHTML = html;

        parentDoc.querySelectorAll('#ps-results .ps-result').forEach(function (el) {
            el.addEventListener('click', function () {
                navigate(s.results[parseInt(el.dataset.index, 10)]);
            });
            el.addEventListener('mouseenter', function () {
                if (s.mouseMoved) setSelected(parseInt(el.dataset.index, 10));
            });
        });
    }

    function renderRow(r, idx, typeLabel, activeQuery) {
        return '<div class="ps-result' + (idx === 0 ? ' ps-selected' : '') + '" data-index="' + idx + '">' +
            '<div class="ps-result-icon">' + typeIcon(r.type) + '</div>' +
            '<div class="ps-result-body">' +
            '<div class="ps-result-title">' + highlightText(r.title, activeQuery) + '</div>' +
            (r.subtitle ? '<div class="ps-result-sub">' + highlightText(r.subtitle, activeQuery) + '</div>' : '') +
            '</div>' +
            '<span class="ps-badge">' + (typeLabel[r.type] || r.type) + '</span>' +
            '<div class="ps-chevron">' + iconChevron() + '</div>' +
            '</div>';
    }

    function rKey(r) { return (r.type || '') + '|' + (r.id || ''); }

    function comparePriority(a, b, activeQuery) {
        return getPriorityRank(a, activeQuery) - getPriorityRank(b, activeQuery);
    }

    function getPriorityRank(r, activeQuery) {
        var id = (r.id || '').toLowerCase();
        var title = (r.title || '').toLowerCase();

        if (!activeQuery) return 4;
        if (id === activeQuery || title === activeQuery) return 0;
        if (id.indexOf(activeQuery) === 0) return 1;
        if (title.indexOf(activeQuery) === 0) return 2;
        if (title.indexOf(activeQuery) > 0 || id.indexOf(activeQuery) > 0) return 3;
        return 4;
    }

    function highlightText(text, query) {
        var raw = text || '';
        if (!query) return esc(raw);

        var lower = raw.toLowerCase();
        var matchAt = lower.indexOf(query);
        if (matchAt < 0) return esc(raw);

        var before = esc(raw.slice(0, matchAt));
        var hit = esc(raw.slice(matchAt, matchAt + query.length));
        var after = esc(raw.slice(matchAt + query.length));
        return before + '<mark class="ps-hit">' + hit + '</mark>' + after;
    }

    // ── Recent searches ────────────────────────────────────────────────────
    function renderRecent() {
        var html = '<div class="ps-group"><div class="ps-group-header">Recent Searches</div>';
        s.recentSearches.forEach(function (q) {
            html += '<div class="ps-recent-item" data-query="' + esc(q) + '">' +
                '<div class="ps-result-icon ps-icon-recent">' + iconClock() + '</div>' +
                '<div class="ps-result-body"><div class="ps-result-title">' + esc(q) + '</div></div>' +
                '</div>';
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
        if (!s.results.length) return;
        setSelected((s.selectedIndex + delta + s.results.length) % s.results.length);
    }

    function setSelected(idx) {
        s.selectedIndex = idx;
        parentDoc.querySelectorAll('#ps-results .ps-result').forEach(function (el) {
            var match = parseInt(el.dataset.index, 10) === idx;
            el.classList.toggle('ps-selected', match);
            if (match) el.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
        });
    }

    function activateSelected() {
        if (s.selectedIndex >= 0 && s.selectedIndex < s.results.length) {
            navigate(s.results[s.selectedIndex]);
        }
    }

    function navigate(r) {
        hide();
        parentWin.__ps.invoke('OnNavigate', [r.type, r.id]);
    }

    function setStatus(msg) {
        if (statusEl) statusEl.textContent = msg || '\u00a0';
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
        return '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>';
    }
    function iconChevron() {
        return '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 18 15 12 9 6"/></svg>';
    }

    // All icons use currentColor — the .ps-result-icon container controls the tint.
    var TYPE_ICONS = {
        Navigation:      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/></svg>',
        Customer:        '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>',
        Vendor:          '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 7V5a2 2 0 0 0-4 0v2M8 7V5a2 2 0 0 0-4 0v2"/></svg>',
        Item:            '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73L13 2.27a2 2 0 0 0-2 0L4 6.27A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4.27a2 2 0 0 0 2 0l7-4.27A2 2 0 0 0 21 16z"/></svg>',
        Contact:         '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg>',
        SalesOrder:      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>',
        PurchaseOrder:   '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><line x1="3" y1="6" x2="21" y2="6"/></svg>',
        SalesInvoice:    '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><polyline points="9 15 11 17 15 13"/></svg>',
        PurchaseInvoice: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="4" width="22" height="16" rx="2"/><line x1="1" y1="10" x2="23" y2="10"/></svg>',
        GLAccount:       '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="1" x2="12" y2="23"/><path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"/></svg>',
        BankAccount:     '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 9 12 2 21 9"/><rect x="3" y="9" width="18" height="12"/><line x1="3" y1="21" x2="21" y2="21"/><line x1="9" y1="21" x2="9" y2="13"/><line x1="15" y1="21" x2="15" y2="13"/></svg>',
        Job:             '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 7V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v2"/><line x1="12" y1="12" x2="12" y2="17"/><line x1="9.5" y1="14.5" x2="14.5" y2="14.5"/></svg>',
    };

    function typeIcon(type) { return TYPE_ICONS[type] || TYPE_ICONS.GLAccount; }

    // ── Helpers ────────────────────────────────────────────────────────────
    function esc(str) {
        var d = parentDoc.createElement('span');
        d.appendChild(parentDoc.createTextNode(str || ''));
        return d.innerHTML;
    }

    // ── Public API (called from AL) ────────────────────────────────────────
    window.SetSearchResults = function (json) {
        var data;
        try { data = JSON.parse(json); } catch (e) { data = []; }

        // Discard late responses that arrived after the user changed the query.
        var currentQ = searchInput ? searchInput.value.trim() : '';
        if (s.inflightQuery !== null && s.inflightQuery !== currentQ) {
            s.inflightQuery = null;
            s.inflightRequestId = 0;
            return;
        }

        var cacheKey = s.inflightQuery || currentQ;
        s.inflightQuery = null;
        s.inflightRequestId = 0;

        if (cacheKey.length >= 2) {
            var cache = parentWin.__ps.cache;
            if (!Object.prototype.hasOwnProperty.call(cache.map, cacheKey)) {
                cache.keys.push(cacheKey);
                if (cache.keys.length > CACHE_MAX) delete cache.map[cache.keys.shift()];
            }
            cache.map[cacheKey] = data;
        }

        renderResults(data);
    };

    window.SetRecentSearches = function (json) {
        if (!parentWin.__ps) parentWin.__ps = {};
        try { s.recentSearches = JSON.parse(json); } catch (e) { s.recentSearches = []; }
        if (s.isVisible && searchInput && searchInput.value.trim() === '') renderEmpty();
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
