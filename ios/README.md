# 相册减重 · iOS 原生版（免费编译 + 免费签名）

这是给 **iPhone 6（iOS 12）** 用的原生实现：拿到相册权限后**直接读整个相册**，
一张一张滑，滑完**真正删除**（`PHAssetChangeRequest.deleteAssets`），不需要快捷指令。

全程 **0 元**：GitHub Actions 的 macOS 机器免费编译，Sideloadly 用免费 Apple ID 签名。

---

## 你只需要做这 6 步

### 1. 注册 GitHub（免费）

<https://github.com/signup>，邮箱注册即可，不用绑卡。

### 2. 新建仓库

右上角 `+` → **New repository** → 名字随便（比如 `photosweep`）→ 选 **Public** → Create。

> 选 Public：Actions 的 macOS 机器对公开仓库免费且不限时长；私有仓库会按分钟扣额度。

### 3. 上传两个文件夹

在仓库页面点 **Add file → Upload files**，把下面两个文件夹**整个拖进去**：

```
ios/                        ← 原生工程源码
.github/workflows/ios-build.yml   ← 自动编译脚本
```

> 你只需要 `ios/` 和 `.github/` 这两个目录，PWA 的其它文件不用传。

拖完点 **Commit changes**。

### 4. 点一下编译

仓库顶部 **Actions** → 左边选 **Build IPA** → 右边 **Run workflow** → 绿色 **Run workflow**。

等 3–5 分钟，出现绿勾就成功了。

### 5. 下载 IPA

点进那次运行 → 页面底部 **Artifacts** → 下载 **PhotoSweep-ipa**（是个 zip）→ 解压得到 `PhotoSweep.ipa`。

### 6. 用 Sideloadly 装到 iPhone 6

1. 电脑装 Sideloadly：<https://sideloadly.io>（Windows 版，免费）
2. 装 iTunes（微软商店版即可，Sideloadly 需要它的驱动）
3. iPhone 6 用数据线连电脑，手机上点「信任」
4. Sideloadly 里：**IPA** 选刚下载的 `PhotoSweep.ipa`，**Apple ID** 填你的 Apple ID
5. 点 **Start**，输入 Apple ID 密码；如果有双重验证，会弹窗让你输入 6 位验证码
6. 完成后手机上：**设置 → 通用 → 设备管理 → 你的 Apple ID → 信任**
7. 打开 App → 允许访问照片 → 开始滑

---

## 用起来是什么样

- 打开就是**相册里的第一张照片**，不用选、不用导入
- 右滑 = 标记删除，左滑 = 保留，上滑 = 跳过
- 底部有「保留 / 撤销 / 删除」三个按钮
- 滑完（或点右上角「完成」）→ 弹窗告诉你标记了几张、共多少 MB
- 点 **「真删」** → 系统再确认一次 → 照片进入「最近删除」
- 去「照片 → 相簿 → 最近删除」清空，空间才真正释放

---

## 免费签名的两条限制（先说清）

| 限制 | 说明 |
| --- | --- |
| **7 天过期** | 免费 Apple ID 签的 App 7 天后打不开，重新用 Sideloadly 点一次 Start 即可（数据不丢） |
| **最多 3 个** | 同一台设备同时最多 3 个自签 App |

想永久不过期，只有苹果开发者账号（$99/年）；不花钱就用 7 天续签。

---

## 如果编译失败

Actions 里那次运行会标红，点进去看 **Build (unsigned)** 那一步的红色报错，把最后 10 行发我，我按报错改代码。

常见原因我先列出来：

- `xcodegen` 版本差异导致 `project.yml` 键名不认识 → 我改成 `xcodebuild` 直接编译
- iOS 12 不支持的 API → 我换成 iOS 12 可用的写法
- Storyboard 编译失败 → 我去掉启动图（会有黑边，但能跑）

---

## 代码结构

```
ios/
  project.yml                     XcodeGen 工程描述（部署目标 iOS 12）
  Resources/LaunchScreen.storyboard  启动图（不加会被系统当成旧 App 缩放）
  Sources/AppDelegate.swift      窗口入口
  Sources/PhotoStore.swift       相册读取 / 缩略图 / 真实大小 / 删除
  Sources/SweepViewController.swift  卡片、手势、撤销、收尾弹窗
.github/workflows/ios-build.yml  免费 macOS 编译 + 产出 .ipa
```

## 为什么是 UIKit 而不是 SwiftUI

SwiftUI 需要 iOS 13，iPhone 6 最高 iOS 12.5.7，所以整个 App 用 UIKit 写，
部署目标锁在 `12.0`。等以后换到新 iPhone，同一份代码照样能跑（只是少了新特性）。
