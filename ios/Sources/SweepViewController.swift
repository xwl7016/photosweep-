import UIKit
import Photos

private enum SweepAction {
    case delete, keep, skip
}

private func bytesText(_ bytes: Int64) -> String {
    if bytes <= 0 { return "大小未知" }
    let mb = Double(bytes) / 1024.0 / 1024.0
    if mb >= 1024 { return String(format: "%.2f GB", mb / 1024.0) }
    if mb >= 10 { return String(format: "%.1f MB", mb) }
    return String(format: "%.2f MB", mb)
}

private let dateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd"
    return f
}()

final class SweepViewController: UIViewController {

    // MARK: - 状态

    private let store = PhotoStore()
    private var index = 0
    private var currentAsset: PHAsset?
    private var busy = false
    private var started = false

    // MARK: - 视图

    private let titleLabel = UILabel()
    private let statusLabel = UILabel()
    private let doneButton = UIButton(type: .system)
    private let cardContainer = UIView()
    private var card: UIView!
    private let imageView = UIImageView()
    private let footView = UIView()
    private let footLabel = UILabel()
    private let badgeDelete = UILabel()
    private let badgeKeep = UILabel()
    private var keepButton: UIButton!
    private var undoButton: UIButton!
    private var deleteButton: UIButton!

    private let rose = UIColor(red: 0.894, green: 0.408, blue: 0.498, alpha: 1.0)
    private let mint = UIColor(red: 0.278, green: 0.718, blue: 0.612, alpha: 1.0)
    private let ink = UIColor(red: 0.235, green: 0.188, blue: 0.200, alpha: 1.0)
    private let muted = UIColor(red: 0.549, green: 0.463, blue: 0.494, alpha: 1.0)

    // MARK: - 生命周期

    override func loadView() {
        let root = UIView()
        root.backgroundColor = UIColor(red: 1.0, green: 0.973, blue: 0.965, alpha: 1.0)
        view = root

        titleLabel.text = "相册减重"
        titleLabel.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        titleLabel.textColor = ink
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        statusLabel.font = UIFont.systemFont(ofSize: 12.5)
        statusLabel.textColor = muted
        statusLabel.numberOfLines = 2
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        doneButton.setTitle("完成", for: .normal)
        doneButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        doneButton.setTitleColor(rose, for: .normal)
        doneButton.translatesAutoresizingMaskIntoConstraints = false
        doneButton.addTarget(self, action: #selector(tapDone), for: .touchUpInside)

        cardContainer.translatesAutoresizingMaskIntoConstraints = false

        card = buildCard()
        card.translatesAutoresizingMaskIntoConstraints = false
        cardContainer.addSubview(card)

        let buttons = buildButtons()
        buttons.translatesAutoresizingMaskIntoConstraints = false

        root.addSubview(titleLabel)
        root.addSubview(statusLabel)
        root.addSubview(doneButton)
        root.addSubview(cardContainer)
        root.addSubview(buttons)

        let guide = root.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: guide.topAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 18),

            doneButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            doneButton.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -18),
            doneButton.widthAnchor.constraint(equalToConstant: 60),

            statusLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            statusLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            statusLabel.trailingAnchor.constraint(equalTo: doneButton.leadingAnchor, constant: -8),

            cardContainer.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 10),
            cardContainer.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 16),
            cardContainer.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -16),
            cardContainer.bottomAnchor.constraint(equalTo: buttons.topAnchor, constant: -12),

            card.topAnchor.constraint(equalTo: cardContainer.topAnchor),
            card.leadingAnchor.constraint(equalTo: cardContainer.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: cardContainer.trailingAnchor),
            card.bottomAnchor.constraint(equalTo: cardContainer.bottomAnchor),

            buttons.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 16),
            buttons.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -16),
            buttons.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -10),
            buttons.heightAnchor.constraint(equalToConstant: 64)
        ])

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        card.addGestureRecognizer(pan)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if started { return }
        started = true
        startFlow()
    }

    // MARK: - 搭卡片

    private func buildCard() -> UIView {
        let view = UIView()
        view.backgroundColor = UIColor(red: 0.078, green: 0.067, blue: 0.082, alpha: 1.0)
        view.layer.cornerRadius = 22
        view.layer.masksToBounds = true

        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = UIColor(red: 0.078, green: 0.067, blue: 0.082, alpha: 1.0)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(imageView)

        footView.backgroundColor = UIColor(red: 0.055, green: 0.047, blue: 0.059, alpha: 1.0)
        footView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(footView)

        footLabel.font = UIFont.systemFont(ofSize: 11.5, weight: .medium)
        footLabel.textColor = UIColor(white: 0.92, alpha: 1.0)
        footLabel.translatesAutoresizingMaskIntoConstraints = false
        footView.addSubview(footLabel)

        for badge in [badgeDelete, badgeKeep] {
            badge.font = UIFont.systemFont(ofSize: 18, weight: .heavy)
            badge.textAlignment = .center
            badge.layer.borderWidth = 2
            badge.layer.cornerRadius = 10
            badge.alpha = 0
            badge.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(badge)
        }
        badgeDelete.text = "删除"
        badgeDelete.textColor = rose
        badgeDelete.layer.borderColor = rose.cgColor
        badgeDelete.transform = CGAffineTransform(rotationAngle: -0.22)
        badgeKeep.text = "保留"
        badgeKeep.textColor = mint
        badgeKeep.layer.borderColor = mint.cgColor
        badgeKeep.transform = CGAffineTransform(rotationAngle: 0.22)

        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: view.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: footView.topAnchor),

            footView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            footView.heightAnchor.constraint(equalToConstant: 46),

            footLabel.leadingAnchor.constraint(equalTo: footView.leadingAnchor, constant: 14),
            footLabel.trailingAnchor.constraint(equalTo: footView.trailingAnchor, constant: -14),
            footLabel.centerYAnchor.constraint(equalTo: footView.centerYAnchor),

            badgeDelete.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            badgeDelete.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            badgeDelete.widthAnchor.constraint(equalToConstant: 84),
            badgeDelete.heightAnchor.constraint(equalToConstant: 40),

            badgeKeep.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            badgeKeep.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            badgeKeep.widthAnchor.constraint(equalToConstant: 84),
            badgeKeep.heightAnchor.constraint(equalToConstant: 40)
        ])

        return view
    }

    private func buildButtons() -> UIView {
        let row = UIView()

        keepButton = makeButton(title: "保留", color: mint)
        undoButton = makeButton(title: "撤销", color: muted)
        deleteButton = makeButton(title: "删除", color: rose)

        keepButton.addTarget(self, action: #selector(tapKeep), for: .touchUpInside)
        undoButton.addTarget(self, action: #selector(tapUndo), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(tapDelete), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [keepButton, undoButton, deleteButton])
        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: row.topAnchor),
            stack.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: row.trailingAnchor)
        ])

        return row
    }

    private func makeButton(title: String, color: UIColor) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(color, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        button.backgroundColor = UIColor.white.withAlphaComponent(0.9)
        button.layer.cornerRadius = 16
        button.layer.borderWidth = 1
        button.layer.borderColor = color.withAlphaComponent(0.35).cgColor
        return button
    }

    // MARK: - 流程

    private func startFlow() {
        PhotoStore.authorize { [weak self] granted in
            guard let self = self else { return }
            if !granted {
                self.showAlert("需要相册权限",
                               "去「设置 → 隐私 → 照片」里允许访问，才能一张张展示照片。")
                return
            }
            self.store.loadAll { count in
                if count == 0 {
                    self.showAlert("没读到照片", "相册是空的，或者没有可删除的图片。")
                    return
                }
                self.index = 0
                self.showCurrent()
            }
        }
    }

    private func showCurrent() {
        if index >= store.assets.count {
            finishRound()
            return
        }
        let asset = store.assets[index]
        currentAsset = asset

        card.transform = CGAffineTransform.identity
        card.alpha = 1
        badgeDelete.alpha = 0
        badgeKeep.alpha = 0
        imageView.image = nil

        updateStatus()

        let scale = UIScreen.main.scale
        let size = CGSize(width: max(card.bounds.width, 320) * scale,
                          height: max(card.bounds.height, 400) * scale)
        store.thumbnail(for: asset, size: size) { [weak self] image in
            guard let self = self else { return }
            if self.currentAsset?.localIdentifier == asset.localIdentifier {
                self.imageView.image = image
            }
        }

        let date = asset.creationDate.map { dateFormatter.string(from: $0) } ?? "日期未知"
        footLabel.text = "\(bytesText(store.size(of: asset)))   ·   \(date)"
    }

    private func updateStatus() {
        var freed: Int64 = 0
        for asset in store.toDelete { freed += store.size(of: asset) }
        statusLabel.text = "第 \(min(index + 1, store.assets.count)) / \(store.assets.count) 张" +
            " · 已标记 \(store.toDelete.count) 张 · \(bytesText(freed))"
    }

    private func advance() {
        index += 1
        showCurrent()
    }

    // MARK: - 手势

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard !busy else { return }
        let point = gesture.translation(in: view)

        switch gesture.state {
        case .changed:
            let rotation = point.x / 900.0
            card.transform = CGAffineTransform(translationX: point.x, y: point.y * 0.35)
                .rotated(by: rotation)
            let progress = min(1.0, max(0.0, abs(point.x) / 110.0))
            badgeDelete.alpha = point.x > 0 ? progress : 0
            badgeKeep.alpha = point.x < 0 ? progress : 0
        case .ended:
            let threshold: CGFloat = 110
            if point.x > threshold {
                commit(.delete)
            } else if point.x < -threshold {
                commit(.keep)
            } else if point.y < -150 && abs(point.x) < 90 {
                commit(.skip)
            } else {
                springBack()
            }
        default:
            springBack()
        }
    }

    private func springBack() {
        UIView.animate(withDuration: 0.25, delay: 0, options: .curveEaseOut, animations: {
            self.card.transform = CGAffineTransform.identity
            self.badgeDelete.alpha = 0
            self.badgeKeep.alpha = 0
        }, completion: nil)
    }

    private func commit(_ action: SweepAction) {
        guard !busy, let asset = currentAsset else { return }
        busy = true
        switch action {
        case .delete: store.markDelete(asset)
        case .keep: store.markKeep(asset)
        case .skip: store.markSkip(asset)
        }

        var dx: CGFloat = 0
        var dy: CGFloat = -80
        var angle: CGFloat = 0
        switch action {
        case .delete:
            dx = 620; dy = -60; angle = 0.3
        case .keep:
            dx = -620; dy = -60; angle = -0.3
        case .skip:
            dx = 0; dy = -900; angle = 0
        }

        UIView.animate(withDuration: 0.26, delay: 0, options: .curveEaseIn, animations: {
            self.card.transform = CGAffineTransform(translationX: dx, y: dy).rotated(by: angle)
            self.card.alpha = 0
        }, completion: { _ in
            self.card.transform = CGAffineTransform.identity
            self.card.alpha = 1
            self.busy = false
            self.advance()
        })
    }

    // MARK: - 按钮

    @objc private func tapKeep() { commit(.keep) }
    @objc private func tapDelete() { commit(.delete) }

    @objc private func tapUndo() {
        guard !busy else { return }
        if index == 0 { return }
        if let _ = store.undoLast() {
            index -= 1
            showCurrent()
        }
    }

    @objc private func tapDone() {
        finishRound()
    }

    // MARK: - 收尾

    private func finishRound() {
        let count = store.toDelete.count
        if count == 0 {
            showAlert("这一轮没有标记删除", "右滑或点「删除」才会把照片放进来。")
            return
        }
        let freed = store.freedBytes
        let alert = UIAlertController(
            title: "标记了 \(count) 张",
            message: "共 \(bytesText(freed))。点「真删」后系统会再确认一次，照片会进「最近删除」。",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "再滑一会儿", style: .cancel, handler: nil))
        alert.addAction(UIAlertAction(title: "真删", style: .destructive, handler: { [weak self] _ in
            self?.performDelete()
        }))
        present(alert, animated: true, completion: nil)
    }

    private func performDelete() {
        let count = store.toDelete.count
        store.deleteMarked { [weak self] ok, error in
            guard let self = self else { return }
            if ok {
                self.showAlert("已删除 \(count) 张",
                               "去「照片 → 相簿 → 最近删除」里清空，空间才会真正释放。") { _ in
                    self.index = 0
                    self.store.loadAll { _ in
                        self.showCurrent()
                    }
                }
            } else {
                let message = error?.localizedDescription ?? "系统拒绝了这次删除"
                self.showAlert("删除失败", message)
            }
        }
    }

    // MARK: - 工具

    private func showAlert(_ title: String, _ message: String, _ onClose: ((UIAlertAction) -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default, handler: onClose))
        present(alert, animated: true, completion: nil)
    }
}
