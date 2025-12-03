# 如何查看 AMD CPU 硬件缓解措施状态

## 快速检查方法

### 1. 查看 CPU 型号和架构

```bash
# 方法1：查看 CPU 信息
cat /proc/cpuinfo | grep -E "model name|vendor_id|cpu family|model|stepping"

# 方法2：使用 lscpu（更易读）
lscpu | grep -E "Model name|Architecture|CPU family|Model|Stepping"

# 方法3：查看 CPU 详细信息
lscpu
```

### 2. 查看内核报告的漏洞状态（最重要）

```bash
# 查看所有漏洞状态
ls -la /sys/devices/system/cpu/vulnerabilities/

# 查看每个漏洞的详细状态
cat /sys/devices/system/cpu/vulnerabilities/spectre_v2
cat /sys/devices/system/cpu/vulnerabilities/spec_store_bypass
cat /sys/devices/system/cpu/vulnerabilities/retbleed

# 一次性查看所有漏洞
for vuln in /sys/devices/system/cpu/vulnerabilities/*; do
    echo "=== $(basename $vuln) ==="
    cat "$vuln"
    echo
done
```

### 3. 查看 CPU 特性标志（硬件支持）

```bash
# 查看所有 CPU 特性标志
cat /proc/cpuinfo | grep flags

# 查看特定缓解措施相关的标志
cat /proc/cpuinfo | grep flags | grep -E "ibrs|ibpb|ssbd|stibp|amd_stibp|amd_ssbd|psfd"

# 更详细的查看
grep -E "ibrs|ibpb|ssbd|stibp|amd_stibp|amd_ssbd|psfd" /proc/cpuinfo
```

### 4. 使用专用检查脚本

创建一个检查脚本：

```bash
#!/bin/bash
# check_amd_mitigations.sh

echo "=== AMD CPU 硬件缓解措施检查 ==="
echo

# 1. CPU 信息
echo "【CPU 信息】"
echo "型号: $(lscpu | grep 'Model name' | cut -d: -f2 | xargs)"
echo "架构: $(lscpu | grep 'Architecture' | cut -d: -f2 | xargs)"
echo "CPU 系列: $(lscpu | grep 'CPU family' | cut -d: -f2 | xargs)"
echo "型号编号: $(lscpu | grep '^Model:' | cut -d: -f2 | xargs)"
echo

# 2. 漏洞状态
echo "【漏洞状态】"
if [ -d /sys/devices/system/cpu/vulnerabilities ]; then
    for vuln in /sys/devices/system/cpu/vulnerabilities/*; do
        echo "$(basename $vuln):"
        cat "$vuln" | sed 's/^/  /'
        echo
    done
else
    echo "  无法访问漏洞信息（可能需要 root 权限）"
fi

# 3. CPU 特性标志
echo "【CPU 硬件特性标志】"
flags=$(grep -m1 flags /proc/cpuinfo)

# 检查关键标志
echo "IBRS (Indirect Branch Restricted Speculation):"
if echo "$flags" | grep -q "ibrs"; then
    echo "  ✅ 支持"
else
    echo "  ❌ 不支持"
fi

echo "IBPB (Indirect Branch Predictor Barrier):"
if echo "$flags" | grep -q "ibpb"; then
    echo "  ✅ 支持"
else
    echo "  ❌ 不支持"
fi

echo "SSBD (Speculative Store Bypass Disable):"
if echo "$flags" | grep -q "ssbd"; then
    echo "  ✅ 支持"
else
    echo "  ❌ 不支持"
fi

echo "AMD SSBD:"
if echo "$flags" | grep -q "amd_ssbd"; then
    echo "  ✅ 支持"
else
    echo "  ❌ 不支持"
fi

echo "STIBP (Single Thread Indirect Branch Predictors):"
if echo "$flags" | grep -q "stibp"; then
    echo "  ✅ 支持"
else
    echo "  ❌ 不支持"
fi

echo "AMD STIBP:"
if echo "$flags" | grep -q "amd_stibp"; then
    echo "  ✅ 支持"
else
    echo "  ❌ 不支持"
fi

echo "PSFD (Predictive Store Forwarding Disable) - Zen 4+:"
if echo "$flags" | grep -q "psfd"; then
    echo "  ✅ 支持（Zen 4+ 硬件缓解 Retbleed）"
else
    echo "  ❌ 不支持"
fi

echo
echo "【完整 CPU 标志】"
echo "$flags" | tr ' ' '\n' | grep -E "ibrs|ibpb|ssbd|stibp|amd_|psfd" | sort -u
```

## 如何解读结果

### Spectre V2 状态解读

```bash
cat /sys/devices/system/cpu/vulnerabilities/spectre_v2
```

**可能的输出：**
- `Mitigation: Retpolines, IBPB: conditional, IBRS_FW, STIBP: conditional, RSB filling`
  - 使用软件缓解（Retpolines）
- `Mitigation: Retpolines, IBPB: always-on, IBRS_FW, STIBP: always-on, RSB filling`
  - 使用硬件+软件缓解
- `Mitigation: IBRS, IBPB: always-on, STIBP: always-on, RSB filling`
  - 主要使用硬件缓解（较新的 CPU）

### Retbleed 状态解读

```bash
cat /sys/devices/system/cpu/vulnerabilities/retbleed
```

**可能的输出：**
- `Vulnerable: AMD Zen1/2-based microarchitectures`
  - Zen 1/2 受影响，需要软件缓解
- `Mitigation: untrained return thunk; SMT disabled`
  - 使用软件缓解
- `Not affected` 或 `Mitigation: PSFD`
  - Zen 3+ 硬件缓解（PSFD = Predictive Store Forwarding Disable）

### SSB 状态解读

```bash
cat /sys/devices/system/cpu/vulnerabilities/spec_store_bypass
```

**可能的输出：**
- `Vulnerable`
  - 未启用缓解
- `Mitigation: Speculative Store Bypass disabled via prctl and seccomp`
  - 使用软件缓解
- `Mitigation: Speculative Store Bypass disabled via prctl`
  - 使用软件缓解

## AMD 架构与硬件缓解对照表

| AMD 架构 | 代号 | Retbleed 硬件缓解 | Spectre V2 硬件缓解 | 检查方法 |
|---------|------|------------------|-------------------|---------|
| Zen 1 | Naples/Raven Ridge | ❌ 无 | 部分（IBPB） | 检查 PSFD 标志 |
| Zen+ | Pinnacle Ridge | ❌ 无 | 部分（IBPB） | 检查 PSFD 标志 |
| Zen 2 | Rome/Matisse | ❌ 无 | 部分（IBPB） | 检查 PSFD 标志 |
| Zen 3 | Milan/Vermeer | ✅ PSFD | ✅ IBRS/IBPB | 检查 PSFD 标志 |
| Zen 3+ | Rembrandt | ✅ PSFD | ✅ IBRS/IBPB | 检查 PSFD 标志 |
| Zen 4 | Genoa/Raphael | ✅ PSFD | ✅ IBRS/IBPB | 检查 PSFD 标志 |

## 一键检查命令

```bash
# 完整检查（复制粘贴运行）
echo "=== CPU 信息 ===" && \
lscpu | grep -E "Model name|Architecture|CPU family|Model" && \
echo -e "\n=== 漏洞状态 ===" && \
for f in /sys/devices/system/cpu/vulnerabilities/*; do \
    echo "$(basename $f): $(cat $f | head -1)"; \
done && \
echo -e "\n=== 硬件特性 ===" && \
grep -m1 flags /proc/cpuinfo | tr ' ' '\n' | grep -E "ibrs|ibpb|ssbd|stibp|amd_|psfd" | sort -u
```

## 判断标准

### ✅ 硬件已缓解（Retbleed）
- `/sys/devices/system/cpu/vulnerabilities/retbleed` 显示 `Not affected` 或包含 `PSFD`
- CPU 标志中包含 `psfd`
- CPU 型号为 Zen 3 (Milan/Vermeer) 或更新

### ✅ 硬件已缓解（Spectre V2）
- `/sys/devices/system/cpu/vulnerabilities/spectre_v2` 显示 `IBRS` 而不是 `Retpolines`
- CPU 标志中包含 `ibrs` 和 `ibpb`
- 较新的 AMD CPU（Zen 3+）

### ⚠️ 需要软件缓解
- 漏洞状态显示 `Mitigation: Retpolines` 或 `Mitigation: untrained return thunk`
- 没有 `psfd` 标志（对于 Retbleed）
- 性能会有一定开销

## 注意事项

1. **需要 root 权限**：某些检查可能需要 root 权限
2. **内核版本**：较新的内核版本才能正确识别硬件缓解措施
3. **BIOS/UEFI 设置**：某些缓解措施可能需要在 BIOS 中启用
4. **微码更新**：确保系统微码是最新的
