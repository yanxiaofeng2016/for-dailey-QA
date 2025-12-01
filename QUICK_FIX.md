# 500.perlbench_r 错误快速修复指南

## 快速诊断

运行诊断脚本：
```bash
./diagnose-perlbench-errors.sh
```

## 常见问题及快速解决方案

### 问题 1: 内存不足（最常见）

**症状**: 多个副本（特别是高编号副本）同时失败

**快速修复**:
```bash
# 方案 A: 减少并行副本数
runcpu --config=<config_name> --copies=8 500.perlbench_r

# 方案 B: 检查并增加 swap
free -h
sudo swapon --show
# 如果需要，创建 swap 文件（需要 root 权限）
```

### 问题 2: OOM Killer 触发

**症状**: dmesg 中看到 "Out of memory" 或 "Killed process"

**快速修复**:
```bash
# 检查 OOM 日志
dmesg | grep -i "out of memory\|killed process"

# 减少副本数或增加内存
runcpu --config=<config_name> --copies=4 500.perlbench_r
```

### 问题 3: 依赖库缺失

**症状**: ldd 显示 "not found"

**快速修复**:
```bash
# 找到二进制文件
find /root/SPECCPU -name "perlbench_r_base.*" -type f

# 检查依赖
ldd <binary_path> | grep "not found"

# 安装缺失的库（根据系统类型）
# RHEL/CentOS:
yum install <missing_library>-devel

# Debian/Ubuntu:
apt-get install <missing_library>-dev
```

### 问题 4: 磁盘空间不足

**症状**: 测试无法写入文件

**快速修复**:
```bash
# 检查磁盘空间
df -h

# 清理旧的测试结果
rm -rf /root/SPECCPU/result/old_*

# 或指定不同的输出目录
runcpu --config=<config_name> --output_format=all --output_root=/path/to/larger/disk
```

### 问题 5: 系统资源限制

**症状**: ulimit 限制过小

**快速修复**:
```bash
# 检查当前限制
ulimit -a

# 临时增加限制（在运行测试前）
ulimit -u unlimited    # 进程数
ulimit -n 65536        # 文件描述符
ulimit -v unlimited    # 虚拟内存

# 永久修改（编辑 /etc/security/limits.conf，需要 root）
```

## 逐步排查流程

1. **运行诊断脚本**
   ```bash
   ./diagnose-perlbench-errors.sh
   ```

2. **查看详细日志**
   ```bash
   cat /root/SPECCPU/result/CPU2017.021.log | grep -A 20 "perlbench"
   ```

3. **尝试单副本运行**
   ```bash
   runcpu --config=<config_name> --copies=1 --noreportable 500.perlbench_r
   ```

4. **如果单副本成功，逐步增加副本数**
   ```bash
   runcpu --config=<config_name> --copies=2 --noreportable 500.perlbench_r
   runcpu --config=<config_name> --copies=4 --noreportable 500.perlbench_r
   # ... 直到找到最大可用的副本数
   ```

5. **检查配置文件**
   ```bash
   cat /root/SPECCPU/config/*.cfg | grep -A 10 perlbench
   ```

## 联系支持

如果以上方法都无法解决问题，请收集以下信息：

1. 诊断脚本输出
2. 完整的测试日志: `/root/SPECCPU/result/CPU2017.021.log`
3. 系统信息:
   ```bash
   uname -a
   free -h
   df -h
   ulimit -a
   ```
4. 配置文件（去除敏感信息）

## 相关文件

- `perlbench-error-analysis.md` - 详细问题分析
- `diagnose-perlbench-errors.sh` - 自动诊断脚本
