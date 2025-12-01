#!/bin/bash
# SPEC CPU 2017 500.perlbench_r 错误诊断脚本

echo "=========================================="
echo "500.perlbench_r 错误诊断工具"
echo "=========================================="
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 检查函数
check_status() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $2"
    else
        echo -e "${RED}✗${NC} $2"
    fi
}

# 1. 检查系统内存
echo "1. 检查系统内存..."
echo "----------------------------------------"
MEM_TOTAL=$(free -m | awk '/^Mem:/ {print $2}')
MEM_AVAIL=$(free -m | awk '/^Mem:/ {print $7}')
MEM_USED_PERCENT=$(free | awk '/^Mem:/ {printf "%.1f", $3/$2 * 100}')
echo "总内存: ${MEM_TOTAL} MB"
echo "可用内存: ${MEM_AVAIL} MB"
echo "内存使用率: ${MEM_USED_PERCENT}%"

if (( $(echo "$MEM_AVAIL < 4096" | bc -l) )); then
    echo -e "${YELLOW}警告: 可用内存可能不足，建议至少 4GB 用于 SPECrate 测试${NC}"
fi
echo ""

# 2. 检查磁盘空间
echo "2. 检查磁盘空间..."
echo "----------------------------------------"
df -h / | tail -1 | awk '{print "根分区使用率: " $5 " (可用: " $4 ")"}'
df -h /root 2>/dev/null | tail -1 | awk '{print "/root 使用率: " $5 " (可用: " $4 ")"}'
echo ""

# 3. 检查 OOM Killer
echo "3. 检查 OOM Killer 日志..."
echo "----------------------------------------"
OOM_COUNT=$(dmesg | grep -i "out of memory\|killed process" | wc -l)
if [ $OOM_COUNT -gt 0 ]; then
    echo -e "${RED}发现 $OOM_COUNT 条 OOM 相关日志${NC}"
    dmesg | grep -i "out of memory\|killed process" | tail -5
else
    echo -e "${GREEN}未发现 OOM 相关日志${NC}"
fi
echo ""

# 4. 检查系统限制
echo "4. 检查系统资源限制..."
echo "----------------------------------------"
echo "当前 ulimit 设置:"
ulimit -a | grep -E "max user processes|virtual memory|file descriptors"
echo ""

# 5. 检查进程数
echo "5. 检查系统进程数..."
echo "----------------------------------------"
PROC_COUNT=$(ps aux | wc -l)
echo "当前进程数: $PROC_COUNT"
MAX_PROCS=$(ulimit -u)
if [ "$MAX_PROCS" != "unlimited" ]; then
    PROC_USAGE=$(echo "scale=1; $PROC_COUNT * 100 / $MAX_PROCS" | bc)
    echo "进程数使用率: ${PROC_USAGE}% (限制: $MAX_PROCS)"
fi
echo ""

# 6. 检查文件描述符
echo "6. 检查文件描述符使用情况..."
echo "----------------------------------------"
FD_COUNT=$(lsof 2>/dev/null | wc -l)
FD_LIMIT=$(ulimit -n)
if [ "$FD_LIMIT" != "unlimited" ]; then
    FD_USAGE=$(echo "scale=1; $FD_COUNT * 100 / $FD_LIMIT" | bc)
    echo "文件描述符使用: $FD_COUNT / $FD_LIMIT (${FD_USAGE}%)"
else
    echo "文件描述符使用: $FD_COUNT (无限制)"
fi
echo ""

# 7. 检查 SPEC CPU 日志
echo "7. 检查 SPEC CPU 日志..."
echo "----------------------------------------"
if [ -f "/root/SPECCPU/result/CPU2017.021.log" ]; then
    echo "找到主日志文件"
    PERLBENCH_ERRORS=$(grep -c "perlbench.*non-zero return code" /root/SPECCPU/result/CPU2017.021.log 2>/dev/null || echo "0")
    echo "perlbench 错误数量: $PERLBENCH_ERRORS"
    
    if [ $PERLBENCH_ERRORS -gt 0 ]; then
        echo ""
        echo "最近的 perlbench 错误:"
        grep "perlbench.*non-zero return code" /root/SPECCPU/result/CPU2017.021.log | tail -5
    fi
else
    echo -e "${YELLOW}未找到日志文件: /root/SPECCPU/result/CPU2017.021.log${NC}"
fi
echo ""

# 8. 检查 Perl 依赖
echo "8. 检查 Perl 运行时依赖..."
echo "----------------------------------------"
if command -v perl &> /dev/null; then
    PERL_VERSION=$(perl -v | head -2 | tail -1)
    echo "Perl 版本: $PERL_VERSION"
else
    echo -e "${YELLOW}未找到 Perl 命令${NC}"
fi
echo ""

# 9. 检查编译的二进制文件
echo "9. 检查 perlbench 二进制文件..."
echo "----------------------------------------"
PERLBENCH_BIN=$(find /root/SPECCPU -name "perlbench_r_base.*" -type f 2>/dev/null | head -1)
if [ -n "$PERLBENCH_BIN" ]; then
    echo "找到二进制文件: $PERLBENCH_BIN"
    echo "文件信息:"
    ls -lh "$PERLBENCH_BIN"
    echo ""
    echo "依赖库检查:"
    MISSING_LIBS=$(ldd "$PERLBENCH_BIN" 2>/dev/null | grep "not found")
    if [ -z "$MISSING_LIBS" ]; then
        echo -e "${GREEN}所有依赖库都已找到${NC}"
    else
        echo -e "${RED}缺失的库:${NC}"
        echo "$MISSING_LIBS"
    fi
else
    echo -e "${YELLOW}未找到 perlbench 二进制文件${NC}"
fi
echo ""

# 10. 系统负载
echo "10. 检查系统负载..."
echo "----------------------------------------"
uptime
echo ""

# 总结和建议
echo "=========================================="
echo "诊断总结和建议"
echo "=========================================="
echo ""

RECOMMENDATIONS=()

if (( $(echo "$MEM_AVAIL < 4096" | bc -l) )); then
    RECOMMENDATIONS+=("内存可能不足，建议减少并行副本数或增加系统内存")
fi

if [ $OOM_COUNT -gt 0 ]; then
    RECOMMENDATIONS+=("检测到 OOM 事件，这是导致测试失败的主要原因")
fi

if [ -n "$PERLBENCH_BIN" ] && [ -n "$MISSING_LIBS" ]; then
    RECOMMENDATIONS+=("发现缺失的依赖库，需要安装相应的开发包")
fi

if [ ${#RECOMMENDATIONS[@]} -eq 0 ]; then
    echo -e "${GREEN}未发现明显问题，建议查看详细日志文件${NC}"
else
    echo -e "${YELLOW}建议采取以下措施:${NC}"
    for i in "${!RECOMMENDATIONS[@]}"; do
        echo "$((i+1)). ${RECOMMENDATIONS[$i]}"
    done
fi

echo ""
echo "详细分析请参考: perlbench-error-analysis.md"
