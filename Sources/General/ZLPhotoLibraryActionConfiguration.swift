//
//  ZLPhotoLibraryActionConfiguration.swift
//  ZLPhotoBrowser
//
//  Created by TRAE on 2026/6/13.
//

import UIKit

public struct ZLPhotoLibraryActionItem {
    public let identifier: String
    public let title: String
    public let image: UIImage?
    public let maxSelectCount: Int
    
    public init(identifier: String, title: String, image: UIImage?, maxSelectCount: Int) {
        self.identifier = identifier
        self.title = title
        self.image = image
        self.maxSelectCount = max(1, maxSelectCount)
    }
}

public struct ZLPhotoLibraryActionConfiguration {
    public var items: [ZLPhotoLibraryActionItem]
    
    public var isEnabled: Bool {
        !items.isEmpty
    }
    
    public init(items: [ZLPhotoLibraryActionItem] = []) {
        self.items = items
    }
}
