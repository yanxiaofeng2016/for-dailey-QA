#!/bin/bash
# GLIBC 版本兼容性检查脚本

echo "=========================================="
echo "GLIBC 版本兼容性诊断工具"
echo "=========================================="
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 1. 检查系统 GLIBC 版本
echo "1. 系统 GLIBC 版本信息"
echo "----------------------------------------"
if command -v ldd &> /dev/null; then
    SYSTEM_GLIBC=$(ldd --version | head -1)
    echo "系统 GLIBC: $SYSTEM_GLIBC"
else
    echo -e "${RED}错误: 未找到 ldd 命令${NC}"
fi
echo ""

# 2. 检查系统可用的 GLIBC 符号版本
echo "2. 系统可用的 GLIBC 符号版本（最新 10 个）"
echo "----------------------------------------"
if [ -f "/lib64/libc.so.6" ]; then
    SYSTEM_VERSIONS=$(strings /lib64/libc.so.6 2>/dev/null | grep "^GLIBC_" | sort -V | tail -10)
    if [ -n "$SYSTEM_VERSIONS" ]; then
        echo "$SYSTEM_VERSIONS"
        HIGHEST_SYSTEM=$(echo "$SYSTEM_VERSIONS" | tail -1)
        echo ""
        echo "最高版本: $HIGHEST_SYSTEM"
    else
        echo -e "${YELLOW}警告: 无法读取 GLIBC 符号版本${NC}"
    fi
elif [ -f "/lib/x86_64-linux-gnu/libc.so.6" ]; then
    SYSTEM_VERSIONS=$(strings /lib/x86_64-linux-gnu/libc.so.6 2>/dev/null | grep "^GLIBC_" | sort -V | tail -10)
    if [ -n "$SYSTEM_VERSIONS" ]; then
        echo "$SYSTEM_VERSIONS"
        HIGHEST_SYSTEM=$(echo "$SYSTEM_VERSIONS" | tail -1)
        echo ""
        echo "最高版本: $HIGHEST_SYSTEM"
    else
        echo -e "${YELLOW}警告: 无法读取 GLIBC 符号版本${NC}"
    fi
else
    echo -e "${YELLOW}警告: 未找到 libc.so.6${NC}"
    echo "尝试查找 libc 库..."
    find /lib* -name "libc.so.6" 2>/dev/null | head -3
fi
echo ""

# 3. 检查 GCC 需要的 GLIBC 版本
echo "3. GCC 需要的 GLIBC 版本"
echo "----------------------------------------"
GCC_PATH="/home/yxf/speccpu/work/gcc12/bin/gcc"

# 尝试多个可能的路径
if [ ! -f "$GCC_PATH" ]; then
    # 尝试其他常见路径
    for path in "/usr/bin/gcc" "/usr/local/bin/gcc" "$HOME/speccpu/work/gcc12/bin/gcc"; do
        if [ -f "$path" ]; then
            GCC_PATH="$path"
            break
        fi
    done
fi

if [ -f "$GCC_PATH" ]; then
    echo "GCC 路径: $GCC_PATH"
    echo ""
    GCC_VERSIONS=$(strings "$GCC_PATH" 2>/dev/null | grep "^GLIBC_" | sort -V | tail -10)
    if [ -n "$GCC_VERSIONS" ]; then
        echo "GCC 需要的 GLIBC 版本（最新 10 个）:"
        echo "$GCC_VERSIONS"
        HIGHEST_GCC=$(echo "$GCC_VERSIONS" | tail -1)
        echo ""
        echo "最高要求版本: $HIGHEST_GCC"
    else
        echo -e "${YELLOW}警告: 无法读取 GCC 的 GLIBC 要求${NC}"
    fi
else
    echo -e "${YELLOW}警告: 未找到 GCC 文件${NC}"
    echo "尝试查找 GCC..."
    find /home -name "gcc" -type f 2>/dev/null | grep -E "(gcc12|speccpu)" | head -3
fi
echo ""

# 4. 测试 GCC 是否可以运行
echo "4. 测试 GCC 是否可以运行"
echo "----------------------------------------"
if [ -f "$GCC_PATH" ]; then
    echo "尝试运行: $GCC_PATH --version"
    echo ""
    GCC_OUTPUT=$("$GCC_PATH" --version 2>&1)
    GCC_EXIT_CODE=$?
    
    if [ $GCC_EXIT_CODE -eq 0 ]; then
        echo -e "${GREEN}✓ GCC 可以正常运行${NC}"
        echo "$GCC_OUTPUT" | head -3
    else
        echo -e "${RED}✗ GCC 无法运行（退出码: $GCC_EXIT_CODE）${NC}"
        echo ""
        echo "错误信息:"
        echo "$GCC_OUTPUT" | head -10
        
        # 检查是否是 GLIBC 版本问题
        if echo "$GCC_OUTPUT" | grep -q "GLIBC.*not found"; then
            echo ""
            echo -e "${RED}确认: 这是 GLIBC 版本不匹配问题！${NC}"
        fi
    fi
else
    echo -e "${YELLOW}跳过: GCC 文件不存在${NC}"
fi
echo ""

# 5. 版本兼容性分析
echo "5. 版本兼容性分析"
echo "----------------------------------------"
if [ -n "$HIGHEST_SYSTEM" ] && [ -n "$HIGHEST_GCC" ]; then
    # 提取版本号（例如从 GLIBC_2.38 提取 2.38）
    SYS_VER=$(echo "$HIGHEST_SYSTEM" | sed 's/GLIBC_//')
    GCC_VER=$(echo "$HIGHEST_GCC" | sed 's/GLIBC_//')
    
    echo "系统最高 GLIBC 版本: $SYS_VER"
    echo "GCC 要求最高版本: $GCC_VER"
    echo ""
    
    # 简单的版本比较（假设格式为 X.Y）
    SYS_MAJOR=$(echo "$SYS_VER" | cut -d. -f1)
    SYS_MINOR=$(echo "$SYS_VER" | cut -d. -f2)
    GCC_MAJOR=$(echo "$GCC_VER" | cut -d. -f1)
    GCC_MINOR=$(echo "$GCC_VER" | cut -d. -f2)
    
    if [ "$SYS_MAJOR" -gt "$GCC_MAJOR" ] || \
       ([ "$SYS_MAJOR" -eq "$GCC_MAJOR" ] && [ "$SYS_MINOR" -ge "$GCC_MINOR" ]); then
        echo -e "${GREEN}✓ 系统 GLIBC 版本满足要求${NC}"
    else
        echo -e "${RED}✗ 系统 GLIBC 版本低于 GCC 要求${NC}"
        echo ""
        echo -e "${YELLOW}需要升级 GLIBC 或重新编译 GCC${NC}"
    fi
else
    echo -e "${YELLOW}无法进行版本比较（缺少版本信息）${NC}"
fi
echo ""

# 6. 检查其他可能的 GCC 路径
echo "6. 查找系统中的其他 GCC 版本"
echo "----------------------------------------"
echo "系统 GCC:"
if command -v gcc &> /dev/null; then
    SYSTEM_GCC=$(which gcc)
    echo "  路径: $SYSTEM_GCC"
    "$SYSTEM_GCC" --version 2>&1 | head -1
else
    echo -e "${YELLOW}  未找到系统 GCC${NC}"
fi
echo ""

# 7. 建议
echo "=========================================="
echo "诊断总结和建议"
echo "=========================================="
echo ""

if [ -f "$GCC_PATH" ] && [ $GCC_EXIT_CODE -ne 0 ]; then
    echo -e "${RED}问题确认: GCC 无法运行${NC}"
    echo ""
    echo "建议的解决方案（按优先级排序）:"
    echo ""
    echo "1. ${BLUE}重新编译 GCC（推荐）${NC}"
    echo "   在当前的 GLIBC 版本环境下重新编译 GCC 12"
    echo "   参考: glibc-version-mismatch-analysis.md"
    echo ""
    echo "2. ${BLUE}使用系统 GCC${NC}"
    echo "   如果系统 GCC 版本足够，修改 SPEC CPU 配置使用系统 GCC"
    echo ""
    echo "3. ${BLUE}使用容器环境${NC}"
    echo "   在具有兼容 GLIBC 版本的 Docker 容器中运行"
    echo ""
    echo "4. ${BLUE}升级系统 GLIBC（高风险，不推荐）${NC}"
    echo "   仅适用于有经验的系统管理员"
else
    echo -e "${GREEN}GCC 可以正常运行，GLIBC 版本兼容${NC}"
    echo ""
    echo "如果 SPEC CPU 测试仍然失败，请检查其他可能的原因:"
    echo "- 内存不足"
    echo "- 系统资源限制"
    echo "- 测试配置问题"
    echo ""
    echo "参考: perlbench-error-analysis.md"
fi

echo ""
echo "详细分析请参考: glibc-version-mismatch-analysis.md"
