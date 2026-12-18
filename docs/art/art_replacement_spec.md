# 美术资源全量替换清单（2026-12-17）

> 写给负责重画美术的人（画师或 AI 出图）和项目负责人。按代码里**实际被画出来**的东西统计，不按 assets 文件夹统计：很多旧图虽然被预载了，但已经不显示。

## 0. 先读：尺寸怎么定

- 游戏的设计分辨率是 **1280×720**。房间（关卡画面）也是 1280×720 个世界像素，但显示时缩到 0.855 倍，给顶部 104 px 的 HUD 让位。
- 下文「显示尺寸」指 1280×720 设计分辨率下的像素。**建议源图按 2 倍画**，这样 1080p / 1440p 全屏也清楚。改用 2 倍源图需要在代码里设缩放，换图时一起改，工作量很小。
- 一格地砖 = 32×32 世界像素。房间是 40×23 格。
- 现在看起来丑，主要有三个原因，新图请避免：
  1. **比例被压扁**：例如巡逻机器人源图 219×224，却画进 44×32 的框；铃 230×201 画进 32×36；熨斗 300×197 画进「宽度不定 × 32」。**每张图都请按下面给的显示比例画。**
  2. **分辨率太低**：生发水 24×36、发射器 36×36。
  3. **三种来源混用**：参考图切片（`reference/level.webp` 上裁出来的）、独立蜡笔 PNG、代码画的线条，风格对不上。
- 美术风格：保留**蜡笔 / 儿童画**方向。粉色 = Twin-Tails，蓝色 = Pompadour，金色 = 可互动 / 奖励，紫色 = 危险（染发剂）。

---

## 1. 角色（最重要）

两个角色，每帧 **136×128**，横向长条（每个动作一张 PNG，帧从左到右排）。
**锚点**：脚底在帧内 **y = 104**，水平居中 **x = 68**。碰撞体只有 28×44（身体），头发可以超出。

| 角色 | 动作 | 帧数 | 播放 fps | 循环 | 说明 |
|---|---|---|---|---|---|
| Twin-Tails（粉双马尾） | idle | 6 | 6 | 是 | |
| | run | 6 | 12 | 是 | |
| | jump | 4 | 12 | 否 | 上升 |
| | fall | 6 | 8 | 是 | 下落 |
| | hang | 1 | — | — | 被抱着时吊在队友下面 |
| | glide | 6 | 16 | 是 | 双马尾当螺旋桨滑翔 |
| | carry_glide | 6 | 16 | 是 | 抱着队友滑翔 |
| | attack | 6 | 20 | 否 | 甩头发鞭打 |
| | pull | 6 | 15 | 否 | 双手举过头（接住剪刀 / 拉拉杆） |
| Pompadour（蓝飞机头） | idle | 6 | 6 | 是 | |
| | run | 6 | 12 | 是 | |
| | jump | 4 | 12 | 否 | |
| | fall | 6 | 8 | 是 | |
| | hang | 1 | — | — | 被抱着 |
| | dash | 6 | 30 | 否 | 冲刺（撞碎发胶、机器人；也用于弹射队友） |
| | parry | 6 | 20 | 否 | 格挡剪刀 |

合计 **82 帧**（Twin-Tails 47、Pompadour 35）。建议源帧 272×256。

**建议新增**（现在用代码凑合，加了会好很多）：受伤（hurt，2–3 帧）、掉进染发剂溅起（dunk）、落地（land）、被淋湿的 idle（现在只是整体变蓝）。

**HUD 头像**：每人 1 张，显示约 140×98，建议 280×200，透明底。可选：受伤 / 紧张表情。

---

## 2. 敌人

| 资源 | 显示尺寸 | 状态 / 帧 | 说明 |
|---|---|---|---|
| Boss「The Assistant」理发机器人 | 身体约 86×119（判定框 96×128） | WALK、SHOOT、WINDUP（蓄力，头上出现「!」）、CHARGE（冲撞）、RAIN（剪刀雨）、DAZED（晕，头上冒星）、HURT、DEAD | 现在只有一张图，手臂和剪刀是代码画的。**头顶的红色按钮是踩踏目标，必须在头顶正中。**建议每个姿势一张 192×256，或身体 + 手臂分件 |
| 巡逻小机器人 Clipper | 44×32 | 走路 2–4 帧、被击晕 | 现在被严重压扁 |
| 剪刀发射器 | 36×36 | 正常、卡住（冒烟）；顶部有红色预警灯 | 会朝左 / 右 / 下发射（图会被翻转或旋转），建议 72×72 |
| 飞行剪刀 | 约 52×26 | 红（敌人的）、蓝（被格挡）、金（被接住后抛出） | 现在是代码画的，开合动画 2 帧；建议 104×52 |

---

## 3. 机关与道具

宽度标「可变」的，需要**可平铺 / 九宫格**的素材，因为每个房间用的尺寸不同。

| 资源 | 显示尺寸 | 状态 | 说明 |
|---|---|---|---|
| 拉杆 | 48×48 | 开、关 | 弹簧拉杆上方会画倒计时条（代码） |
| 服务铃 | 32×36 | 未响、已响 | 被金剪刀打中会响 |
| 员工门（锁着的门） | 宽 1 格 × 高 3–4 格（32×96 / 32×128） | 关、开 | 需要几个铃才开时，门上显示计数（代码） |
| 出口门 | 约 64×96 | 关 / OPEN、两个小灯（人到齐） | 现在从参考图裁的 |
| 换发型椅 | 64×75 | 可用、已用 | |
| 熨斗（地上的烫发夹） | 2 格宽 × 32（64×32） | 冷、预热、烫 | 平放在地面上 |
| 吹风机 | 148×164（立在暖风柱底部） | 开、关 | 暖风柱宽 2 格、高 10–14 格，现在是代码画的金色波纹，可做一张可平铺的气流图 |
| 淋浴喷头 | 84×59 | 开、关 | 水柱宽 3–4 格、高可变，现在是代码画的水滴，可做可平铺水帘 |
| 发胶墙（可冲碎，会长回来） | 宽 2 格 × 高 5–19 格（64×160 到 64×608） | 完整、碎裂动画、长回 | 需要纵向可平铺 + 上下收口 |
| 染发剂池（危险） | 宽 8–18 格 × 高 2 格 | 表面波动 2–4 帧 | 横向可平铺 + 表面波浪边 |
| 移动平台 / 升降台 / 推车 | 10×1、2×3、1×6 格等 | — | 九宫格 |
| 生发水（+1 心） | 24×36 | 会上下浮动 | 建议 48×72 |
| 金发夹（收集品） | 约 36×20 | 未拿、已拿过（半透明） | 现在是代码画的 |
| 地面标记 | 小贴花 | 黄 = 在这里格挡、粉 = 在这里接剪刀 | 现在是小色块 |
| 特效（可选） | — | 剪下的头发碎屑、湿发水滴、晾干进度圈、冲刺残影、受击闪白 | 现在全是代码画的 |

---

## 4. 地形砖块

每章一套，共 **4 套**（Fresh Cut、Return to Sender、Wash & Blow-Dry、The Assistant）。
- 每格 32×32，图集 4 列 × 5 行 = 128×160（建议画成 256×320）。
- 前 4 行 16 格：按「上 / 右 / 下 / 左 有没有相邻实心砖」自动选边（标准 16 格 autotile，露在空气里的边画台面 / 描边）。
- 第 5 行：3 格纯内部变体 + 1 格**单向平台**（可以从下往上跳穿的搁板）。

## 5. 房间背景

现在每个房间的背景图**被隐藏了**，只显示白纸和一面镜子。如果要换，需要每间房一张，1280×720（建议 2560×1440），主体留白、低对比，不能抢平台和危险物的辨识度。

| 章 | 房间数 | 房间 |
|---|---|---|
| 1 Fresh Cut | 4 | Mirror Mirror / The Washing Basin / The Gel Curtain / Split Ends |
| 2 Return to Sender | 3 | Return to Sender / Scissor Corridor / Double Ding |
| 3 Wash & Blow-Dry | 4 | Blow-Dry Bar / Shampoo Station / Rinse & Repeat / Spin Cycle |
| 4 The Assistant | 4 | Closing Time / The Chair / Rush Hour（机器人波次）/ The Runaway Assistant（Boss 房） |

共 **15 张**。另有可复用的房间装饰件（镜子、瓶罐架等），建议 3–6 件透明 PNG。

---

## 6. 界面 UI

| 资源 | 显示尺寸 | 说明 |
|---|---|---|
| 标题画面插画 | 1280×720（建议 1920×1080 或更大） | **建议拆成三层**：背景、游戏 Logo（约 640×330）、角色 + 机器人。左下要留出三个按钮的位置 |
| 标题按钮 NEW GAME / CONTINUE / ABOUT | 约 400×115、350×80、290×65 | 正常、聚焦 / 悬停、不可用（CONTINUE 没有存档时）。现在是代码手写字，也可以保留代码画 |
| 退出按钮 | 54×54 | 电源图标 |
| 章节地图背景 | 1280×720 | 现在是 `reference/map.webp`（1672×941），含标题「Where next?」 |
| 章节图标 ×4 | 每个约 220×200 | 椅子、剪刀 + 铃、吹风机 + 浴缸、门（第 4 章未解锁时显示锁 + 问号） |
| 地图上的两个小人 | 约 230×90 | 跟着选中章节移动 |
| 地图按钮 | 返回箭头 105×70、GO 约 100×60、Story / Rooms 文字按钮 | |
| HUD 心 | 42×43 | 满、空 |
| HUD 房间进度图标 | 约 32×46 | 当前（金圈 + 房号）、已过（打勾）、未到（灰） |
| 暂停按钮 | 64×64 | 正常、悬停 |
| Boss 血条 | 约 380×50 | 底板 + 满格 / 空格（10 格） |
| 面板与按钮（九宫格） | 可变 | 纸张面板、按钮（正常 / 悬停 / 按下 / 不可用）、聚焦金圈、Tab（选中 / 未选中）、房间提示便签。现在由代码画蜡笔描边（`CrayonBox`），换图时改一处即可 |
| 小图标 | 约 24–40 | 星（最近存档）、金发夹计数、勾 |
| 鼠标指针 | 48×48 | 剪刀张开、合上（SVG 或 PNG） |
| 应用图标 | 512×512 | 网页版另需 favicon |
| 字体（可选） | — | 现在是 Schoolbell（手写体），换字体会影响整体风格 |

## 7. 过场 CG

1280×720（建议 1920×1080），一格一张：
- **开场 11 张**：closing_time、robot_assistant、good_hair_day、robot_malfunction、hair_burst、power_hair_reveal、door_lock、protect_friend、another_way、trust_me、escape_together
- **结局 7 张**：we_did_it、good_friends、barber_returns、fix_your_hair、look_at_each_other、and_say_no、bad_hair_good_friends

文件名必须保持不变（代码按文件名加载），或者告诉我新文件名，我来改。

---

## 8. 数量汇总

| 类别 | 数量 |
|---|---|
| 角色动画帧 | 82 帧（16 个动作）+ 建议新增约 4 个动作 |
| 头像 | 2 |
| 敌人 | 4 种（Boss 约 8 个姿势） |
| 机关道具 | 约 16 种，大多有 2–3 个状态 |
| 地形图集 | 4 套 × 20 格 |
| 房间背景 | 15 张（可选） |
| UI | 标题、地图、HUD、面板等约 30 件 |
| 过场 CG | 18 张 |

## 9. 交付时请注意

- 透明底 PNG；不要把文字画进图里（菜单文字、按键提示都由代码绘制，方便改文案和翻译）。
- 同一个状态的多张图，**画布尺寸和锚点要一致**（尤其角色帧的脚底线）。
- 可平铺的素材，左右（或上下）边缘要能无缝接上。
- 换完图后，我需要改代码里的绘制尺寸、去掉对 `reference/*.webp` 的裁切，并跑截图测试检查。

---

## 10. 交付方式：一个 zip

可以直接给一个 zip。放在任意位置，告诉我路径即可。我会先解压到临时文件夹，**自动核对文件名、尺寸和帧数**，把不对的地方列给你，确认后再替换进游戏。

### 10.1 通用要求

1. **格式**：PNG，32 位 RGBA，sRGB，透明底。只有 CG 和房间背景可以用 JPG（质量 ≥ 90）。
2. **尺寸一律按 2 倍画**：下面 10.3 写的就是要交付的 2 倍像素尺寸，**画布必须正好是这个大小**。不要把小图放大交付。
3. **文件名**：全小写英文、下划线分隔，不要空格、中文或版本号（不要写成 `idle_final2.png`）。文件夹和文件名严格按 10.2。
4. **不要把文字画进图里**：按钮字、标题字、按键提示都由代码绘制。游戏 Logo 例外。
5. **同一组图对齐一致**：同一角色或物件的所有状态，画布大小、锚点、朝向都要一样，切换状态时才不会跳。
6. **朝向**：角色、敌人、剪刀、发射器一律**朝右**画，朝左由代码翻转。
7. **动画长条**：帧从左到右排，帧与帧之间**不留空隙**，每帧大小相同。帧数 = 图宽 ÷ 单帧宽。帧数可以和表里不同，在 README 里写明即可。
8. **可平铺的图**：对边要无缝。可平铺的图不留透明边，其他精灵四周留 2–4 px 透明边。
9. **线条粗细统一**：按 2 倍画布计，描边约 4–6 px，所有资源保持一致，不然缩放后粗细不一。
10. **可以只交一部分**：缺的文件会继续用旧图。建议先交 P0。
11. zip 根目录放一个 **README.txt**：列出没交的文件、改过帧数的动画，以及其他想说明的事。

### 10.2 文件夹结构与清单

优先级：**P0** = 游戏里一直看得到，先换；**P1** = 菜单与界面；**P2** = 可选 / 锦上添花。

```
ohnomyhair_art/
├─ README.txt
├─ characters/
│  ├─ twin_tails/   idle run jump fall hang glide carry_glide attack pull   (.png 动画长条)   P0
│  │                hurt dunk land wet_idle                                (.png 可选)       P2
│  ├─ pompadour/    idle run jump fall hang dash parry                     (.png 动画长条)   P0
│  │                hurt dunk land wet_idle                                (.png 可选)       P2
│  └─ portraits/    twin_tails.png  pompadour.png                                            P0
├─ enemies/
│  ├─ boss/         walk shoot windup charge rain dazed hurt dead          (.png)            P0
│  ├─ clipper/      walk.png  stunned.png                                                    P0
│  ├─ dispenser/    idle.png  jammed.png  warning.png                                        P0
│  └─ scissor/      red.png  blue.png  gold.png                                              P0
├─ props/
│  ├─ lever_off.png  lever_on.png                                                            P0
│  ├─ bell_idle.png  bell_rung.png                                                           P0
│  ├─ staff_door_closed.png  staff_door_open.png                                             P0
│  ├─ exit_door_closed.png  exit_door_open.png                                               P0
│  ├─ chair.png  chair_used.png                                                              P0
│  ├─ iron_cold.png  iron_warm.png  iron_hot.png                                             P0
│  ├─ dryer_on.png  dryer_off.png  dryer_air.png                                             P0（air 为 P2）
│  ├─ shower_on.png  shower_off.png  shower_water.png                                        P0（water 为 P2）
│  ├─ gel_top.png  gel_middle.png  gel_bottom.png  gel_break.png                             P0（break 为 P2）
│  ├─ dye_body.png  dye_surface.png                                                          P0
│  ├─ block.png                                                                              P0
│  ├─ tonic.png  hair_clip.png                                                               P0
│  └─ mark_parry.png  mark_catch.png                                                         P2
├─ tiles/           ch1.png  ch2.png  ch3.png  ch4.png                                       P0
├─ backgrounds/     ch1_room1.png … ch1_room4.png, ch2_room1 … ch2_room3,
│                   ch3_room1 … ch3_room4, ch4_room1 … ch4_room4（共 15 张）                   P2
├─ ui/
│  ├─ title/        background.png  logo.png  characters.png                                 P1
│  ├─ map/          background.png  chapter1.png … chapter4.png  chapter4_locked.png
│  │                friends.png  back.png  go.png                                            P1
│  ├─ hud/          heart_full.png  heart_empty.png  room_current.png  room_done.png
│  │                room_todo.png  pause.png  pause_hover.png
│  │                boss_bar.png  boss_seg_full.png  boss_seg_empty.png                      P0
│  ├─ panel/        panel.png  note.png  button_normal.png  button_hover.png
│  │                button_pressed.png  button_disabled.png  focus_ring.png
│  │                tab_selected.png  tab_unselected.png                                     P1
│  ├─ icons/        quit.png  star.png  clip.png  check.png                                  P1
│  ├─ cursor/       scissors_open.png  scissors_closed.png                                   P1
│  └─ app_icon.png                                                                           P1
└─ cg/
   ├─ opening/      cutscene_01_closing_time.png … cutscene_11_escape_together.png（文件名同第 7 节）   P2
   └─ ending/       ending_01_we_did_it.png … ending_07_bad_hair_good_friends.png                      P2
```

### 10.3 精确尺寸（交付像素，已是 2 倍）

**角色**（模板：`docs/art/templates/character_frame_272x256.png`）

- 每帧 **272×256**。**脚底线 y = 208**（每一帧都一样，包括跳跃帧：跳跃时把身体往上画，不要移动脚底参考线）。**水平中心 x = 136**。身体大致在中间 56×88 的框里，头发可以超出。
- 长条宽 = 272 × 帧数：6 帧 = 1632×256，4 帧（jump）= 1088×256，1 帧（hang）= 272×256。
- 头像：**280×200**，脸朝右，透明底。

**敌人**

| 文件 | 画布 | 锚点 / 说明 |
|---|---|---|
| boss/*.png | 每帧 **256×320**，可以是多帧长条 | 脚底在 y = 300、x = 128；**头顶按钮的中心在 (128, 44)**，所有姿势都不能移动它（它是踩踏判定点）；手臂和剪刀画在图里 |
| clipper/walk.png | 每帧 **96×72**，2–4 帧 | 脚底在画布底边、水平居中 |
| clipper/stunned.png | 96×72 | 同上 |
| dispenser/*.png | **72×72** | 喷嘴朝右；画布中心是固定在墙上的点；warning = 即将发射（红灯亮） |
| scissor/*.png | 每帧 **104×52**，2 帧（张开、合上），即 208×52 | 刀尖朝右，画布中心为转轴 |

**机关道具**

| 文件 | 画布 | 说明 |
|---|---|---|
| lever_off / lever_on | **96×96** | 底座在画布底边中间 |
| bell_idle / bell_rung | **64×72** | |
| staff_door_closed / open | **64×256** | 中间 160 px 会被纵向拉伸（门有 3 格或 4 格高），上下各 48 px 不拉伸 |
| exit_door_closed / open | **128×192** | open 状态门上写不写 OPEN 都行（这是唯一允许带字的门） |
| chair / chair_used | **128×150** | 底边贴地 |
| iron_cold / warm / hot | **128×64** | 平放在地面，底边贴地 |
| dryer_on / dryer_off | **296×328** | 底边贴地，出风口朝上 |
| dryer_air | **128×128** | 纵向可平铺的暖风，半透明 |
| shower_on / shower_off | **168×118** | 挂在天花板，出水口朝下 |
| shower_water | **128×128** | 纵向可平铺的水帘，半透明 |
| gel_top / gel_bottom | **128×64** | 发胶墙上下收口 |
| gel_middle | **128×128** | 纵向可平铺 |
| gel_break | 每帧 128×128，4–6 帧 | 碎裂动画（可选） |
| dye_body | **128×128** | 横向可平铺的染发剂 |
| dye_surface | 每帧 128×32，2–4 帧 | 横向可平铺的液面波纹动画 |
| block | **192×192** | 九宫格：四边各 48 px 不拉伸，中间拉伸（平台有 10×1、2×3、1×6 格等） |
| tonic | **48×72** | |
| hair_clip | **72×40** | |
| mark_parry / mark_catch | **20×12** | 地面小贴花 |

**地形砖块**（模板：`docs/art/templates/tile_atlas_256x320.png`）

- 每章一张 **256×320**，每格 **64×64**，4 列 × 5 行，**不留空隙**。
- 前 16 格按编号排（左上为 0，从左到右、从上到下）。编号 = 「上 1 + 右 2 + 下 4 + 左 8」中**有实心邻居的那几边相加**。没有邻居的那一边露在空气里，要画出边缘或台面（模板上的粗棕线就是要画边的位置）。例如 0 = 四面都空的独立方块，15 = 被包在里面。
- 第 5 行：3 格「内部变体」（和 15 一样被包围，只是花纹不同，避免大块地面重复），第 4 格是**单向平台**（搁板，只有上面约 16 px 是实体，其余透明）。

**房间背景**：**2560×1440**，JPG 或 PNG。主体低对比、少细节，不要画看起来像平台或危险物的东西。

**UI**

| 文件 | 画布 | 说明 |
|---|---|---|
| title/background | **2560×1440** | 左下角约 1000×700 的区域要留给三个按钮 |
| title/logo | **1280×660** | 透明底，「OH NO MY HAIR!」 |
| title/characters | **2560×1440** | 透明底，和 background 叠放对齐 |
| map/background | **2560×1440** | 不要画「Where next?」以外的字 |
| map/chapter1–4、chapter4_locked | **440×400** | 透明底 |
| map/friends | **460×180** | 两个角色并排 |
| map/back | **210×140** | 返回箭头 |
| map/go | **200×120** | GO 按钮底图（字由代码写） |
| hud/heart_full / heart_empty | **84×86** | |
| hud/room_current / done / todo | **64×92** | done 可以带勾；current 不要画数字（代码写房号） |
| hud/pause / pause_hover | **128×128** | |
| hud/boss_bar | **760×100** | 血条外框（字由代码写） |
| hud/boss_seg_full / empty | **64×32** | 一格血 |
| panel/panel、note | **192×192** | 九宫格，四边各 48 px 不拉伸 |
| panel/button_* | **192×96** | 九宫格，四边各 32 px 不拉伸 |
| panel/focus_ring | **192×96** | 只有外圈（键盘聚焦时套在按钮外），中间透明 |
| panel/tab_selected / unselected | **160×72** | 九宫格，四边各 24 px |
| icons/* | **80×80** | |
| cursor/scissors_open / closed | **48×48**（唯一不按 2 倍画的） | 鼠标指针按原像素显示，不会缩放；刀尖（点击点）在 (4, 6) |
| app_icon | **1024×1024** | |

**CG**：**1920×1080**，文件名和第 7 节完全一致。

### 10.4 我收到 zip 后会做什么

1. 解压到临时文件夹，用脚本逐个核对：文件名、画布尺寸、长条宽度是否是单帧宽的整数倍、是否透明底。
2. 列出问题清单给你（缺了什么、尺寸不对、多出来的文件），你确认或补图。
3. 替换进 `assets/art/`，改代码里的绘制尺寸和锚点，去掉对 `reference/*.webp` 的裁切。
4. 跑全部测试和截图测试，把截图发给你看，再决定是否提交。
