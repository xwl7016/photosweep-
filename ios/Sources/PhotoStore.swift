import UIKit
import Photos

/// 相册数据：读取全部照片、取缩略图、记录标记、执行真删
final class PhotoStore {

    private(set) var assets: [PHAsset] = []
    private(set) var toDelete: [PHAsset] = []
    private(set) var kept: [PHAsset] = []
    private(set) var skipped: [PHAsset] = []
    private var sizeCache: [String: Int64] = [:]

    // MARK: - 权限

    static func authorize(_ completion: @escaping (Bool) -> Void) {
        let status = PHPhotoLibrary.authorizationStatus()
        if status == .authorized {
            completion(true)
            return
        }
        if #available(iOS 14, *) {
            if status == .limited {
                completion(true)
                return
            }
        }
        if status == .denied || status == .restricted {
            completion(false)
            return
        }
        PHPhotoLibrary.requestAuthorization { newStatus in
            var ok = (newStatus == .authorized)
            if #available(iOS 14, *) {
                if newStatus == .limited { ok = true }
            }
            DispatchQueue.main.async { completion(ok) }
        }
    }

    // MARK: - 读数

    func loadAll(_ completion: @escaping (Int) -> Void) {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let result = PHAsset.fetchAssets(with: .image, options: options)
        var list: [PHAsset] = []
        result.enumerateObjects { asset, _, _ in
            list.append(asset)
        }
        assets = list
        DispatchQueue.main.async { completion(list.count) }
    }

    /// 用 PHAssetResource 的 fileSize 拿真实字节数（拿不到就按 0 处理）
    func size(of asset: PHAsset) -> Int64 {
        let key = asset.localIdentifier
        if let cached = sizeCache[key] { return cached }
        var value: Int64 = 0
        let resources = PHAssetResource.assetResources(for: asset)
        if let first = resources.first, let number = first.value(forKey: "fileSize") as? NSNumber {
            value = number.int64Value
        }
        sizeCache[key] = value
        return value
    }

    var freedBytes: Int64 {
        var total: Int64 = 0
        for asset in toDelete { total += size(of: asset) }
        return total
    }

    func thumbnail(for asset: PHAsset, size: CGSize, completion: @escaping (UIImage?) -> Void) {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.resizeMode = .fast
        options.deliveryMode = .highQualityFormat
        var delivered = false
        PHImageManager.default().requestImage(for: asset,
                                             targetSize: size,
                                             contentMode: .aspectFit,
                                             options: options) { image, _ in
            if delivered { return }
            delivered = true
            DispatchQueue.main.async { completion(image) }
        }
    }

    // MARK: - 标记

    func markDelete(_ asset: PHAsset) { toDelete.append(asset) }
    func markKeep(_ asset: PHAsset) { kept.append(asset) }
    func markSkip(_ asset: PHAsset) { skipped.append(asset) }

    func undoLast() -> PHAsset? {
        if let last = toDelete.popLast() { return last }
        if let last = kept.popLast() { return last }
        if let last = skipped.popLast() { return last }
        return nil
    }

    // MARK: - 真删

    func deleteMarked(_ completion: @escaping (Bool, Error?) -> Void) {
        let list = toDelete
        if list.isEmpty {
            completion(true, nil)
            return
        }
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(list as NSArray)
        }, completionHandler: { ok, error in
            DispatchQueue.main.async {
                if ok { self.toDelete.removeAll() }
                completion(ok, error)
            }
        })
    }
}
