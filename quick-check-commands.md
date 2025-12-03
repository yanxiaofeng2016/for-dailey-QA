# AMD CPU 硬件缓解措施 - 快速检查命令

## 🚀 一键检查（推荐）

```bash
# 运行检查脚本
./check_amd_mitigations.sh
```

## 📋 手动检查命令

### 1. 查看 CPU 型号
```bash
lscpu | grep "Model name"
```

### 2. 查看所有漏洞状态（最重要）
```bash
# 查看所有漏洞
for f in /sys/devices/system/cpu/vulnerabilities/*; do 
    echo "=== $(basename $f) ==="
    cat "$f"
    echo
done
```

### 3. 重点检查三个漏洞
```bash
# Retbleed（最关键）
cat /sys/devices/system/cpu/vulnerabilities/retbleed

# Spectre V2
cat /sys/devices/system/cpu/vulnerabilities/spectre_v2

# Speculative Store Bypass
cat /sys/devices/system/cpu/vulnerabilities/spec_store_bypass
```

### 4. 检查硬件特性标志
```bash
# 查看是否支持 PSFD（Retbleed 硬件缓解的关键标志）
grep -m1 flags /proc/cpuinfo | grep -o "psfd"

# 查看所有相关标志
grep -m1 flags /proc/cpuinfo | tr ' ' '\n' | grep -E "ibrs|ibpb|ssbd|stibp|amd_|psfd"
```

## 🔍 如何判断硬件是否已缓解

### Retbleed 硬件缓解判断

**✅ 硬件已缓解（Zen 3+）：**
```bash
cat /sys/devices/system/cpu/vulnerabilities/retbleed
# 输出应包含: "Not affected" 或 "PSFD"
```

**或者检查 CPU 标志：**
```bash
grep -m1 flags /proc/cpuinfo | grep -q "psfd" && echo "✅ 硬件已缓解" || echo "❌ 需要软件缓解"
```

### Spectre V2 硬件缓解判断

**✅ 硬件已缓解：**
```bash
cat /sys/devices/system/cpu/vulnerabilities/spectre_v2
# 输出应包含: "IBRS" 而不是 "Retpolines"
```

**检查 CPU 标志：**
```bash
grep -m1 flags /proc/cpuinfo | grep -q "ibrs" && echo "✅ 支持硬件缓解" || echo "❌ 不支持"
```

## 📊 AMD 架构对照

| 架构 | 检查方法 | Retbleed | Spectre V2 |
|------|---------|----------|------------|
| **Zen 1/2** | 无 `psfd` 标志 | ❌ 软件缓解 | ⚠️ 部分硬件 |
| **Zen 3+** | 有 `psfd` 标志 | ✅ 硬件缓解 | ✅ 硬件缓解 |

## 💡 快速判断脚本

```bash
# 一行命令判断 Retbleed 硬件缓解
[ -f /sys/devices/system/cpu/vulnerabilities/retbleed ] && \
  (grep -qi "not affected\|psfd" /sys/devices/system/cpu/vulnerabilities/retbleed && \
   echo "✅ Retbleed: 硬件已缓解" || \
   echo "⚠️  Retbleed: 需要软件缓解")

# 一行命令判断 Spectre V2 硬件缓解
[ -f /sys/devices/system/cpu/vulnerabilities/spectre_v2 ] && \
  (grep -qi "ibrs" /sys/devices/system/cpu/vulnerabilities/spectre_v2 && \
   echo "✅ Spectre V2: 硬件缓解" || \
   echo "⚠️  Spectre V2: 软件缓解")
```

## 🎯 最关键的检查点

对于 **Retbleed**（这是 AMD CPU 最重要的区别点）：

1. **Zen 1/2**: 需要软件缓解，有性能开销
2. **Zen 3+**: 硬件已缓解，无性能开销

检查命令：
```bash
# 方法1：查看漏洞状态
cat /sys/devices/system/cpu/vulnerabilities/retbleed

# 方法2：检查 PSFD 标志（最直接）
grep -m1 flags /proc/cpuinfo | grep psfd
```

如果看到 `psfd` 标志或 `Not affected`，说明硬件已缓解！
