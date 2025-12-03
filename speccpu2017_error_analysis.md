# SPEC CPU 2017 错误分析

## 错误信息
```
reportable' flag not set during run
600.perlbench_s (base) did not have enough runs!
648.exchange2_s (base) did not have enough runs!
657.xz_s (base) did not have enough runs!
... (等多个测试用例)
```

## 问题原因分析

### 1. **主要原因：未设置 reportable 标志**
- SPEC CPU 2017 区分两种运行模式：
  - **Reportable runs（可报告运行）**: 正式的、可提交的测试结果
  - **Non-reportable runs（非可报告运行）**: 用于测试和调试

### 2. **"did not have enough runs" 的原因**
SPEC CPU 2017 要求：
- **Speed metrics (SPECspeed)**: 至少需要 **3 次**成功运行
- **Rate metrics (SPECrate)**: 至少需要 **3 次**成功运行
- 如果运行次数不足，无法生成有效的统计结果

## 解决方案

### 方案 1：使用 --reportable 标志运行（推荐）

```bash
# 运行 SPECspeed 2017 Integer
runcpu --config=your_config.cfg --reportable --iterations=3 intspeed

# 运行 SPECrate 2017 Integer
runcpu --config=your_config.cfg --reportable --iterations=3 intrate

# 运行 SPECspeed 2017 Floating Point
runcpu --config=your_config.cfg --reportable --iterations=3 fpspeed

# 运行 SPECrate 2017 Floating Point
runcpu --config=your_config.cfg --reportable --iterations=3 fprate
```

### 方案 2：在配置文件中设置

编辑您的配置文件（通常在 `config/` 目录下），添加或修改：

```cfg
# 在配置文件的全局部分添加
reportable = 1
iterations = 3

# 或者在 default 段添加
default:
   reportable = 1
   iterations = 3
```

### 方案 3：如果只是测试（非正式结果）

如果您不需要正式的可报告结果，可以：

```bash
# 运行单次测试（快速验证）
runcpu --config=your_config.cfg --iterations=1 --noreportable intspeed

# 或者运行 3 次但不要求 reportable
runcpu --config=your_config.cfg --iterations=3 --noreportable intspeed
```

## 常见问题排查

### 1. 检查当前运行命令
查看您使用的 runcpu 命令是否包含：
- `--reportable` 标志
- `--iterations=3` 或更多

### 2. 检查配置文件
```bash
# 查找配置文件位置
cd $SPEC
ls config/

# 检查配置文件内容
grep -E "reportable|iterations" config/your_config.cfg
```

### 3. 查看日志文件
```bash
# 查看最近的运行日志
cd $SPEC/result
ls -lt *.txt | head -5

# 查看具体错误
cat result/<最新的结果文件>.txt
```

### 4. 检查是否有测试失败
某些测试可能运行失败，导致成功运行次数不足：
```bash
# 查看结果目录
cd $SPEC/result
grep -i "error\|fail" *.txt
```

## 完整运行示例

```bash
# 1. 设置环境变量
cd /path/to/spec/cpu2017
source shrc

# 2. 运行完整的 reportable 测试
runcpu --config=myconfig.cfg \
       --reportable \
       --iterations=3 \
       --tune=base \
       --size=ref \
       intspeed

# 3. 等待测试完成后查看结果
cd result
ls -lt *.txt | head -1
```

## 时间估算

请注意，使用 `--reportable --iterations=3` 运行完整测试组需要较长时间：
- **SPECspeed**: 约 6-12 小时（取决于硬件性能）
- **SPECrate**: 可能需要更长时间

## 验证结果

运行完成后，检查结果文件：

```bash
cd $SPEC/result
# 查看最新的结果
cat CINT2017.*.txt  # 整数测试结果
cat CFP2017.*.txt   # 浮点测试结果

# 或使用 SPEC 工具格式化输出
cd $SPEC
rawformat --output=html result/<your_raw_file>
```

## 快速解决步骤

1. **立即解决**：
   ```bash
   runcpu --config=your_config.cfg --reportable --iterations=3 intspeed
   ```

2. **如果时间紧迫，只测试一个基准**：
   ```bash
   runcpu --config=your_config.cfg --reportable --iterations=3 600.perlbench_s
   ```

3. **验证配置是否正确**：
   ```bash
   runcpu --config=your_config.cfg --action=validate 600.perlbench_s
   ```

## 注意事项

- ⚠️ **不要中断测试**：每次中断都会导致该轮运行失败
- ⚠️ **确保系统稳定**：运行期间避免其他重负载任务
- ⚠️ **检查磁盘空间**：确保有足够的空间存储结果（建议至少 50GB 可用）
- ⚠️ **关闭性能调节**：禁用 CPU 频率缩放、turbo boost 等可能影响结果的特性（如果需要一致性）

## 相关文档

- SPEC CPU 2017 运行规则：`$SPEC/Docs/runrules.html`
- 配置文件说明：`$SPEC/Docs/config.html`
- FAQ：`$SPEC/Docs/faq.html`
