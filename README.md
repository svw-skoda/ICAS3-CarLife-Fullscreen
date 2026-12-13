# ICAS3 CarLife 全屏四件套 · ICAS3 CarLife Fullscreen 4-in-1

> 适用于大众 ICAS3（MIB3）车机的 CarLife 全屏改造套件 —— 由车机上正在稳定运行的整套方案逐文件抓取打包，sha256 与车机现场一致。
>
> A 4-in-1 CarLife fullscreen mod kit for VW ICAS3 (MIB3) head units, packed file-by-file from a working car, with sha256 matching the live unit.

安装包 / Package：`carlife-4in1-install-20261212.tar.gz`（20261212 版）

---

## 中文说明

### 一、这是什么

四个组件协同工作，让 CarLife 投屏真正满屏（1560×700），并在退出后干净还原：

| 组件 | 文件 | 作用 |
| --- | --- | --- |
| CarLife 全屏 | `vw/hmi/Resources/skin1/viewhandler.jar`（1560 版视图，10,465,363 B） | 改它才真正满屏；投屏时推 `full`，非投屏回 `factory` 基线 |
| V20 布局守护 | `data/lge/cfs/cfs-agent20.jar` + `cfs_boot.sh` | attach 进 HMI，250 ms 一拍维持布局；开机等 HMI 起来再 attach |
| 命令桥 V3 | `data/lge/cfs/cfs-bridge-v3.jar` + `cfs-bridge-boot.sh` + `cfs-bridge-wait.sh` | 向 HMI 下达命令的通道：`exit` / `full` / `ping`，实测往返 0–30 ms |
| 补位 V4 | `data/lge/cfs/cfs-seat-v4.jar` | 仅在“舞台与 CARLIFE_MAIN 都是 1560”时校正控制中心 rect，持续异常 300 ms 才补，间隔 ≥1200 ms；不碰舞台/视图/左栏，不白闪、不吃按键，日志 `/tmp/cfs-seat4.log` |
| 顶部下拉手势 | `data/lge/cfs/cfs-gesture.sh` + `gesture.conf` + `cfs-exit.sh` | 顶部 60 px 内下滑 ≥180 px 退出全屏（30 ms）；离开 CarLife 2 秒解除暂停；退出后 10 秒无动作自动回全屏 |

布局行为：

- 投屏中：`full` —— 控制中心 `0,0,1560,700`，隐藏 MainBar
- 非投屏：`factory` 基线 —— 控制中心 `195,0,1365,700`，显示 MainBar

### 二、安装（车机需 root）

```sh
mkdir -p /tmp/cfs4 && tar xzf carlife-4in1-install-20261212.tar.gz -C /tmp/cfs4
sh /tmp/cfs4/install.sh
# 然后必须整车下电、等 30 秒、上电
```

`install.sh` 会自动：校验 sha256 → 把旧文件备份到 `/data/lge/backup/cfs-install-<时间戳>` → 停旧手势守护 → 铺 9 个文件 → 写 viewhandler → 在 `/data/lge/wlan/hook.sh` 的 `run_hook` 里补两行自启。

jar 是 attach 进 HMI 的，viewhandler 也是启动时加载，所以改完必须整车下电上电。

### 三、一键体检

```sh
sh /tmp/cfs4/status.sh
```

逐项检查 HMI 主进程、全屏 viewhandler、V20 守护与心跳、命令桥回执、补位 V4、手势守护与参数、开机自启。注意：`state=factory` 是 CarLife 不在前台时的正常基线，不是失败。

### 四、回退

```sh
sh /tmp/cfs4/uninstall.sh           # 从最近一次 install 备份整体还原
sh /tmp/cfs4/uninstall.sh --purge   # 不还原，直接删四件套 + 用 viewhandler.jar.bak.* 回原厂
```

同样需要整车下电上电。

### 五、红线（务必遵守）

- 不要 `systemctl restart carlife` / `vw-hmi`：attach 的守护会全掉、CarLife 会话断；换 jar 只能整车下电上电
- `/` 是 dm-verity 只读，viewhandler 只能改 `/vw`（rw）上的那份
- V20 与手势共用暂停标志 `/data/lge/cfs/daemon19.off`；手动回全屏：`sh /data/lge/cfs/cfs-exit.sh -r`
- 补位 V4 只补控制中心一条 rect，不要再往里加“补舞台/补视图”，那会抢 HMI 重绘，白闪会回来

### 六、校验

完整 sha256 见包内 `MANIFEST.sha256`，安装脚本自动校验。

---

## English

### What it is

Four components that make CarLife projection truly fullscreen (1560×700) and restore the original layout on exit:

| Component | File | Role |
| --- | --- | --- |
| Fullscreen viewhandler | `vw/hmi/Resources/skin1/viewhandler.jar` (1560 view, 10,465,363 B) | Pushes `full` while projecting, falls back to the `factory` baseline otherwise |
| V20 layout daemon | `data/lge/cfs/cfs-agent20.jar` + `cfs_boot.sh` | Attaches into HMI and keeps the layout at a 250 ms tick; boot script waits for HMI |
| Command bridge V3 | `data/lge/cfs/cfs-bridge-v3.jar` + boot/wait scripts | Control channel into HMI: `exit` / `full` / `ping`, 0–30 ms round trip |
| Seat-fill V4 | `data/lge/cfs/cfs-seat-v4.jar` | Corrects the control-centre rect only when both stage and `CARLIFE_MAIN` are 1560, after 300 ms of mismatch, ≥1200 ms apart; touches nothing else, so no white flash and no lost keystrokes. Log: `/tmp/cfs-seat4.log` |
| Top-swipe gesture | `data/lge/cfs/cfs-gesture.sh` + `gesture.conf` + `cfs-exit.sh` | Swipe down ≥180 px within the top 60 px to exit fullscreen (30 ms); auto-pause lift 2 s after leaving CarLife; auto-restore fullscreen after 10 s idle |

Layout behaviour:

- Projecting: `full` — control centre `0,0,1560,700`, MainBar hidden
- Not projecting: `factory` baseline — control centre `195,0,1365,700`, MainBar visible

### Install (root required on the head unit)

```sh
mkdir -p /tmp/cfs4 && tar xzf carlife-4in1-install-20261212.tar.gz -C /tmp/cfs4
sh /tmp/cfs4/install.sh
# Then power-cycle the car: OFF, wait 30 s, ON
```

`install.sh` verifies sha256, backs up existing files to `/data/lge/backup/cfs-install-<timestamp>`, stops the old gesture daemon, deploys the 9 files, writes the viewhandler, and appends two autostart lines into `run_hook` of `/data/lge/wlan/hook.sh`.

The jars attach into HMI and the viewhandler loads at boot, so a full power cycle is mandatory.

### Health check

```sh
sh /tmp/cfs4/status.sh
```

Checks HMI process, viewhandler size, V20 daemon and heartbeat, bridge reply, V4 seat-fill, gesture daemon and parameters, and autostart entries. `state=factory` is the normal baseline when CarLife is not in the foreground — it is not a failure.

### Rollback

```sh
sh /tmp/cfs4/uninstall.sh           # restore from the latest install backup
sh /tmp/cfs4/uninstall.sh --purge   # delete everything and restore the factory viewhandler
```

A full power cycle is required afterwards as well.

### Ground rules

- Never `systemctl restart carlife` / `vw-hmi`: attached daemons drop and the CarLife session dies. To swap a jar, power-cycle the car.
- `/` is dm-verity read-only; only the copy of the viewhandler on `/vw` (rw) can be modified.
- V20 and the gesture share the pause flag `/data/lge/cfs/daemon19.off`; manual fullscreen restore: `sh /data/lge/cfs/cfs-exit.sh -r`.
- V4 corrects only the control-centre rect. Do not add stage/view correction to it — it fights HMI redraws and the white flash comes back.

### Verify

Full sha256 values are in `MANIFEST.sha256` inside the package; the installer checks them automatically.

---

## 免责声明 / Disclaimer

仅供个人车辆研究与自用，修改车机存在风险（变砖、保修失效等），请自行评估并保留备份。
For personal research and own-vehicle use only. Modifying a head unit carries risk (bricking, warranty void); evaluate carefully and keep backups.
