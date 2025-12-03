# SPEC CPU 2017 错误修复和快速验证工具包

## 🎯 问题描述

您遇到的错误：
```
reportable' flag not set during run
600.perlbench_s (base) did not have enough runs!
```

**原因**：原始脚本缺少 `--reportable` 或 `--noreportable` 标志

**解决方案**：使用本工具包中修复后的脚本 ✅

---

## 📦 工具包内容

| 文件 | 类型 | 用途 |
|------|------|------|
| **run_base_onetime.sh** | 脚本 | 修复版原始脚本（8小时） |
| **run_base_quicktest.sh** | 脚本 | 可配置快速测试（可选test/ref） |
| **run_single_quicktest.sh** | 脚本 | 单套件验证（5分钟） |
| **speccpu2017_error_analysis.md** | 文档 | 详细错误分析 |
| **脚本使用说明.md** | 文档 | 完整使用指南 |
| **快速命令参考.md** | 文档 | 命令速查表 |
| **修改总结.md** | 文档 | 修改内容总结 |

---

## 🚀 快速开始（3步）

### 步骤 1: 准备环境

```bash
# 进入 SPEC 安装目录
cd /root/cpu2017_install  # 替换为你的路径

# 复制脚本到该目录
cp /path/to/run_*.sh .

# 设置权限
chmod +x run_*.sh

# 加载环境
. ./shrc
```

### 步骤 2: 首次验证（5分钟）

```bash
# 运行单套件快速测试
./run_single_quicktest.sh
```

### 步骤 3: 完整测试（8小时）

```bash
# 如果验证成功，运行完整测试
./run_base_onetime.sh
```

---

## 🎯 选择合适的脚本

### 场景 1: 我只想验证环境配置是否正确 ⚡
```bash
./run_single_quicktest.sh
```
- ⏱️ 时间：**5分钟**
- 📊 测试：1个套件，test数据集
- 🎯 目的：快速验证

### 场景 2: 我想快速看看性能大概如何 🚀
```bash
./run_base_quicktest.sh  # 默认使用 test 数据集
```
- ⏱️ 时间：**30分钟**
- 📊 测试：4个套件，test数据集
- 🎯 目的：快速性能评估

### 场景 3: 我需要准确的性能数据（非正式）📊
```bash
./run_base_onetime.sh
```
- ⏱️ 时间：**8小时**
- 📊 测试：4个套件，ref数据集，1次运行
- 🎯 目的：完整性能测试

### 场景 4: 我需要正式可提交的结果 📝
```bash
# 需要手动运行或修改脚本
runcpu --config=hygon-gcc.cfg --reportable -n 3 --tune base intspeed
```
- ⏱️ 时间：**24小时+**
- 📊 测试：4个套件，ref数据集，3次运行
- 🎯 目的：正式报告

---

## 🔍 核心修改说明

### 原始脚本（有错误）
```bash
runcpu --action run -C 32 -c hygon-gcc.cfg --tune base -l -n 1 -o all intrate
```
❌ 缺少 reportable 标志

### 修复后的脚本
```bash
runcpu --action run -C 32 -c hygon-gcc.cfg --tune base -l --noreportable -n 1 -o all intrate
```
✅ 添加了 `--noreportable` 标志

---

## 📊 脚本对比

| 特性 | run_single_quicktest.sh | run_base_quicktest.sh | run_base_onetime.sh |
|------|------------------------|---------------------|-------------------|
| **测试范围** | 1个套件 | 4个套件 | 4个套件 |
| **默认数据集** | test | test（可配置） | ref |
| **运行时间** | 5分钟 | 30分钟 | 8小时 |
| **可配置** | ✅ 切换套件 | ✅ 切换模式 | ❌ 固定 |
| **推荐场景** | 首次验证 | 快速测试 | 完整测试 |

---

## 📚 详细文档

### 1. 错误分析
```bash
cat speccpu2017_error_analysis.md
```
包含：
- 详细的错误原因分析
- 多种解决方案
- 故障排查步骤

### 2. 脚本使用说明
```bash
cat 脚本使用说明.md
```
包含：
- 三个脚本的详细说明
- 使用场景推荐
- 时间估算对比

### 3. 快速命令参考
```bash
cat 快速命令参考.md
```
包含：
- 常用命令速查
- 参数说明
- 实用技巧

### 4. 修改总结
```bash
cat 修改总结.md
```
包含：
- 修改内容对比
- 性能对比表
- 常见问题解答

---

## ⚙️ 脚本配置说明

### run_base_quicktest.sh 模式切换

编辑脚本，找到这一部分：

```bash
# 选项1: 极速验证 - test 数据集 (几分钟)
QUICK_MODE="--noreportable --size=test -n 1"

# 选项2: 标准验证 - ref 数据集 (1-2小时)
# QUICK_MODE="--noreportable -n 1"

# 选项3: 正式测试 - reportable (6-12小时)
# QUICK_MODE="--reportable -n 3"
```

取消注释想要的模式即可。

### run_single_quicktest.sh 套件切换

编辑脚本，找到这一部分：

```bash
# 选项1: Int Speed (最快，推荐)
TEST_SUITE="intspeed"

# 选项2: Int Rate
# TEST_SUITE="intrate"

# 选项3: FP Speed
# TEST_SUITE="fpspeed"

# 选项4: FP Rate
# TEST_SUITE="fprate"
```

取消注释想要的套件即可。

---

## 🔧 系统要求

### 必需条件
- ✅ SPEC CPU 2017 已安装
- ✅ 配置文件存在（hygon-gcc.cfg）
- ✅ root 权限（用于清理缓存）
- ✅ 磁盘空间 ≥ 50GB

### 检查方法
```bash
# 检查 SPEC 环境
. ./shrc
echo $SPEC

# 检查配置文件
ls -l config/hygon-gcc.cfg

# 检查磁盘空间
df -h .
```

---

## 📈 查看结果

### 快速查看
```bash
# 进入结果目录
cd result/

# 列出所有结果
ls -lt *.txt

# 查看整数测试结果
cat CINT2017.*.txt

# 查看浮点测试结果
cat CFP2017.*.txt
```

### 生成 HTML 报告
```bash
cd $SPEC
rawformat --output=html result/CPU2017.001.rsf
```

---

## ⚠️ 注意事项

### 运行前
- ✅ 确保系统稳定
- ✅ 关闭不必要的后台任务
- ✅ 检查磁盘空间充足

### 运行中
- ⚠️ 不要中断测试（会浪费时间）
- ⚠️ 避免运行其他重负载任务
- ⚠️ 可以监控但不要干预

### 运行后
- 📊 检查结果文件是否生成
- 🔍 查看是否有错误日志
- 📁 备份重要结果

---

## 🛠️ 故障排查

### 问题 1: 脚本无法执行
```bash
# 解决: 添加执行权限
chmod +x run_*.sh
```

### 问题 2: 找不到 runcpu 命令
```bash
# 解决: 加载环境
. ./shrc
```

### 问题 3: 权限错误（drop_caches）
```bash
# 解决: 使用 root 运行
sudo ./run_base_onetime.sh
```

### 问题 4: 磁盘空间不足
```bash
# 检查空间
df -h .

# 清理旧结果
rm -rf benchspec/CPU/*/run/*
rm -rf result/*.backup
```

### 问题 5: 测试失败
```bash
# 查看错误日志
find benchspec/CPU/*/run/ -name "*.err" -exec cat {} \;

# 查看结果日志
cd result/
cat *.log
```

---

## 💡 使用技巧

### 后台运行（推荐）
```bash
# 使用 nohup
nohup ./run_base_onetime.sh > test.log 2>&1 &

# 查看进度
tail -f test.log
```

### 监控进度
```bash
# 查看正在运行的测试
ps aux | grep runcpu

# 查看 CPU 使用
top -u root | grep runcpu
```

### 定时任务（可选）
```bash
# 晚上自动运行
echo "0 22 * * * cd /root/cpu2017_install && ./run_base_onetime.sh" | crontab -
```

---

## 📞 需要帮助？

### 查看文档
```bash
# 错误分析
cat speccpu2017_error_analysis.md

# 使用说明
cat 脚本使用说明.md

# 命令参考
cat 快速命令参考.md
```

### SPEC 官方文档
```bash
cd $SPEC/Docs
ls *.html
firefox runrules.html  # 查看运行规则
```

### 常用帮助命令
```bash
# runcpu 帮助
runcpu --help

# 查看版本
runcpu --version
```

---

## ✅ 完整工作流示例

### 第一次使用

```bash
# 1. 设置环境
cd /root/cpu2017_install
. ./shrc
chmod +x run_*.sh

# 2. 快速验证（5分钟）
./run_single_quicktest.sh

# 3. 检查结果
cd result/
ls -lt *.txt | head -1
cat <最新结果文件>

# 4. 如果成功，运行完整测试（8小时）
cd ..
nohup ./run_base_onetime.sh > fulltest.log 2>&1 &

# 5. 监控进度
tail -f fulltest.log

# 6. 测试完成后查看结果
cd result/
cat CINT2017.*.txt
cat CFP2017.*.txt
```

---

## 🎉 总结

### 核心优势
- ✅ 修复了 reportable 错误
- ✅ 提供三种速度选择
- ✅ 详细的使用文档
- ✅ 完整的故障排查指南

### 推荐流程
1. 首次验证 → `run_single_quicktest.sh` (5分钟)
2. 快速测试 → `run_base_quicktest.sh` (30分钟)
3. 完整测试 → `run_base_onetime.sh` (8小时)
4. 正式结果 → 手动 reportable 运行 (24小时)

### 立即开始
```bash
./run_single_quicktest.sh
```

---

**祝测试顺利！** 🚀
