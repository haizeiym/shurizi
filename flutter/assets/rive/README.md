# Rive 动画资源规范

将由 [Rive Editor](https://rive.app/editor) 导出的 `.riv` 文件放入本目录（`flutter/assets/rive/`），应用会自动优先使用 Rive 渲染播放动画；在对应 `.riv` 文件尚未放入前，界面会自动无缝回退到本地矢量绘制版本。

## 文件与 Artboard 命名对照

### 1. 主标题「数日子」（`title.riv`）
- 文件路径：`assets/rive/title.riv`
- Artboard：`title`（推荐尺寸约 `96×34`，配置默认自动播放状态机或时间轴）

### 2. 跑动小人（`walker.riv`）
- 文件路径：`assets/rive/walker.riv`
- Artboard：`walker`（配置默认自动循环播放的状态机或时间轴）

### 2. 法定节日（`festivals.riv`）
| 名称 | Artboard 名称 |
| --- | --- |
| 元旦 | `yuandan` |
| 春节 | `chunjie` |
| 清明 | `qingming` |
| 劳动节 | `laodong` |
| 端午 | `duanwu` |
| 中秋 | `zhongqiu` |
| 国庆 | `guoqing` |

### 3. 二十四节气（`terms.riv`）
| 节气 | Artboard | 节气 | Artboard | 节气 | Artboard | 节气 | Artboard |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 立春 | `lichun` | 立夏 | `lixia` | 立秋 | `liqiu` | 立冬 | `lidong` |
| 雨水 | `yushui` | 小满 | `xiaoman` | 处暑 | `chushu` | 小雪 | `xiaoxue` |
| 惊蛰 | `jingzhe` | 芒种 | `mangzhong` | 白露 | `bailu` | 大雪 | `daxue` |
| 春分 | `chunfen` | 夏至 | `xiazhi` | 秋分 | `qiufen` | 冬至 | `dongzhi` |
| 清明 | `qingming` | 小暑 | `xiaoshu` | 寒露 | `hanlu` | 小寒 | `xiaohan` |
| 谷雨 | `guyu` | 大暑 | `dashu` | 霜降 | `shuangjiang` | 大寒 | `dahan` |

### 4. 十二星座（`zodiacs.riv`）
| 星座 | Artboard | 星座 | Artboard | 星座 | Artboard |
| --- | --- | --- | --- | --- | --- |
| 白羊座 | `aries` | 狮子座 | `leo` | 射手座 | `sagittarius` |
| 金牛座 | `taurus` | 处女座 | `virgo` | 摩羯座 | `capricorn` |
| 双子座 | `gemini` | 天秤座 | `libra` | 水瓶座 | `aquarius` |
| 巨蟹座 | `cancer` | 天蝎座 | `scorpio` | 双鱼座 | `pisces` |
