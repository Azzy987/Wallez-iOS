# Wallez Firestore composite indexes

Create these in Firebase Console → Firestore → Indexes if queries fail at runtime.

| Collection | Fields |
|--------------|--------|
| `Wallez` | `primaryCategory` ASC, `timestamp` DESC |
| `Wallez` | `categories` ARRAY_CONTAINS, `timestamp` DESC |
| `Wallez` | `tags` ARRAY_CONTAINS, `timestamp` DESC |
| `Wallez` | `colors` ARRAY_CONTAINS, `timestamp` DESC |
| `Wallez` | `depthEffect` ASC, `timestamp` DESC |
| `Wallez` | `depthEffect` ASC, `subCategory` ASC, `timestamp` DESC |
| `BannersiOS` | `sortOrder` ASC |
| `BannersAndroid` | `sortOrder` ASC |

## Collections & paths

- Home wallpapers: `Wallez/{id}`
- Trending: `TrendingWallpapers/{id}`
- Categories: `Categories/{categoryId}` (must include `name` field)
- Banners (iOS): `BannersiOS/{auto-id}` — fields: `bannerName`, `bannerUrl`, `wallpaperId`, `sortOrder`
- Banners (Android): `BannersAndroid/{auto-id}`
- Users: `Users/WallezWallpapers/WallezIOSUsers/{uid}`
- Search facets (1 read): `WallezFacets/metadata` → `{ tags: [{name,count}], colors: [{name,count}] }`
