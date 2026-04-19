# PowerSearch for Business Central

Press `/` anywhere in Business Central to open a fast keyboard-driven search overlay. Find customers, vendors, items, orders, invoices, contacts, and more — without leaving whatever you're doing.

![PowerSearch overlay](docs/screenshot.png)

## What it does

The standard BC search is slow and requires a trip to a separate page. PowerSearch puts a Spotlight-style search box one keypress away. Results appear as you type, grouped by type, with the most relevant match pre-selected so you can just press Enter to navigate straight there.

**Keyboard shortcuts**

| Key | Action |
|-----|--------|
| `/` or `Ctrl+/` | Open search |
| `↑` / `↓` | Move through results |
| `Enter` | Open selected result |
| `Esc` | Close |

## What you can search

- Customers, vendors, items, contacts
- Sales orders, purchase orders
- Posted sales/purchase invoices and credit memos
- Posted shipments and receipts
- Transfer orders
- G/L accounts, bank accounts
- Projects / jobs, employees, fixed assets, resources
- Reports (Aged Accounts Receivable, Trial Balance, etc.)
- BC pages — jump straight to any list or setup page
- Quick actions — create a new sales order, customer, item, etc. without navigating first
- Calculator — type `=250*1.2` and get the answer inline
- Current date and time

## Setup

After installing the extension, search for **PowerSearch Setup** (or find it under Administration). From there you can toggle which entity types are included in results and set the maximum number of results returned per type.

## Architecture

The extension is a BC ControlAddin — a 1×1 px invisible iframe embedded in each role center. The iframe runs JavaScript that injects a fixed-position overlay into the BC shell document. This means the search UI sits outside the BC page frame, so it works the same way on every page without needing a page extension on each one.

When you type a query, JavaScript debounces the input and fires an AL event. The AL search engine filters records across the enabled entity types, scores them by relevance, and sends results back as JSON. Results are cached client-side so repeated queries are instant.

**Key files**

```
src/
  ControlAddins/PowerSearch.ControlAddin.al   — addin definition (events + procedures)
  Pages/PowerSearchPart.Page.al               — the 1×1 px part that hosts the addin
  Pages/PowerSearchSetup.Page.al              — admin setup page
  Codeunits/PowerSearchEngine.Codeunit.al     — search logic and scoring
  Codeunits/PowerSearchRecentSearches.al      — IsolatedStorage-backed recent searches
  PageExtensions/RoleCenterExt.PageExt.al     — embeds the part into built-in role centers
  PageExtensions/*.PageExt.al                 — adds the search addin to individual pages
  js/powerSearch.js                           — all client-side logic
```

## Adding role centers

The extension covers the main built-in BC role centers out of the box. If your users have a custom role center, add a page extension in `RoleCenterExt.PageExt.al`:

```al
pageextension 61563 "PS My Custom RC" extends "My Custom Role Center"
{
    layout
    {
        addfirst(rolecenter)
        {
            part(PowerSearchPart; "PS Part")
            {
                ApplicationArea = All;
            }
        }
    }
}
```

## Development

Built with AL (Business Central extension language) and vanilla JavaScript — no npm, no bundler.

Prerequisites: [AL Language extension](https://marketplace.visualstudio.com/items?itemName=ms-dynamics-smb.al) for VS Code, access to a BC sandbox or online environment.

Publish to your sandbox with `Ctrl+Shift+B` (AL: Publish) from VS Code.
