import Foundation
import CoreData
import SwiftUI

extension Notification.Name {
    static let wallpaperFavoriteDidChange = Notification.Name("wallpaperFavoriteDidChange")
}

@MainActor
class FavoritesManager: ObservableObject {
    static let shared = FavoritesManager()
    @Published private(set) var favorites: [Wallpaper] = []
    private let coreDataManager = CoreDataManager.shared
    private var favoriteEntities: [FavoriteWallpaper] = []
    
    var favoriteWallpapers: [Wallpaper] {
        favorites
    }
    
    private init() {
        fetchFavorites()
    }
    
    func fetchFavorites() {
        let request = FavoriteWallpaper.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \FavoriteWallpaper.timestamp, ascending: false)]

        do {
            favoriteEntities = try coreDataManager.container.viewContext.fetch(request)
            favorites = favoriteEntities.map { favorite in
                let stub = Wallpaper(
                    id: favorite.id ?? "",
                    data: [
                        "wallpaperName": favorite.wallpaperName ?? "",
                        "thumbnail": favorite.thumbnail ?? "",
                        "imageUrl": favorite.imageUrl ?? "",
                        "timestamp": favorite.timestamp ?? Date(),
                        "category": favorite.category ?? "",
                        "colors": [],
                        "tags": [],
                        "views": 0,
                        "downloads": 0,
                        "source": "",
                        "dimensions": "",
                        "size": ""
                    ]
                )
                return FirebaseManager.shared.resolvedWallpaper(matching: stub)
            }
        } catch {
            print("Failed to fetch favorites: \(error)")
        }
    }

    @discardableResult
    func toggleFavorite(wallpaper: Wallpaper) -> Bool {
        if isFavorite(wallpaper.id) {
            return removeFavorite(wallpaper.id)
        } else {
            return addFavorite(wallpaper)
        }
    }

    @discardableResult
    private func addFavorite(_ wallpaper: Wallpaper) -> Bool {
        guard !isFavorite(wallpaper.id) else { return true }

        let context = coreDataManager.container.viewContext
        let favorite = FavoriteWallpaper(context: context)

        favorite.id = wallpaper.id
        favorite.wallpaperName = wallpaper.wallpaperName
        favorite.thumbnail = wallpaper.thumbnail
        favorite.imageUrl = wallpaper.imageUrl
        favorite.category = wallpaper.primaryCategory
        favorite.timestamp = Date()

        do {
            try context.save()
            favorites.insert(wallpaper, at: 0)
            notifyFavoriteChanged(wallpaperId: wallpaper.id)
            return true
        } catch {
            print("Failed to save favorite: \(error)")
            fetchFavorites()
            return false
        }
    }

    @discardableResult
    private func removeFavorite(_ id: String) -> Bool {
        let context = coreDataManager.container.viewContext
        let request = FavoriteWallpaper.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id)
        request.fetchLimit = 1

        do {
            guard let favorite = try context.fetch(request).first else {
                favorites.removeAll { $0.id == id }
                return false
            }
            context.delete(favorite)
            try context.save()
            favorites.removeAll { $0.id == id }
            notifyFavoriteChanged(wallpaperId: id)
            return true
        } catch {
            print("Failed to remove favorite: \(error)")
            fetchFavorites()
            return false
        }
    }

    private func notifyFavoriteChanged(wallpaperId: String) {
        NotificationCenter.default.post(
            name: .wallpaperFavoriteDidChange,
            object: nil,
            userInfo: ["wallpaperId": wallpaperId]
        )
    }
    
    func isFavorite(_ id: String) -> Bool {
        favorites.contains { $0.id == id }
    }
} 
