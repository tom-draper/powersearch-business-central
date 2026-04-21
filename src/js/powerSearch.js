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
    var CACHE_MAX = 50;
    var DEBOUNCE_FAST_MS = 90;
    var DEBOUNCE_NORMAL_MS = 170;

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

    // ── Debug logging ─────────────────────────────────────────────────────
    var _addinId = Math.random().toString(36).slice(2, 6); // unique per iframe load
    var _t0 = performance.now(); // timestamp base for this addin load
    function psLog() {
        var ms = (performance.now() - _t0).toFixed(1);
        var args = Array.prototype.slice.call(arguments);
        args.unshift('[PS:' + _addinId + ' +' + ms + 'ms]');
        console.log.apply(console, args);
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

    function registerInvokeBridge() {
        if (!parentWin.__ps) parentWin.__ps = {};
        // Save whatever the previous addin registered so we can restore it
        // when this addin's iframe unloads.
        parentWin.__ps.prevInvoke = parentWin.__ps.invoke || null;
        parentWin.__ps.invoke = function (method, args) {
            Microsoft.Dynamics.NAV.InvokeExtensibilityMethod(method, args);
        };
    }

    // ── Host-frame collapse ────────────────────────────────────────────────
    // BC allocates a visible grid cell for every role-center part even when
    // the addin content is 1×1 px.  We hide our own iframe element so it
    // takes no space, without touching any BC layout containers (which have
    // ResizeObservers that would re-trigger BC's loading spinner if mutated).
    // display:none on the iframe is enough — the JS context keeps running.
    // A global flag prevents re-running on subsequent page navigations.
    function collapseHostFrame() {
        if (parentWin.__ps && parentWin.__ps.hostFrameCollapsed) return;
        try {
            var frame = window.frameElement;
            if (!frame) return;
            frame.style.setProperty('display', 'none', 'important');
            if (parentWin.__ps) parentWin.__ps.hostFrameCollapsed = true;
            psLog('collapseHostFrame — iframe hidden');
        } catch (e) {
            psLog('collapseHostFrame failed:', e);
        }
    }

    // ── Recent searches lazy load ──────────────────────────────────────────
    // Fires OnRequestRecentSearches once per BC session so ControlReady can
    // stay empty (no IsolatedStorage read) and BC dismisses the spinner fast.
    function requestRecentSearchesIfNeeded() {
        if (s && s.recentSearchesLoaded) return;
        psLog('requestRecentSearchesIfNeeded — firing OnRequestRecentSearches');
        Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('OnRequestRecentSearches', []);
    }

    // ── Bootstrap ──────────────────────────────────────────────────────────
    function init() {
        if (!parentWin.__ps) parentWin.__ps = {};

        psLog('init — page URL:', parentWin.location.href);
        collapseHostFrame();

        // Register this addin as active so installGlobalKeyHandler can check
        // whether the current handler's owner context is still alive.
        if (!parentWin.__ps.activeAddins) parentWin.__ps.activeAddins = {};
        parentWin.__ps.activeAddins[_addinId] = true;

        psLog('init — __ps state: globalKeyInstalled=', !!parentWin.__ps.globalKeyInstalled,
              '| keyHandlerAddin=', parentWin.__ps.keyHandlerAddin || 'none',
              '| doShow=', parentWin.__ps.doShow ? 'set' : 'null',
              '| overlay=', !!parentDoc.getElementById('ps-overlay'),
              '| activeAddins=', Object.keys(parentWin.__ps.activeAddins).join(','));

        // Deregister on unload so other addins can detect the dead context.
        window.addEventListener('unload', function () {
            psLog('IFRAME UNLOAD — addin:', _addinId,
                  '| keyHandlerAddin:', parentWin.__ps && parentWin.__ps.keyHandlerAddin,
                  '| globalKeyInstalled:', parentWin.__ps && !!parentWin.__ps.globalKeyInstalled);
            if (parentWin.__ps && parentWin.__ps.activeAddins) {
                delete parentWin.__ps.activeAddins[_addinId];
                psLog('IFRAME UNLOAD — deregistered addin:', _addinId,
                      '| remaining:', Object.keys(parentWin.__ps.activeAddins).join(',') || 'none');
            }
        });

        // Always re-register this instance as the active AL bridge so
        // InvokeExtensibilityMethod is called from the current page context.
        registerInvokeBridge();

        // Query cache survives page navigation.
        if (!parentWin.__ps.cache) parentWin.__ps.cache = { keys: [], map: {} };

        // Initialise or adopt shared state.
        if (!parentWin.__ps._s) {
            parentWin.__ps._s = {
                isVisible:             false,
                results:               [],
                selectedIndex:         -1,
                inflightQuery:         null,
                inflightRequestId:     0,
                searchTimeoutTimer:    null,
                loadingTimer:          null,
                recentSearches:        [],
                recentSearchesLoaded:  false,
                mouseMoved:            false,
                slashOverrideUntil:    0,
                clockInterval:         null,
                lastInputQuery:        ''
            };
        }
        s = parentWin.__ps._s;

        // Install the permanent '/' / Escape key handler once per page session.
        // Must be called after parentWin.__ps is initialised.
        installGlobalKeyHandler();
        runPostNavigateCleanup();

        // Always grab DOM refs so this instance can render results even when
        // the overlay was created by an earlier addin on a previous page load.
        if (parentDoc.getElementById('ps-overlay')) {
            psLog('init — overlay already exists, adopting');
            overlay          = parentDoc.getElementById('ps-overlay');
            searchInput      = parentDoc.getElementById('ps-input');
            resultsContainer = parentDoc.getElementById('ps-results');
            statusEl         = parentDoc.getElementById('ps-status');
            bindEvents();
            Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('ControlReady', []);
            requestRecentSearchesIfNeeded();
            return;
        }

        // Fire ControlReady BEFORE injecting styles/HTML so BC can dismiss its
        // loading spinner immediately — the overlay is hidden by default so the
        // deferred injection is invisible to the user.
        Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('ControlReady', []);
        requestRecentSearchesIfNeeded();
        psLog('init — injecting overlay');
        injectStyles();
        injectHTML();
        bindEvents();
        requestRecentSearchesIfNeeded();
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

    // ── Global key handler ────────────────────────────────────────────────
    // One capture-phase listener on parentWin dispatches through
    // parentWin.__ps.doShow / doHide, which bindEvents() always keeps
    // pointing at a live addin's closures.
    //
    // The handler is tied to the addin that installed it.  Because iframe
    // contexts are hard-destroyed on genuine browser back-navigation, the
    // installing addin's closure can die silently.  We guard with
    // __ps.activeAddins: each addin registers itself on load and removes
    // itself on unload.  installGlobalKeyHandler only skips if the current
    // handler's owner is still registered — otherwise it reinstalls from
    // the current (live) context.
    function installGlobalKeyHandler() {
        var handlerOwner = parentWin.__ps.keyHandlerAddin;
        var ownerAlive   = !!(handlerOwner &&
                              parentWin.__ps.activeAddins &&
                              parentWin.__ps.activeAddins[handlerOwner]);

        psLog('installGlobalKeyHandler — globalKeyInstalled=', !!parentWin.__ps.globalKeyInstalled,
              '| handlerOwner=', handlerOwner || 'none',
              '| ownerAlive=', ownerAlive);

        if (parentWin.__ps.globalKeyInstalled && ownerAlive) {
            psLog('installGlobalKeyHandler — SKIPPING (owner addin', handlerOwner, 'is still active)');
            return;
        }

        // Remove the stale handler if we have a reference to it.
        if (parentWin.__ps.globalKeyFn) {
            parentWin.removeEventListener('keydown', parentWin.__ps.globalKeyFn, true);
            psLog('installGlobalKeyHandler — removed stale handler from addin:', handlerOwner);
        }

        psLog('installGlobalKeyHandler — installing handler for addin:', _addinId);
        parentWin.__ps.keyHandlerAddin = _addinId;

        var keyFn = function (e) {
        if (e.key !== '/' && e.key !== 'Escape') return; // fast-path non-relevant keys
            // This log proves which addin's closure is alive and executing.
            psLog('[KEY HANDLER — closure from addin:', _addinId, '] keydown', e.key);
            var ps = parentWin.__ps;
            if (!ps || !ps._s) {
                psLog('keydown', e.key, '— __ps or _s missing, ignoring');
                return;
            }
            var shared = ps._s;

            psLog('keydown', e.key,
                '| ctrlKey:', e.ctrlKey,
                '| isVisible:', shared.isVisible,
                '| target:', e.target && e.target.tagName,
                '| isEditable:', isEditable(e.target),
                '| doShow:', ps.doShow ? 'set' : 'NULL');

            if (e.key === 'Escape' && shared.isVisible) {
                e.stopPropagation();
                e.preventDefault();
                psLog('keydown Escape — calling doHide');
                if (ps.doHide) ps.doHide();
                return;
            }
            if (e.key === '/' && e.ctrlKey && !shared.isVisible) {
                e.stopPropagation();
                e.preventDefault();
                psLog('keydown Ctrl+/ — calling doShow');
                if (ps.doShow) ps.doShow();
                return;
            }
            if (e.key === '/' && !e.ctrlKey && !shared.isVisible &&
                isEditable(e.target) && Date.now() < (shared.slashOverrideUntil || 0)) {
                e.stopPropagation();
                e.preventDefault();
                psLog('keydown / (editable override) — blurring target, calling doShow');
                if (e.target && typeof e.target.blur === 'function') e.target.blur();
                if (ps.doShow) ps.doShow();
                return;
            }
            if (e.key === '/' && !e.ctrlKey && !shared.isVisible && !isEditable(e.target)) {
                e.stopPropagation();
                e.preventDefault();
                psLog('keydown / — calling doShow');
                if (ps.doShow) ps.doShow();
                return;
            }
            psLog('keydown / — no condition matched (isVisible:', shared.isVisible, ', isEditable:', isEditable(e.target), ')');
        };

        parentWin.__ps.globalKeyFn = keyFn;
        parentWin.addEventListener('keydown', keyFn, true);
        parentWin.__ps.globalKeyInstalled = true;
    }

    // ── Per-addin events (input / backdrop / mouse) ────────────────────────
    // These stay per-addin so they always run in the live iframe context
    // (important for debounceTimer and resultsContainer).  We swap them out
    // on each navigation rather than stacking them.
    function bindEvents() {
        var prev = parentWin.__ps.boundHandlers;
        var backdrop = parentDoc.getElementById('ps-backdrop');

        if (prev) {
            if (prev.doc && prev.onMouseMove) prev.doc.removeEventListener('mousemove', prev.onMouseMove);
            if (prev.input && prev.onInput) prev.input.removeEventListener('input', prev.onInput);
            if (prev.input && prev.onInputNav) prev.input.removeEventListener('keydown', prev.onInputNav);
            if (prev.backdrop && prev.onHide) prev.backdrop.removeEventListener('click', prev.onHide);
        }

        var handlers = {
            doc:        parentDoc,
            input:      searchInput,
            backdrop:   backdrop,
            onMouseMove: function () { s.mouseMoved = true; },
            onInput:    onInput,
            onInputNav: onInputNav,
            onHide:     hide
        };

        parentDoc.addEventListener('mousemove', handlers.onMouseMove);
        searchInput.addEventListener('input', handlers.onInput);
        searchInput.addEventListener('keydown', handlers.onInputNav);
        backdrop.addEventListener('click', handlers.onHide);
        parentWin.__ps.boundHandlers = handlers;

        // Capture previous pointers before overwriting, so we can restore
        // them when this addin's iframe unloads. This keeps the permanent key
        // handler pointing at a still-live addin's show/hide even after a
        // sub-page addin (e.g. customer card) has been destroyed.
        var prevDoShow = parentWin.__ps.doShow || null;
        var prevDoHide = parentWin.__ps.doHide || null;
        var prevInvoke = parentWin.__ps.prevInvoke || null; // set by registerInvokeBridge()
        psLog('bindEvents — addin:', _addinId,
              '| prevDoShow:', prevDoShow ? 'set' : 'null',
              '| prevInvoke:', prevInvoke ? 'set' : 'null');
        parentWin.__ps.doShow = show;
        parentWin.__ps.doHide = hide;
        psLog('bindEvents — doShow/doHide now point to addin:', _addinId);

        window.addEventListener('unload', function () {
            psLog('unload (bindEvents) — restoring doShow:', (prevDoShow || show) ? 'prevDoShow||show' : 'null',
                  '| restoring invoke:', prevInvoke ? 'yes' : 'no-op');
            if (!parentWin.__ps) return;
            if (parentWin.__ps.boundHandlers === handlers) {
                if (handlers.doc && handlers.onMouseMove) handlers.doc.removeEventListener('mousemove', handlers.onMouseMove);
                if (handlers.input && handlers.onInput) handlers.input.removeEventListener('input', handlers.onInput);
                if (handlers.input && handlers.onInputNav) handlers.input.removeEventListener('keydown', handlers.onInputNav);
                if (handlers.backdrop && handlers.onHide) handlers.backdrop.removeEventListener('click', handlers.onHide);
                // Restore the previous addin's listeners so the overlay input
                // remains functional if this addin was short-lived (e.g. a
                // transitional frame during back navigation).
                if (prev) {
                    if (prev.doc && prev.onMouseMove) prev.doc.addEventListener('mousemove', prev.onMouseMove);
                    if (prev.input && prev.onInput) prev.input.addEventListener('input', prev.onInput);
                    if (prev.input && prev.onInputNav) prev.input.addEventListener('keydown', prev.onInputNav);
                    if (prev.backdrop && prev.onHide) prev.backdrop.addEventListener('click', prev.onHide);
                    parentWin.__ps.boundHandlers = prev;
                    psLog('unload (bindEvents) — restored prev handlers');
                } else {
                    parentWin.__ps.boundHandlers = null;
                }
            }
            if (parentWin.__ps.doShow === show) parentWin.__ps.doShow = prevDoShow || show;
            if (parentWin.__ps.doHide === hide) parentWin.__ps.doHide = prevDoHide || hide;
            if (prevInvoke) parentWin.__ps.invoke = prevInvoke;
        });
    }

    function isEditable(el) {
        if (!el) return false;
        var tag = (el.tagName || '').toLowerCase();
        if (tag === 'input' || tag === 'textarea' || tag === 'select') return true;
        if (el.isContentEditable) return true;
        if (el.getAttribute && el.getAttribute('role') === 'textbox') return true;
        return false;
    }

    function runPostNavigateCleanup() {
        // postNavigateBlurUntil is set by navigate() as a flag indicating a
        // PS-initiated navigation just happened.  We treat it as a boolean —
        // whether it has already expired doesn't matter; the important thing is
        // that this addin loaded because of a PS navigation.  We reset the
        // override window to a fresh 1500 ms from NOW (page-ready time) so it
        // doesn't expire before the user can even see the new page.
        var flag = parentWin.__ps && parentWin.__ps.postNavigateBlurUntil;
        if (!flag) return;

        var freshUntil = Date.now() + 1500;
        s.slashOverrideUntil = freshUntil;
        parentWin.__ps.postNavigateBlurUntil = 0; // consume the flag

        psLog('runPostNavigateCleanup — freshUntil set, attaching focus listener');

        // BC may have already focused a field before this cleanup ran — blur it now.
        var already = parentDoc.activeElement;
        psLog('runPostNavigateCleanup — activeElement at cleanup time:', already ? already.tagName : 'none', already ? (already.id || already.className || '') : '');
        if (already && already !== searchInput && isEditable(already) && !s.isVisible) {
            psLog('runPostNavigateCleanup — blurring already-focused element immediately');
            already.blur();
        }

        // Then listen for any subsequent auto-focus BC fires during async page rendering.
        var blurOnFocus = function (e) {
            if (s.isVisible) return; // PS overlay is open — don't interfere
            if (!e.target || e.target === searchInput) return;
            if (!isEditable(e.target)) return;
            if (Date.now() >= freshUntil) {
                psLog('post-navigate blur listener — window expired, removing listener');
                parentWin.removeEventListener('focus', blurOnFocus, true);
                return;
            }
            psLog('post-navigate blur — focus event on', e.target.tagName, e.target.id || e.target.className || '', '— blurring');
            e.target.blur();
        };
        parentWin.addEventListener('focus', blurOnFocus, true);

        parentWin.setTimeout(function () {
            psLog('runPostNavigateCleanup — 1525ms cleanup, removing focus listener');
            parentWin.removeEventListener('focus', blurOnFocus, true);
            if (s.slashOverrideUntil === freshUntil) s.slashOverrideUntil = 0;
        }, 1525);
    }

    // ── Date / Time results ────────────────────────────────────────────────
    var DATE_QUERIES = { 'date': true, 'current date': true, 'today': true, "today's date": true };
    var TIME_QUERIES = { 'time': true, 'current time': true, 'now': true };

    function tryDateTimeResult(q) {
        var lower = q.toLowerCase();
        if (DATE_QUERIES[lower]) return { subtype: 'date' };
        if (TIME_QUERIES[lower]) return { subtype: 'time' };
        return null;
    }

    function formatDate(d) {
        return d.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });
    }

    function formatTime(d) {
        return d.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
    }

    function renderDateTimeResult(subtype) {
        clearClockInterval();
        var now = new Date();
        var title    = subtype === 'date' ? formatDate(now) : formatTime(now);
        var subtitle = subtype === 'date' ? "Today's date" : 'Live clock';
        var icon     = subtype === 'date' ? iconCalendar() : iconClock();

        var fakeResult = { type: 'DateTime', subtype: subtype, id: subtype, title: title, subtitle: subtitle };
        s.results = [fakeResult];
        s.selectedIndex = 0;
        setStatus('');

        resultsContainer.innerHTML =
            '<div class="ps-group">' +
            '<div class="ps-group-header">' + (subtype === 'date' ? 'Date' : 'Time') + '</div>' +
            '<div class="ps-result ps-selected" data-index="0">' +
            '<div class="ps-result-icon">' + icon + '</div>' +
            '<div class="ps-result-body">' +
            '<div class="ps-result-title" id="ps-datetime-display">' + esc(title) + '</div>' +
            '<div class="ps-result-sub">' + esc(subtitle) + '</div>' +
            '</div>' +
            '</div>' +
            '</div>';

        if (subtype === 'time') {
            s.clockInterval = parentWin.setInterval(function () {
                var el = parentDoc.getElementById('ps-datetime-display');
                if (!el) { clearClockInterval(); return; }
                el.textContent = formatTime(new Date());
            }, 1000);
        }
    }

    // ── Client-side calculator ─────────────────────────────────────────────
    // Evaluates basic arithmetic (+ - * / ( ) %) entirely in the browser.
    // Returns a formatted result string, or null if the query isn't a
    // recognisable expression.  We use this to skip the AL invoke entirely
    // for calc queries — avoiding the BC filter engine treating '*' and '/'
    // as wildcards and causing the server to hang.
    //
    // Percentage forms supported:
    //   "92% of 10"     → (92/100)*10  = 9.2
    //   "10% of 250"    → (10/100)*250 = 25
    //   "10 + 15%"      → 10+(15/100)  = 10.15
    //   "200 * 50%"     → 200*(50/100) = 100
    //   "20%"           → (20/100)     = 0.2
    //   "92 percent of 10"              same as above
    function tryCalcResult(q) {
        var expr = q.trim();

        // Normalise percentage expressions before the arithmetic whitelist check.
        if (/\d\s*%|\bpercent\b/i.test(expr)) {
            // "percent" → "%"
            expr = expr.replace(/\bpercent\b/gi, '%');
            // "X% of Y"  →  "(X/100)*Y"
            expr = expr.replace(/(\d+(?:\.\d+)?)\s*%\s*of\s+/gi, '($1/100)*');
            // "X + Y%"  →  "(X*(1+Y/100))"  — "increase X by Y%"
            expr = expr.replace(/(\d+(?:\.\d+)?)\s*\+\s*(\d+(?:\.\d+)?)\s*%/g, '($1*(1+$2/100))');
            // "X - Y%"  →  "(X*(1-Y/100))"  — "decrease X by Y%"
            expr = expr.replace(/(\d+(?:\.\d+)?)\s*-\s*(\d+(?:\.\d+)?)\s*%/g, '($1*(1-$2/100))');
            // remaining "N%"  →  "(N/100)"
            expr = expr.replace(/(\d+(?:\.\d+)?)\s*%/g, '($1/100)');
        }

        // Must contain at least one arithmetic operator and at least one digit.
        if (!/[+\-*/()]/.test(expr)) return null;
        if (!/\d/.test(expr)) return null;

        // After stripping spaces, allow only digits, operators, dot, parens.
        var clean = expr.replace(/\s+/g, '');
        if (!/^[\d+\-*/.()]+$/.test(clean)) return null;

        // Must look like a binary expression (digit adjacent to operator),
        // not just a bare sign or a lone decimal point.
        if (!/\d[+\-*/()]|[+\-*/()\d]\d/.test(clean)) return null;

        try {
            // eslint-disable-next-line no-new-func
            var result = new Function('return (' + clean + ')')();
            if (typeof result !== 'number' || !isFinite(result)) return null;
            // Trim floating-point noise (e.g. 0.1+0.2 → 0.3 not 0.30000000000000004).
            return parseFloat(result.toPrecision(12)).toString();
        } catch (e) {
            return null;
        }
    }

    function normalizeQuery(q) {
        return (q || '').trim().toLowerCase().replace(/\s+/g, ' ');
    }

    function cacheGet(query) {
        var cache = parentWin.__ps && parentWin.__ps.cache;
        var key = normalizeQuery(query);
        if (!cache || key.length < 2) return null;
        if (!Object.prototype.hasOwnProperty.call(cache.map, key)) return null;
        return cache.map[key];
    }

    function cachePut(query, data) {
        var cache = parentWin.__ps && parentWin.__ps.cache;
        var key = normalizeQuery(query);
        if (!cache || key.length < 2) return;
        if (!Object.prototype.hasOwnProperty.call(cache.map, key)) {
            cache.keys.push(key);
            if (cache.keys.length > CACHE_MAX) delete cache.map[cache.keys.shift()];
        }
        cache.map[key] = data;
    }

    function findBestPrefixCacheEntry(query) {
        var cache = parentWin.__ps && parentWin.__ps.cache;
        var key = normalizeQuery(query);
        var i, cachedKey;

        if (!cache || key.length < 3) return null;

        for (i = cache.keys.length - 1; i >= 0; i -= 1) {
            cachedKey = cache.keys[i];
            if ((cachedKey.length < key.length) && (key.indexOf(cachedKey) === 0)) {
                return { key: cachedKey, data: cache.map[cachedKey] || [] };
            }
        }

        return null;
    }

    function matchesCachedResult(result, query) {
        var key = normalizeQuery(query);
        var tokens = key ? key.split(' ') : [];
        var haystack = normalizeQuery(
            (result.id || '') + ' ' +
            (result.title || '') + ' ' +
            (result.subtitle || '') + ' ' +
            (result.type || '')
        );

        if (!tokens.length || !haystack) return false;
        return tokens.every(function (token) {
            return haystack.indexOf(token) >= 0;
        });
    }

    function getPrefixPreview(query) {
        var prefixEntry = findBestPrefixCacheEntry(query);
        var filtered;

        if (!prefixEntry) return null;

        filtered = prefixEntry.data.filter(function (result) {
            return matchesCachedResult(result, query);
        });

        if (!filtered.length) return null;
        return filtered;
    }

    function getDebounceMs(query) {
        var normalized = normalizeQuery(query);
        var previous = s.lastInputQuery || '';

        if (previous && normalized.length > previous.length && normalized.indexOf(previous) === 0) {
            return DEBOUNCE_FAST_MS;
        }

        return DEBOUNCE_NORMAL_MS;
    }

    function onInput() {
        parentWin.clearTimeout(debounceTimer);
        parentWin.clearTimeout(s.searchTimeoutTimer);
        parentWin.clearTimeout(s.loadingTimer);
        clearClockInterval();

        var q = searchInput.value.trim();
        var normalizedQ = normalizeQuery(q);

        if (q.length === 0) {
            s.lastInputQuery = '';
            setStatus('');
            renderEmpty();
            return;
        }
        if (q.length < 2) {
            s.lastInputQuery = normalizedQ;
            setStatus('');
            renderEmpty();
            return;
        }

        // Instant client-side date/time — no debounce or AL roundtrip needed.
        var dtResult = tryDateTimeResult(q);
        if (dtResult) {
            renderDateTimeResult(dtResult.subtype);
            return;
        }

        // Serve from cache if this exact query was seen before.
        var cachedResults = cacheGet(q);
        if (cachedResults) {
            s.lastInputQuery = normalizedQ;
            renderResults(cachedResults);
            return;
        }

        var prefixPreview = getPrefixPreview(q);
        if (prefixPreview) {
            renderResults(prefixPreview);
        }

        var debounceMs = getDebounceMs(q);
        s.lastInputQuery = normalizedQ;

        debounceTimer = parentWin.setTimeout(function () {
            var requestId = s.inflightRequestId + 1;
            s.inflightQuery = normalizedQ;
            s.inflightRequestId = requestId;

            // Evaluate arithmetic expressions client-side so we never send
            // queries containing '*' or '/' to the AL filter engine (which
            // treats them as wildcards and causes the server to hang).
            var calcResult = tryCalcResult(q);
            if (calcResult !== null) {
                s.inflightQuery = null;
                s.inflightRequestId = 0;
                renderResults([{
                    type: 'Calculator',
                    id: 'calc',
                    title: calcResult,
                    subtitle: q,
                    score: 200
                }]);
                return;
            }

            // When the previous state was "No results", defer the loading
            // indicator slightly so quick empty responses do not flash.
            if (s.results.length === 0 && resultsContainer &&
                resultsContainer.textContent.indexOf('No results found') >= 0) {
                s.loadingTimer = parentWin.setTimeout(function () {
                    if (s.inflightRequestId === requestId && s.inflightQuery === normalizedQ) {
                        showLoading();
                    }
                }, 180);
            } else {
                showLoading();
            }

            parentWin.__ps.invoke('OnSearch', [q]);

            s.searchTimeoutTimer = parentWin.setTimeout(function () {
                if (s.inflightRequestId !== requestId || s.inflightQuery !== normalizedQ) return;

                s.inflightQuery = null;
                s.inflightRequestId = 0;
                s.loadingTimer = null;
                hideLoadingIndicator();
                resultsContainer.innerHTML =
                    '<div class="ps-error-msg">' + iconError() +
                    ' Search timed out. Try refreshing the page.</div>';
                setStatus('');
            }, 8000);
        }, debounceMs);
    }

    function onInputNav(e) {
        if (e.key === 'ArrowDown')  { e.preventDefault(); moveSelection(1); }
        if (e.key === 'ArrowUp')    { e.preventDefault(); moveSelection(-1); }
        if (e.key === 'Enter')      { e.preventDefault(); activateSelected(); }
    }

    // ── Show / Hide ────────────────────────────────────────────────────────
    // Always re-query the DOM so these functions remain correct even when
    // invoked via parentWin.__ps.doShow / doHide after an addin reload.
    // IMPORTANT: do NOT call registerInvokeBridge() here — this function may
    // be called via doShow from a closure whose iframe has already unloaded,
    // in which case Microsoft.Dynamics.NAV would be dead.  The invoke bridge
    // is managed entirely by init() + bindEvents() unload restore.
    function show() {
        psLog('show() called — addin:', _addinId, '| s.isVisible:', s.isVisible);
        if (s.isVisible) return;
        var overlayEl = parentDoc.getElementById('ps-overlay');
        var inputEl   = parentDoc.getElementById('ps-input');
        psLog('show() — overlayEl:', overlayEl ? 'found' : 'MISSING', '| inputEl:', inputEl ? 'found' : 'MISSING');
        if (!overlayEl || !inputEl) return;
        // Refresh module-level refs so helpers (renderEmpty, setStatus, etc.)
        // use live DOM nodes regardless of which closure owns doShow.
        overlay          = overlayEl;
        searchInput      = inputEl;
        resultsContainer = parentDoc.getElementById('ps-results');
        statusEl         = parentDoc.getElementById('ps-status');
        // Re-attach input/backdrop handlers using THIS closure's functions.
        // The sub-page addin's unload handler will have removed them; doing
        // remove+add is idempotent if they were never removed.
        var backdrop = parentDoc.getElementById('ps-backdrop');
        inputEl.removeEventListener('input',   onInput);
        inputEl.addEventListener   ('input',   onInput);
        inputEl.removeEventListener('keydown', onInputNav);
        inputEl.addEventListener   ('keydown', onInputNav);
        if (backdrop) {
            backdrop.removeEventListener('click', hide);
            backdrop.addEventListener   ('click', hide);
        }
        s.isVisible = true;
        s.results = [];
        s.selectedIndex = -1;
        s.inflightQuery = null;
        s.inflightRequestId = 0;
        s.lastInputQuery = '';
        inputEl.value = '';
        setStatus('');
        renderEmpty();
        overlayEl.classList.add('ps-visible');
        parentWin.setTimeout(function () { inputEl.focus(); }, 30);
    }

    function hide() {
        psLog('hide() called — addin:', _addinId, '| s.isVisible:', s.isVisible);
        if (!s.isVisible) return;
        var overlayEl = parentDoc.getElementById('ps-overlay');
        var inputEl   = parentDoc.getElementById('ps-input');
        s.isVisible = false;
        parentWin.clearTimeout(debounceTimer);
        parentWin.clearTimeout(s.searchTimeoutTimer);
        clearClockInterval();
        s.inflightQuery = null;
        s.inflightRequestId = 0;
        hideLoadingIndicator();
        if (overlayEl) overlayEl.classList.remove('ps-visible');
        if (inputEl) inputEl.blur();
    }

    function clearClockInterval() {
        if (s && s.clockInterval) {
            parentWin.clearInterval(s.clockInterval);
            s.clockInterval = null;
        }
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
        var modal = parentDoc.getElementById('ps-modal');
        if (modal) modal.classList.add('ps-searching');
        // If results are already visible keep them — only show the full
        // spinner placeholder when the results area is otherwise empty.
        if (s.results.length > 0) return;
        if (resultsContainer.querySelector('.ps-loading')) return;
        resultsContainer.innerHTML =
            '<div class="ps-loading"><div class="ps-spinner"></div>Searching\u2026</div>';
    }

    function hideLoadingIndicator() {
        var modal = parentDoc.getElementById('ps-modal');
        if (modal) modal.classList.remove('ps-searching');
    }

    function renderResults(data) {
        hideLoadingIndicator();
        parentWin.clearTimeout(s.searchTimeoutTimer);
        var previousResults = s.results.slice();
        var previousSelectedIndex = s.selectedIndex;
        s.mouseMoved = false; // ignore any hover until the mouse physically moves

        if (data.length === 0) {
            s.results = [];
            s.selectedIndex = -1;
            setStatus('No results');
            resultsContainer.innerHTML =
                '<div class="ps-empty">' + iconEmpty() + ' No results found</div>';
            return;
        }

        setStatus(data.length + ' result' + (data.length !== 1 ? 's' : ''));

        var order = [
            'Calculator',
            'Action',
            'Navigation',
            'Report',
            'Customer', 'Vendor', 'Item', 'Contact',
            'SalesOrder', 'PurchaseOrder', 'SalesInvoice', 'PurchaseInvoice',
            'PostedSalesCreditMemo', 'PostedSalesShipment',
            'PostedPurchaseReceipt', 'PostedPurchaseCreditMemo',
            'TransferOrder',
            'GLAccount', 'BankAccount', 'Job', 'Employee', 'FixedAsset', 'Resource'
        ];
        var typeLabel = {
            Calculator: 'Calculator',
            Action: 'Actions',
            Navigation: 'Go to Page',
            Report: 'Reports',
            Customer: 'Customers', Vendor: 'Vendors', Item: 'Items', Contact: 'Contacts',
            SalesOrder: 'Sales Orders', PurchaseOrder: 'Purchase Orders',
            SalesInvoice: 'Sales Invoices', PurchaseInvoice: 'Purchase Invoices',
            PostedSalesCreditMemo: 'Posted Sales Credit Memos',
            PostedSalesShipment: 'Posted Sales Shipments',
            PostedPurchaseReceipt: 'Posted Purchase Receipts',
            PostedPurchaseCreditMemo: 'Posted Purchase Credit Memos',
            TransferOrder: 'Transfer Orders',
            GLAccount: 'G/L Accounts', BankAccount: 'Bank Accounts', Job: 'Projects / Jobs',
            Employee: 'Employees', FixedAsset: 'Fixed Assets', Resource: 'Resources'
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
        s.selectedIndex = resolveSelectedIndex(previousResults, s.results, previousSelectedIndex);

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
        return '<div class="ps-result' + (idx === s.selectedIndex ? ' ps-selected' : '') + '" data-index="' + idx + '">' +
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

    function resolveSelectedIndex(previousResults, nextResults, previousSelectedIndex) {
        var previousResult, previousKey, i;

        if (!nextResults.length) return -1;
        if (previousSelectedIndex < 0 || previousSelectedIndex >= previousResults.length) return 0;

        previousResult = previousResults[previousSelectedIndex];
        previousKey = rKey(previousResult);
        for (i = 0; i < nextResults.length; i += 1) {
            if (rKey(nextResults[i]) === previousKey) return i;
        }
        if (previousSelectedIndex < nextResults.length) return previousSelectedIndex;
        return nextResults.length - 1;
    }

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
        var nextIndex = s.selectedIndex + delta;
        if (nextIndex < 0) nextIndex = 0;
        if (nextIndex >= s.results.length) nextIndex = s.results.length - 1;
        setSelected(nextIndex);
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
        if (r.type === 'DateTime') return; // display-only, no navigation
        var postNavigateUntil = Date.now() + 1500;
        if (parentWin.__ps) {
            parentWin.__ps.postNavigateBlurUntil = postNavigateUntil;
        }
        s.slashOverrideUntil = postNavigateUntil;

        // Optimistically update recent searches in JS so ControlReady can skip
        // the IsolatedStorage read on the next page load (SingleInstance codeunit
        // guards the AL side; this keeps the JS state in sync without a roundtrip).
        var q = searchInput ? searchInput.value.trim() : '';
        if (q.length >= 2) {
            var qLower = q.toLowerCase();
            s.recentSearches = [q]
                .concat(s.recentSearches.filter(function (x) { return x.toLowerCase() !== qLower; }))
                .slice(0, 8);
        }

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
    function iconCalendar() {
        return '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>';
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
        Action:          '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="16"/><line x1="8" y1="12" x2="16" y2="12"/></svg>',
        Report:          '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="20" x2="18" y2="10"/><line x1="12" y1="20" x2="12" y2="4"/><line x1="6" y1="20" x2="6" y2="14"/></svg>',
        Employee:        '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>',
        FixedAsset:      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/></svg>',
        Resource:        '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/><path d="m3.3 7 8.7 5 8.7-5"/><path d="M12 22V12"/></svg>',
        Calculator:      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="2" width="16" height="20" rx="2"/><line x1="8" y1="6" x2="16" y2="6"/><line x1="16" y1="14" x2="16" y2="14.01"/><line x1="12" y1="14" x2="12" y2="14.01"/><line x1="8" y1="14" x2="8" y2="14.01"/><line x1="16" y1="18" x2="16" y2="18.01"/><line x1="12" y1="18" x2="12" y2="18.01"/><line x1="8" y1="18" x2="8" y2="18.01"/><line x1="16" y1="10" x2="16" y2="10.01"/><line x1="12" y1="10" x2="12" y2="10.01"/><line x1="8" y1="10" x2="8" y2="10.01"/></svg>',
        PostedSalesCreditMemo: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="9" y1="15" x2="15" y2="15"/></svg>',
        PostedSalesShipment: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="3" width="15" height="13"/><polyline points="16 8 20 8 23 11 23 16 16 16"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/></svg>',
        PostedPurchaseReceipt: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="1" y="3" width="15" height="13"/><polyline points="16 8 20 8 23 11 23 16 16 16"/><circle cx="5.5" cy="18.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/></svg>',
        PostedPurchaseCreditMemo: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="9" y1="15" x2="15" y2="15"/></svg>',
        TransferOrder:   '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><polyline points="17 1 21 5 17 9"/><path d="M3 11V9a4 4 0 0 1 4-4h14"/><polyline points="7 23 3 19 7 15"/><path d="M21 13v2a4 4 0 0 1-4 4H3"/></svg>',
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
        parentWin.clearTimeout(s.loadingTimer);
        s.loadingTimer = null;

        // Discard late responses that arrived after the user changed the query.
        var currentQ = searchInput ? normalizeQuery(searchInput.value) : '';
        if (s.inflightQuery !== null && s.inflightQuery !== currentQ) {
            s.inflightQuery = null;
            s.inflightRequestId = 0;
            return;
        }

        var cacheKey = s.inflightQuery || currentQ;
        s.inflightQuery = null;
        s.inflightRequestId = 0;

        cachePut(cacheKey, data);

        renderResults(data);
    };

    window.SetRecentSearches = function (json) {
        if (!parentWin.__ps) parentWin.__ps = {};
        try { s.recentSearches = JSON.parse(json); } catch (e) { s.recentSearches = []; }
        s.recentSearchesLoaded = true;
        if (s.isVisible && searchInput && searchInput.value.trim() === '') renderEmpty();
    };

    window.ShowSearch = function () { show(); };
    window.HideSearch = function () { hide(); };

    window.SetSearchQuery = function (query) {
        if (searchInput) {
            searchInput.value = query;
            onInput();
            searchInput.focus();
        }
    };

    // ── Init ───────────────────────────────────────────────────────────────
    if (parentDoc.readyState === 'loading') {
        parentDoc.addEventListener('DOMContentLoaded', init);
    } else {
        init();
    }
})();
