# BlueClash 原版真实资源包指南（OpenRCT2 模式）

BlueClash 本身是开源软件（GPL-3.0），仓库与发行包不内置任何第三方商业游戏、系统或品牌版权素材。
与 **OpenRCT2 / SDLPal / OpenTTD** 相同的架构：你可以在本地挂载自己合法拥有的游戏或系统原版文件，BlueClash 会直接读取并渲染真实像素精灵与壁纸，**完全替代内置矢量自绘**，同时保留零掉帧性能（像素类游戏自动启用 `FilterQuality.none` 锐利邻近采样）。

---

## 快速导入方式

打开 **BlueClash -> 系统设置 -> 主题风格 -> 原版真实资源包（OpenRCT2 模式）**：

### 1. Minecraft（原版 `.jar` 或任意材质包 `.zip`）
- 点击 **「导入资源包 (.zip/.jar)」**，直接选择：
  - 本机 `.minecraft/versions/<版本>/<版本>.jar`（例如 `1.21.4.jar`），或
  - 任意 Minecraft 材质包 `.zip`（包含 `assets/minecraft/textures/...`）。
- 也可以点击 **「导入游戏目录」**，直接选择解包后的材质文件夹。
- 自动提取并挂载：
  - 背景 (`backdrop`)：`title/background/panorama_0.png` 或泥土/草方块/石砖纹理
  - 标志 (`emblem`)：草方块 / 钻石剑 / 苦力怕 / 下界之星等原版像素贴图
  - 待机按钮 (`orb_idle`)：草方块 / 熔炉 / 红石灯灭
  - 运行按钮 (`orb_running`)：钻石块 / 绿宝石块 / 红石灯亮
  - 标题栏 (`titlebar`)：橡木木板 / 深板岩砖等经典贴图

### 2. 过山车大亨 2（RCT2 / OpenRCT2 原版 `g1.dat`）
- 点击 **「导入游戏目录」**，直接选择本地的 **RollerCoaster Tycoon 2** 或 **OpenRCT2** 安装目录（自动识别 `Data/g1.dat` 或 `g1.dat`），或者将 `g1.dat` 打包为 `.zip` 后通过 **「导入资源包」** 导入。
- BlueClash 内置纯 Dart 二进制解码器，直接解析 `g1.dat` 原版调色板与 RLE/Direct 像素精灵表，并导出真实 PNG 挂载到 `过山车大亨 2` 皮肤。
- 也支持你手动导出 OpenRCT2 截图/图标放到 `rct/` 目录中替换背景、按钮与标题栏。

### 3. Windows 经典系列（Win 11 / 10 / 7 / Vista / XP）
- 在 Windows 电脑上点击 **「读取本机 Windows 壁纸」**，直接从系统 `C:\Windows\Web\Wallpaper` 读取官方原版壁纸并自动匹配到对应的 Windows 皮肤。
- 经典 XP（Bliss）、Win98、Win95 壁纸或标题栏也可通过槽位按钮或 ZIP 包直接导入。

### 4. 仙剑奇侠传 1 / 玉桂狗 / 美乐蒂 / 库洛米 / 布丁狗 / 塞尔达 / 宝可梦 / 动森
- 任何你本地合法保存的原版游戏截屏、SDLPal 解包资源、像素精灵或官方壁纸，均可通过以下任一方式挂载：
  1. **单槽位替换**：先切换到目标皮肤，直接在「当前皮肤槽位」里点按 `背景图` / `标志/角色` / `待机按钮` / `运行按钮` / `标题栏贴图` 逐项选图。
  2. **整包 ZIP 或文件夹导入**：按下方目录结构打包成一个 `.zip`（或放在本地文件夹），点击 **「导入资源包」** 或 **「导入游戏目录」** 一次性挂载全部皮肤！

---

## 多皮肤整包目录规范

目录名同时支持**英文皮肤 ID** 与 **中文别名**（大小写与连字符不敏感）：

```text
skins/
  paladin/          # 或 仙剑1 / 仙剑奇侠传1 / pal1 / sdlpal
    backdrop.png    # 背景图（别名：bg / wallpaper / background）
    emblem.png      # 标志/角色（别名：logo / icon / sprite / badge）
    orb_idle.png    # 待机电源按钮（别名：orb / power / idle）
    orb_running.png # 运行中电源按钮（别名：orb_run / running / active）
    titlebar.png    # 桌面顶部标题栏贴图（别名：header / banner）
    thumb.png       # 主题预览缩略图（可选，默认复用 backdrop）
  rct/              # 或 过山车大亨2 / rct2 / openrct2
    backdrop.png
    emblem.png
    orb_idle.png
    orb_running.png
    titlebar.png
  minecraft/        # 或 mc / 我的世界
    ...
  cinnamoroll/      # 或 玉桂狗 / 大耳狗
    ...
  melody/           # 或 美乐蒂
    ...
  kuromi/           # 或 库洛米
    ...
  pompompurin/      # 或 布丁狗
    ...
  zelda/            # 或 塞尔达 / 旷野之息
  pokemon/          # 或 宝可梦 / 皮卡丘
  animalcrossing/   # 或 动森 / 集合啦动物森友会
  win11/ win10/ win7/ vista/ winxp/ win98/ win95/ dos/ gameboy/
```

导入后的资源会持久化保存在应用数据目录的 `skin_packs/<skin_id>/` 下，重启自动生效，随时可按槽位、按皮肤或一键全部清空。
