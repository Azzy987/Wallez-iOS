import Foundation
import CoreData

@objc(FavoriteWallpaper)
public class FavoriteWallpaper: NSManagedObject {}

extension FavoriteWallpaper {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<FavoriteWallpaper> {
        NSFetchRequest<FavoriteWallpaper>(entityName: "FavoriteWallpaper")
    }

    @NSManaged public var category: String?
    @NSManaged public var id: String?
    @NSManaged public var imageUrl: String?
    @NSManaged public var thumbnail: String?
    @NSManaged public var timestamp: Date?
    @NSManaged public var wallpaperName: String?
}

extension FavoriteWallpaper: Identifiable {}
