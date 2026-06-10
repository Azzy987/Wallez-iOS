# Wallez — Project Handoff

Use this document when switching from **S26 Ultra Wallpapers** to **Wallez**.  
It summarizes what is done, what is left, and what you must configure in **Firebase (backend)** vs **frontend (iOS app + admin panel)**.

---

## Quick reference

| Area | Project path |
|------|----------------|
| **iOS app** | `/Users/Azam/iOS Projects/Wallez/` |
| **Xcode project** | `Wallez.xcodeproj` |
| **App source** | `Wallez/` |
| **Central config** | `Wallez/Managers/AppConfig.swift` |
| **Firestore indexes** | `FIRESTORE_INDEXES.md` |
| **Admin panel** | `/Users/Azam/AndroidStudioProjects/Admin Panel/Wallez Admin Panel/` |
| **Legacy source (do not ship)** | `/Users/Azam/iOS Projects/S26 Ultra Wallpapers/` |

**Build status:** iOS project compiles successfully (`xcodebuild -scheme Wallez`).

---

## What has been done

### iOS app (Wallez)

- [x] Full app migrated from S26 Ultra Wallpapers (tabs, onboarding, paywall, ads, RevenueCat, favorites, detail/edit, etc.)
- [x] Rebranded user-facing strings to **Wallez** (removed Samsung / S26 / Ultra Wallpapers from UI)
- [x] Firestore paths centralized in `AppConfig.swift`:
  - Home wallpapers: `Wallez`
  - Trending: `TrendingWallpapers`
  - Banners: `Banners/WallezWallpapers/WallezBanners`
  - Users: `Users/WallezWallpapers/WallezIOSUsers/{uid}`
  - Search facets (1 read): `WallezFacets/metadata`
- [x] Wallpaper model supports `primaryCategory`, `categories[]`, `tags[]`, `colors[]`, `searchTokens[]`
- [x] Search UI from Walls Backup: `SearchScreen`, `FilteredWallpaperScreen`, tag/color models
- [x] Search button in top bar (`MainTabView`)
- [x] Categories tab shows **main** categories only (no Samsung brand tab)
- [x] Xcode SPM: Firebase, Google Sign-In, Google Mobile Ads, RevenueCat
- [x] Deployment target: iOS 16.0
- [x] Bundle ID: `com.droidates.Wallez`

### Admin panel (Lovable Wallpaper App Admin)

- [x] **Wallez (iOS)** in banner app selector + default subcollections (`WallezBanners`, etc.)
- [x] Categories save `name` field (fixes blank category titles in iOS)
- [x] `normalizeWallezWallpaperFields()` + `refreshWallezFacetsDocument()` on Wallez uploads
- [x] Dedicated **Wallez** upload path in `AddWallpaperForm.tsx` (no device series required)

---

## What is left (code / product)

These are **not** blockers to open the project, but you should finish them before App Store release.

### iOS app

- [x] Replace `GoogleService-Info.plist` with Firebase plist for **`com.droidates.Wallez`** (project: `wallez`)
- [ ] Create **RevenueCat** app + products matching `AppConfig`:
  - Entitlement: `Wallez Pro`
  - Product: `com.droidates.Wallez.lifetime`
  - Update `AppConfig.revenueCatAPIKey` if you use a new RC project
- [x] **AdMob**: Wallez app ID + ad unit IDs in `Info.plist` and `AdManager.swift`
- [ ] **App icon & screenshots** for App Store (Wallez branding)
- [ ] **Sign in with Apple** / Google OAuth: ensure client IDs match Wallez bundle ID in Firebase + Apple Developer
- [ ] Optional: add `tags` / `colors` input fields in admin UI (upload still works; facets can be rebuilt from collection)
- [ ] Optional: remove unused `SeriesFilterSheet` if you no longer need series filtering
- [ ] Run on a **physical device** and test: sign-in, favorites sync, downloads, paywall, ads

### Admin panel

- [ ] Add **Firestore category** document: `Categories/Wallez` with `categoryType: "brand"` and `name: "Wallez"` (required to select Wallez on upload)
- [ ] Add **main** style categories (Glass, Minimal, Depth, etc.) if not already in `Categories`
- [ ] Optional: add form fields for `tags` and `colors` on upload (hex format `0xFFRRGGBB` for colors)
- [ ] Optional: Paywall wallpapers admin page (`PaywallWallpapers` collection — iOS reads it but admin has no dedicated UI yet)

### App Store / legal

- [ ] App Store Connect app record for **Wallez**
- [ ] Privacy policy URL / support URL updated for Wallez
- [ ] Do **not** use “iOS 27” or “iOS” in the **app name** (subtitle/description is safer with neutral wording)
- [ ] Do **not** ship exact Apple official wallpapers without rights

---

## Backend (Firebase) — what you must do

Firebase project: **`wallez`** (dedicated Wallez project — iOS app + admin panel both use this).

### 1. Register the iOS app

1. Firebase Console → Project settings → Add app → **iOS**
2. Bundle ID: `com.droidates.Wallez`
3. Download **`GoogleService-Info.plist`** → replace `Wallez/GoogleService-Info.plist`

### 2. Collections & paths (create / use)

| Collection / path | Purpose |
|-------------------|---------|
| `Wallez/{wallpaperId}` | Home feed wallpapers |
| `TrendingWallpapers/{id}` | Trending tab (shared) |
| `Categories/{categoryId}` | Category list (`name`, `categoryType`, `thumbnail`, `subcategories`) |
| `Banners/WallezWallpapers/WallezBanners/{id}` | Home carousel |
| `Users/WallezWallpapers/WallezIOSUsers/{uid}` | Favorites + premium sync |
| `WallezFacets/metadata` | Precomputed tags/colors (1 document read) |
| `PaywallWallpapers/{id}` | Onboarding paywall images (`wallpaperUrl` field) |

### 3. Wallpaper document shape (`Wallez` collection)

Required / recommended fields:

```json
{
  "wallpaperName": "Glass Blue",
  "imageUrl": "https://...",
  "thumbnail": "https://...",
  "timestamp": "<Firestore Timestamp>",
  "downloads": 0,
  "views": 0,
  "primaryCategory": "Glass",
  "categories": ["Glass", "Blue"],
  "tags": ["glass", "blue", "minimal"],
  "colors": ["0xFF1E3A5F"],
  "searchTokens": ["glass", "blue", "minimal"],
  "exclusive": false,
  "depthEffect": false,
  "subCategory": "None",
  "source": ""
}
```

Admin upload runs `normalizeWallezWallpaperFields()` and `refreshWallezFacetsDocument()` automatically when brand is **Wallez**.

### 4. Category documents

Each category doc should include:

```json
{
  "name": "Glass",
  "categoryType": "main",
  "thumbnail": "https://...",
  "subcategories": ["Blue", "Dark", "Gradient"]
}
```

Also add brand category for uploads:

```json
{
  "name": "Wallez",
  "categoryType": "brand",
  "thumbnail": ""
}
```

Doc ID can match `name` (e.g. `Categories/Glass`, `Categories/Wallez`).

### 5. Composite indexes

Create indexes listed in **`FIRESTORE_INDEXES.md`** (or add when Firebase shows index errors in the Xcode console).

Common ones:

- `Wallez`: `primaryCategory` + `timestamp` DESC  
- `Wallez`: `categories` ARRAY_CONTAINS + `timestamp` DESC  
- `Wallez`: `tags` / `colors` ARRAY_CONTAINS + `timestamp` DESC  

### 6. Security rules

Review Firestore rules so:

- **Read** is allowed for wallpaper collections (or authenticated users, per your policy)
- **Write** is restricted to admin SDK / your backend only
- User docs under `Users/WallezWallpapers/WallezIOSUsers/{uid}`: user can read/write **only their** `uid`

### 7. Optional: migrate data from Samsung

If you want existing wallpapers in the new app:

- Copy documents from `Samsung` → `Wallez` (script or export/import)
- Transform `category` string → `primaryCategory` + `categories[]`
- Run admin `refreshWallezFacetsDocument()` once after bulk import

**Do not** rename `Users/.../S26UltraIOSUsers` without copying data — users would lose cloud favorites.

### 8. RevenueCat + Firebase Auth

- Same Firebase Auth project is fine
- RevenueCat user IDs follow Firebase Auth UID
- Premium fields on user doc: `premium`, `premiumType`, `premiumSince`, `premiumExpiry`, `favorites[]`

---

## Frontend — what you must do

### iOS app (Xcode)

1. Open **`Wallez.xcodeproj`**
2. Confirm **Signing**: Team `N2MS5KVQR7`, bundle `com.droidates.Wallez`
3. Replace **`GoogleService-Info.plist`**
4. ~~Update **AdMob** keys in `Info.plist`~~ (done — Wallez AdMob app + units configured)
5. Update **`AppConfig.swift`** if RevenueCat keys/products change
6. Build & run on simulator/device
7. Verify flows:
   - Home loads from `Wallez`
   - Banners from `WallezBanners`
   - Categories → category detail
   - Trending from `TrendingWallpapers`
   - Search → tags / colors / text
   - Favorites + sign-in → `WallezIOSUsers`
   - Paywall / purchase / restore

Key files to know:

| File | Role |
|------|------|
| `WallezApp.swift` | App entry, Firebase init |
| `Managers/AppConfig.swift` | All Firestore path constants |
| `Managers/FirebaseManager.swift` | Data loading, search, facets |
| `Managers/FirebaseUserDataManager.swift` | User favorites/premium path |
| `Views/MainTabView.swift` | Tabs + search entry |
| `Screens/SearchScreen.swift` | Search UX |

### Admin panel (React)

1. Open `wallpaper-dashboard-zenith`
2. `npm install` / `npm run dev` (per project README)
3. Upload wallpapers:
   - Select categories: **main** (e.g. Glass) + **brand** **Wallez**
   - Images go to `Wallez` collection
4. Banners:
   - Brand app: **Wallez (iOS)**
   - Subcollection: **WallezBanners**
5. After bulk uploads, facets doc updates automatically; or call `refreshWallezFacetsDocument()` from console if needed

Key admin files:

| File | Role |
|------|------|
| `src/lib/firebase.ts` | CRUD, Wallez normalization, facets |
| `src/components/BannerAppSelector.tsx` | Wallez banner presets |
| `src/components/wallpaper/AddWallpaperForm.tsx` | Wallez upload branch |

---

## Architecture (data flow)

```
Admin upload → Firestore Wallez + WallezFacets/metadata
                    ↓
iOS Wallez app ← FirebaseManager (paginated queries)
                    ↓
        Home | Categories | Trending | Search | Favorites
```

**Read-cost strategy:**

- Home/trending: paginated `orderBy` (20 per page)
- Category: `whereEqualTo(primaryCategory)` when possible
- Tags/colors lists: **1 read** from `WallezFacets/metadata`
- Text search: in-memory over already-loaded wallpapers (no extra Firestore scan)

---

## Differences from S26 Ultra Wallpapers

| Item | S26 (old) | Wallez (new) |
|------|-----------|--------------|
| Home collection | `Samsung` | `Wallez` |
| Brand in UI | Samsung series | Style categories only |
| User path | `.../S26UltraIOSUsers` | `.../WallezIOSUsers` |
| Banners | `.../S26UltraWallpapersBanners` | `.../WallezBanners` |
| Search | No | Yes (tags, colors, text) |
| Category field | `category` string | `primaryCategory` + `categories[]` |
| App Store name | Risky (device name) | **Wallez** (brandable) |

---

## Suggested launch checklist

1. [ ] Firebase iOS app + plist  
2. [ ] Create `Categories` (main + brand `Wallez`)  
3. [ ] Upload 20–50 test wallpapers via admin  
4. [ ] Create composite indexes (`FIRESTORE_INDEXES.md`)  
5. [ ] Upload 3–5 banners to `WallezBanners`  
6. [ ] RevenueCat products + test purchase  
7. [ ] Test on real iPhone  
8. [ ] App Store Connect metadata (name **Wallez**, subtitle **Glass Wallpapers**)  
9. [ ] Submit for review  

---

## Need help later?

- Index errors → see `FIRESTORE_INDEXES.md`  
- Path constants → `Wallez/Managers/AppConfig.swift`  
- Old behavior reference → `S26 Ultra Wallpapers` or `Walls Backup/WallsiOS` (search implementation)  

*Last updated: migration from S26 Ultra Wallpapers to Wallez.*
