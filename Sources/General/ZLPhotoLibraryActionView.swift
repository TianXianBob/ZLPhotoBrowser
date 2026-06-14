//
//  ZLPhotoLibraryActionView.swift
//  ZLPhotoBrowser
//
//  Created by TRAE on 2026/6/13.
//

import UIKit

final class ZLPhotoLibraryActionView: UIView {
    var items: [ZLPhotoLibraryActionItem] = [] {
        didSet {
            collectionView.reloadData()
        }
    }
    
    var didSelectItem: ((ZLPhotoLibraryActionItem) -> Void)?
    
    private let layout = UICollectionViewFlowLayout()
    
    private lazy var collectionView: UICollectionView = {
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        layout.sectionInset = UIEdgeInsets(top: 0, left: 8, bottom: 0, right: 8)
        
        let view = UICollectionView(frame: .zero, collectionViewLayout: layout)
        view.backgroundColor = .clear
        view.showsHorizontalScrollIndicator = false
        view.alwaysBounceHorizontal = true
        view.dataSource = self
        view.delegate = self
        ZLPhotoLibraryActionCell.zl.register(view)
        return view
    }()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        addSubview(collectionView)
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        collectionView.frame = bounds
        
        let itemHeight = max(0, bounds.height)
        if layout.itemSize.height != itemHeight {
            layout.itemSize = CGSize(width: 68, height: itemHeight)
            layout.invalidateLayout()
        }
    }
}

extension ZLPhotoLibraryActionView: UICollectionViewDataSource, UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: ZLPhotoLibraryActionCell.zl.identifier,
            for: indexPath
        ) as? ZLPhotoLibraryActionCell, items.indices.contains(indexPath.item) else {
            return UICollectionViewCell()
        }
        
        cell.configure(item: items[indexPath.item])
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard items.indices.contains(indexPath.item) else {
            return
        }
        
        let item = items[indexPath.item]
        collectionView.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: true)
        didSelectItem?(item)
    }
}

private final class ZLPhotoLibraryActionCell: UICollectionViewCell {
    private let iconImageView = UIImageView()
    private let titleLabel = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        
        iconImageView.contentMode = .scaleAspectFit
        iconImageView.tintColor = .zl.bottomToolViewBtnNormalTitleColor
        contentView.addSubview(iconImageView)
        
        titleLabel.font = .zl.font(ofSize: 12)
        titleLabel.textAlignment = .center
        titleLabel.textColor = .zl.bottomToolViewBtnNormalTitleColor
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75
        contentView.addSubview(titleLabel)
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        let iconSize: CGFloat = 24
        iconImageView.frame = CGRect(x: (bounds.width - iconSize) / 2, y: 8, width: iconSize, height: iconSize)
        titleLabel.frame = CGRect(x: 2, y: iconImageView.frame.maxY + 6, width: bounds.width - 4, height: 18)
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        iconImageView.image = nil
        titleLabel.text = nil
    }
    
    func configure(item: ZLPhotoLibraryActionItem) {
        if let image = item.image {
            iconImageView.image = image.withRenderingMode(.alwaysOriginal)
        } else {
            iconImageView.image = UIImage(systemName: "square.grid.2x2")?.withRenderingMode(.alwaysTemplate)
        }
        titleLabel.text = item.title
    }
}
