#!/bin/bash
# AMD CPU 硬件缓解措施检查脚本

echo "=========================================="
echo "  AMD CPU 硬件缓解措施检查工具"
echo "=========================================="
echo

# 1. CPU 信息
echo "【1. CPU 信息】"
echo "----------------------------------------"
if command -v lscpu &> /dev/null; then
    echo "型号: $(lscpu | grep 'Model name' | cut -d: -f2 | xargs)"
    echo "架构: $(lscpu | grep 'Architecture' | cut -d: -f2 | xargs)"
    cpu_family=$(lscpu | grep 'CPU family' | cut -d: -f2 | xargs)
    cpu_model=$(lscpu | grep '^Model:' | cut -d: -f2 | xargs)
    echo "CPU 系列: $cpu_family"
    echo "型号编号: $cpu_model"
    
    # 尝试识别 AMD 架构
    if [ -n "$cpu_family" ] && [ -n "$cpu_model" ]; then
        echo -n "可能的架构: "
        case "$cpu_family" in
            23)
                case "$cpu_model" in
                    1) echo "Zen (Zen 1)" ;;
                    8|24|49|96|113) echo "Zen+ (Zen 1+)" ;;
                    17|18|24|31|71|96|104|113) echo "Zen 2" ;;
                    49|96|104|113) echo "Zen 3" ;;
                    *) echo "未知 Zen 架构" ;;
                esac
                ;;
            *) echo "需要手动查询" ;;
        esac
    fi
else
    cat /proc/cpuinfo | grep -E "model name|vendor_id" | head -1
fi
echo

# 2. 漏洞状态
echo "【2. 漏洞状态】"
echo "----------------------------------------"
if [ -d /sys/devices/system/cpu/vulnerabilities ]; then
    for vuln in /sys/devices/system/cpu/vulnerabilities/*; do
        vuln_name=$(basename "$vuln")
        vuln_status=$(cat "$vuln" 2>/dev/null | head -1)
        
        if [ -n "$vuln_status" ]; then
            echo -n "$vuln_name: "
            # 判断状态
            if echo "$vuln_status" | grep -qi "not affected\|mitigation.*psfd\|mitigation.*ibrs"; then
                echo -e "\033[32m✅ 硬件缓解\033[0m"
            elif echo "$vuln_status" | grep -qi "mitigation"; then
                echo -e "\033[33m⚠️  软件缓解\033[0m"
            elif echo "$vuln_status" | grep -qi "vulnerable"; then
                echo -e "\033[31m❌ 易受攻击\033[0m"
            else
                echo "$vuln_status"
            fi
            echo "  详情: $vuln_status"
        fi
        echo
    done
else
    echo "❌ 无法访问漏洞信息（可能需要 root 权限）"
    echo "   路径: /sys/devices/system/cpu/vulnerabilities"
fi
echo

# 3. CPU 特性标志
echo "【3. CPU 硬件特性标志】"
echo "----------------------------------------"
flags=$(grep -m1 flags /proc/cpuinfo 2>/dev/null)

if [ -n "$flags" ]; then
    echo "关键硬件缓解标志:"
    echo
    
    # IBRS
    if echo "$flags" | grep -q "ibrs"; then
        echo -e "  IBRS (Indirect Branch Restricted Speculation): \033[32m✅ 支持\033[0m"
    else
        echo -e "  IBRS: \033[31m❌ 不支持\033[0m"
    fi
    
    # IBPB
    if echo "$flags" | grep -q "ibpb"; then
        echo -e "  IBPB (Indirect Branch Predictor Barrier): \033[32m✅ 支持\033[0m"
    else
        echo -e "  IBPB: \033[31m❌ 不支持\033[0m"
    fi
    
    # SSBD
    if echo "$flags" | grep -q "\bssbd\b"; then
        echo -e "  SSBD (Speculative Store Bypass Disable): \033[32m✅ 支持\033[0m"
    else
        echo -e "  SSBD: \033[31m❌ 不支持\033[0m"
    fi
    
    # AMD SSBD
    if echo "$flags" | grep -q "amd_ssbd"; then
        echo -e "  AMD SSBD: \033[32m✅ 支持\033[0m"
    else
        echo -e "  AMD SSBD: \033[31m❌ 不支持\033[0m"
    fi
    
    # STIBP
    if echo "$flags" | grep -q "\bstibp\b"; then
        echo -e "  STIBP (Single Thread Indirect Branch Predictors): \033[32m✅ 支持\033[0m"
    else
        echo -e "  STIBP: \033[31m❌ 不支持\033[0m"
    fi
    
    # AMD STIBP
    if echo "$flags" | grep -q "amd_stibp"; then
        echo -e "  AMD STIBP: \033[32m✅ 支持\033[0m"
    else
        echo -e "  AMD STIBP: \033[31m❌ 不支持\033[0m"
    fi
    
    # PSFD (最重要的 Retbleed 硬件缓解标志)
    if echo "$flags" | grep -q "psfd"; then
        echo -e "  PSFD (Predictive Store Forwarding Disable): \033[32m✅ 支持\033[0m"
        echo "     → Zen 3+ 硬件缓解 Retbleed"
    else
        echo -e "  PSFD: \033[31m❌ 不支持\033[0m"
        echo "     → 需要软件缓解 Retbleed（Zen 1/2）"
    fi
    
    echo
    echo "所有相关标志:"
    echo "$flags" | tr ' ' '\n' | grep -E "ibrs|ibpb|ssbd|stibp|amd_|psfd" | sort -u | sed 's/^/  - /'
else
    echo "❌ 无法读取 CPU 标志"
fi
echo

# 4. 总结和建议
echo "【4. 总结】"
echo "----------------------------------------"
if [ -d /sys/devices/system/cpu/vulnerabilities ]; then
    retbleed_status=$(cat /sys/devices/system/cpu/vulnerabilities/retbleed 2>/dev/null | head -1)
    spectre_v2_status=$(cat /sys/devices/system/cpu/vulnerabilities/spectre_v2 2>/dev/null | head -1)
    
    echo "Retbleed:"
    if echo "$retbleed_status" | grep -qi "not affected\|psfd"; then
        echo "  ✅ 硬件已缓解（Zen 3+）"
    elif echo "$retbleed_status" | grep -qi "mitigation"; then
        echo "  ⚠️  使用软件缓解（Zen 1/2，有性能开销）"
    else
        echo "  ❌ 未缓解"
    fi
    
    echo
    echo "Spectre V2:"
    if echo "$spectre_v2_status" | grep -qi "ibrs"; then
        echo "  ✅ 使用硬件缓解（IBRS/IBPB）"
    elif echo "$spectre_v2_status" | grep -qi "retpolines"; then
        echo "  ⚠️  使用软件缓解（Retpolines）"
    else
        echo "  ❓ 状态未知"
    fi
fi
echo
echo "=========================================="
