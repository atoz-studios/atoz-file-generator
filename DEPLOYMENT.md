# AtoZ File Generator – App & Deployment Guide

Everything needed to understand, run, deploy and hand over the **AtoZ File Generator** used by
AtoZ Studio / Arihant Saree Centre (Chickpet, Jayanagar) and Jineshwar Fashion (wholesale).

- **Live app:** https://atoz-file-generator.web.app
- **Firebase project:** `atoz-file-generator` (console: https://console.firebase.google.com/project/atoz-file-generator/overview)
- **Owner account:** `atozstudio0000@gmail.com` (the only account that can manage access, erase memory and delete stock-verification reports)
- **App version in this repo:** v120 (Dec 2026)

---

## 1. Repository layout

This repo is a straight copy of the two folders that live on the shop laptop in `C:\Users\Jatin\Documents\`.
Nothing is ignored (no `.gitignore`) so the folders can be transferred as they are.

```
AtoZ-File-Generator-Online/        ← ONLINE version (Firebase Hosting + Firestore)
  public/
    index.html                     ← the whole app (single HTML file, ~440 KB)
    fb.js                          ← Firebase JS SDK bundle (Auth + Firestore), loaded by index.html
    firebase-config.js             ← Firebase web config + OWNER_EMAIL
  firebase.json                    ← Hosting config (public dir, no-cache headers) + rules file
  .firebaserc                      ← default project = atoz-file-generator
  firestore.rules                  ← Firestore security rules (who may read / write)
  Deploy_to_Firebase.bat           ← one-click deploy of the app (Hosting)
  Deploy_Security_Rules.bat        ← one-click deploy of firestore.rules
  deploy-log.txt                   ← output of the last deploy
  .firebase/hosting.*.cache        ← Firebase CLI upload cache (safe to delete)
  AtoZ_logo_black_white.png        ← logo source (the app embeds its own copy as base64)
  README.txt                       ← short owner notes

Arihant-Product-Builder/           ← LOCAL / offline version (runs only on this computer)
  index.html                       ← same app, without the Firebase scripts
  server.ps1                       ← tiny PowerShell web server on http://localhost:8090
  Start_App.bat                    ← double-click to start the local app
  README.txt
```

The two `index.html` files are identical except that the online one has two extra lines:

```html
<script src="fb.js"></script>
<script src="firebase-config.js"></script>
```

**Rule when editing:** apply every change to *both* files (online `public/index.html` and local `index.html`).

---

## 2. What the app does (feature map)

Home screen tiles:

| Tile | What it does |
|---|---|
| **1 · Product Excel** | Upload the **Input File** (design list) → makes **ProductExcelFormate** (POS import), **AtoZ Bulk file** (website, `.xlsx`, sheet `Products`) and **Wholesale Bulk file**. Checks errors, duplicates (already-uploaded item codes → Update / Remove), saves every product to Product memory. Also prints barcodes for the batch. |
| **★ Product memory** | Every product ever made (searchable). Download designs back as an Input File (edit & re-upload), delete designs (owner / "can delete" accounts), backup / restore. |
| **⚙ Column connections** | Which Input File field / calculation fills each column of each output file, plus "Change values" translations (e.g. Sub Category `SHAPEWEARS` → `Shapewears`). Custom input columns can be added. |
| **2 · Barcode labels** | 50 × 40 mm labels, 2-across roll (TSC 203 dpi). Retail labels per shop (Jayanagar / Chickpet / Arihant), wholesale labels, **Wholesale General** labels (no barcode). Prints colour-wise; asks "Separate by colour" (empty sticker after odd colours) or "Print continuously". |
| **3 · Stock verification** | Pick branch → upload all-stock file → scan (several devices at once) → report (LOSS / STOCK MISTAKE) → correction file. Owner-only delete. |
| **4 · Photo links** | Upload an AtoZ Bulk file → take photos item by item → uploads to **ImgBB** (queue + key rotation) → file comes back with `image_url…image_url_5` filled. |
| **5 · File converter** | Material inward ⇄ Stock transfer; Input File → Material inward + 3 Stock transfer files; Product Detail file → Jayanagar selling price (only changed rows); AtoZ Bulk → fill `mf_code` (PT No.) + `cost_price` (PG No.). |
| **6 · Recent downloads** | Every file made, grouped by section (Product Excel / File converter / Other). Product Excel groups include the uploaded Input File. "Earlier uploads" rebuilds files for older uploads from Product memory. Stored per device (IndexedDB, last 40 groups). |

### 2.1 Input File columns (template downloaded from the app)

`Design No., Sub Brand, Colors (Seperated by ,), Size(Seperated by ,), Pattern, HSN, Sub Category,
Qty (Jayanagar), Qty (Chickpet), Qty (Arihant), Wholesale Qty, Wholesale General, SP (Percentage),
Selling Price (optional), Jayanagar SP (Percentage), Jayanagar Selling Price (optional), PG No. (optional),
PT No. (optional), Purchase (Percentage) (optional), Purchase Price (optional), Theme Template (optional),
Work (optional), Sleeve (optional), Brand (optional), Weight (optional)` + any custom columns.

Dropdowns in the template: Sub Category, Theme Template, Work, **Brand** (`Desi Girl, A to Z Studio, SFT, Simran, Advi, Choli`).
The Colors column is formatted as Text so codes keep their leading zeros.

### 2.2 Business rules (as implemented)

**Item code (SKU)** = Design No. + 3-digit colour code + first number of the size, e.g. `700065` + `001` + `36` = `70006500136`.
- Colours can be written as name, code, or `Name (code)` e.g. `White (025)`. Codes come from the 🎨 Colour codes list (107 shade-card colours + `049 Multi`). Fuzzy spelling is corrected with a warning; Excel-mangled codes are repaired.
- **Pattern** column: number of the pattern (1 = original, 2, 3…) → `01`, `02`… appended to the item code. Empty / 0 = no pattern. Same design + same colour + exactly the same Size cell + same (or empty) pattern → error.
- **STRECH WEAR** sub category: colours are free names (codes give an error); the item code uses a 3-digit **running number** per colour within the design (`001`, `002`…), kept on re-upload when written as `Wine Red (001)`.

**Prices**
- Tag (wholesale price without GST) from the Sub Brand cost code: `T1 I2 S3 H4 U5 N6 Y7 L8 O9 M0` (e.g. ISM = 230).
- **Chickpet / Arihant SP** from SP % (max 100) rounded: ≤ +10 over the hundred → previous …99; +11…+65 → …49; > +65 → …99 (e.g. 340 → 349, 366 → 399, 310 → 299). Typed Selling Price is used exactly.
- **Jayanagar SP** from Jayanagar SP % (max 100, rounded …49 if ≤ +20, else …99) or typed; must be ≥ Chickpet SP (error otherwise).
- **MRP** (one for all shops): Jayanagar price given → round up to …99 of max(JSP, SP) × 1.30; else SP × 1.50.
- **Wholesale** = Tag + GST. Wholesale file purchase price = wholesale − 7 %.
- **PG No.** = round(purchase × 3 + 650) followed by 3 digits from the design no.; purchase = Purchase Price column, else Tag × (1 + Purchase %), default −20 %.
- GST rates come from the HSN list (e.g. 5 % up to ₹2,500, 18 % above). HSN `61081920` (shapewear) is added automatically.

**Names:** Product Name = Print Name = `Design No. + Sub Brand` for every variant; colour/size go in the Variant.

**AtoZ Bulk file** (27 columns, matches the website template): `sku_code, design_no, color, image_url…image_url_5,
Category (Collection), Sub-category (Work), Brand, title, mrp, sp (= Jayanagar SP), wholesale_price (= Tag),
cost_price (= PG No.), mf_code (= PT No.), description, Sleeves, size, Qty (= Wholesale Qty), Weight (g),
theme_template (blank for Default product), wholesale_code (= Sub Brand), hsn_code, wholesale_visible = false, shopify_visible = false`.

**Labels:** retail line above the barcode `ISM / Red`, where the separator marks the shop: Jayanagar `/`, Chickpet `|`, Arihant `_`.
Wholesale label: colour + size above the barcode, bottom-left code `10 + SP + 02`. Wholesale General: no barcode, Sub Brand big, size, PG/PT, `10…02` code, design no.; qty per size.

---

## 3. Data & storage

### 3.1 Online (Firestore, project `atoz-file-generator`)

| Path | Content |
|---|---|
| `designs/{designKey}` | One doc per design: `items` map `{ itemCode: product }` (prices, PG/PT, shop qty, sleeve, brand, weight, file name, first/last dates…) |
| `lists/main` | Shared settings: sub categories, colour codes, themes, works, HSN list, settings (incl. ImgBB keys), column mapping, custom inputs, label config |
| `lists/pjindex`, `lists/pj_*` | Photo-link jobs |
| `lists/sv*`, `lists/svindex` | Stock verification sessions / reports (per-device count docs `svs_*`) |
| `lists/deleted` | Deleted design keys (so other devices drop them) |
| `settings/access` | `emails` (approved Google accounts), `deleters` (accounts allowed to delete designs) |
| `meta/sync` | "Memory erased" signal (owner only) |

Security rules: see `firestore.rules`. Sign-in is Google only; only the owner and accounts listed in `settings/access.emails` can read/write.
Approve accounts inside the app: home screen → **Who can use the app**.

### 3.2 On each device (browser)

- **IndexedDB:** `arihantProductBuilder` (Product memory cache), `atozRecent` (Recent downloads – files stored per device), `atozPhotoQueue` (pending photo uploads), `atozStockVerify`, `atozBarTender`.
- **localStorage** keys `arihantProductBuilder.*` (settings, colour codes, HSN, mapping, label config, sub categories, themes, works) and `atoz.*` (photo jobs, stock-verification branches).
- The **local version** keeps everything only in the browser at `http://localhost:8090` – always use the same browser and port. Back it up from Product memory → Add old files / backup.

### 3.3 External services

- **Firebase Hosting + Firestore + Auth (Google)** – free Spark plan is enough.
- **ImgBB** image hosting for Photo links. 4 API keys are rotated automatically (stored in the app settings, `settings.imgbbKey`; defaults are also written in `index.html`). Rate limits back off automatically; "↻ Retry now" forces a retry.

> ⚠️ This repo is pushed **without a .gitignore, for a transfer**. It therefore contains the Firebase web config (`firebase-config.js` – a public web key, protected by `firestore.rules`) and the ImgBB API keys inside `index.html`. Keep the repo **private**, and rotate the ImgBB keys (imgbb.com → API) if it is ever made public.

---

## 4. Running the app

### 4.1 Online
Open https://atoz-file-generator.web.app → **Sign in with Google**. Unapproved accounts see a "not allowed yet" message until the owner adds them.

### 4.2 Local (offline, this computer only)
1. Double-click `Arihant-Product-Builder\Start_App.bat`.
2. A black PowerShell window starts the server (`server.ps1`) and opens http://localhost:8090/ . Keep the window open; close it to stop.
3. Port 8090 is fixed because local data is tied to that address (if busy it falls back to 8091–8110 with a warning).

No install, no admin rights and no internet needed for the local version.

---

## 5. Deployment (online version)

### 5.1 Requirements (once per computer)
- **Node.js LTS** (https://nodejs.org). The deploy scripts use `npx firebase-tools@latest`, so no global install is needed.
- A Google account that is an **Owner/Editor** of the Firebase project `atoz-file-generator` (currently `atozstudio0000@gmail.com`).

### 5.2 Deploy the app (Hosting) – after every app change
1. Put the new `index.html` into `AtoZ-File-Generator-Online\public\`.
2. Double-click **`Deploy_to_Firebase.bat`**.
   - First time: a browser opens to sign in to Firebase (`firebase login`).
   - It runs `firebase deploy --only hosting --non-interactive` and saves the output to `deploy-log.txt`.
3. Wait for **"Deploy complete!"** and the Hosting URL.
4. Refresh: laptop **Ctrl+F5**; phones open `https://atoz-file-generator.web.app/?v=<version>` once.
   (`firebase.json` sends `Cache-Control: no-cache` for every file, so normal reloads pick up new versions.)

Command-line equivalent:
```bash
cd AtoZ-File-Generator-Online
npx -y firebase-tools@latest login
npx -y firebase-tools@latest deploy --only hosting
```

### 5.3 Deploy the security rules – only when `firestore.rules` changes
Double-click **`Deploy_Security_Rules.bat`** (runs `firebase deploy --only firestore:rules`).

### 5.4 Update the local version
Replace `Arihant-Product-Builder\index.html` with the new local file and reload http://localhost:8090 (Ctrl+F5). Nothing to deploy.

### 5.5 Moving to a new Firebase project (transfer)
1. Firebase console → **Add project** → enable **Authentication → Google**, **Firestore** (production mode) and **Hosting**.
2. Authentication → Settings → **Authorized domains**: add the new `*.web.app` domain (and any custom domain).
3. Project settings → Your apps → **Web app** → copy the config into `public/firebase-config.js`; set `window.OWNER_EMAIL`.
4. Change the owner e-mail in `firestore.rules` (`isOwner()`), and the project id in `.firebaserc`.
5. Deploy rules (5.3) and hosting (5.2).
6. Data: in the old app → Product memory → **Download backup**; in the new app (signed in as owner) → **Restore backup**. Lists/settings travel with the backup; photo jobs, stock verification and Recent downloads do not.

### 5.6 Custom domain (optional)
Firebase console → Hosting → **Add custom domain** → follow the DNS steps, then add the domain to Authentication → Authorized domains.

---

## 6. Owner / admin tasks

- **Approve users:** home → *Who can use the app* → add Gmail address; tick **can delete** to allow design deletion.
- **Owner-only:** erase Product memory, delete stock-verification reports, change the access list.
- **Lists:** Sub categories, Colour codes, Themes, Works, HSN – edited on the Product Excel screen; shared to all users online.
- **Backups:** Product memory → Add old files / backup → Download backup (do this regularly).

---

## 7. Troubleshooting

| Problem | Fix |
|---|---|
| Phone shows an old version | Open `…web.app/?v=<version>`; check the deploy finished ("Deploy complete!" in `deploy-log.txt`). |
| "Not allowed" after sign-in | Owner adds the e-mail under *Who can use the app*. Rules must be deployed. |
| Photo links "Rate limit" / "Failed to fetch" | Wait (keys rotate with back-off) or press ↻ Retry now; add more ImgBB keys in settings. |
| Vasy: "You don't have permission to change the Price" on stock transfer | In File converter choose Price = Landing Cost or leave empty, or give the Vasy user price-change permission. |
| Local app shows no memory | Make sure it opened on port 8090 in the same browser as before. |
| Deploy script says Node.js missing | Install Node.js LTS and run the .bat again. |

---

## 8. Version history (recent)

- v120 – Brand dropdown in the Input File template.
- v119 – New 27-column AtoZ Bulk template (.xlsx): Brand, Sleeves, Qty (= Wholesale Qty), Weight (g); new Input File columns Sleeve / Brand / Weight.
- v116–v118 – Recent downloads (per device), sections, Input File kept, rebuild of earlier uploads from memory.
- v114–v115 – mf_code = PT No., cost_price = PG No.; AtoZ Bulk MF-code converter.
- v113 – Stock transfer price choice (Price / Landing Cost / empty).
- v108–v112 – STRECH WEAR free colour names with running numbers; colour codes shown in downloads (`White (025)`).
- v105–v107 – SP % max 100, Jayanagar ≥ Chickpet, same Product/Print name for variants, Jayanagar price converter, shopify_visible = false.
- v101–v104 – Chickpet SP rounding, pattern rules, colour-wise printing choice.
- v94–v100 – File converter (inward ⇄ stock transfer, Input File → inward + 3 transfers, product file → Jayanagar SP), pattern numbers.
