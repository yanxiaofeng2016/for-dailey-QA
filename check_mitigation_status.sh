#!/bin/bash
# 快速检查缓解措施是否使能

echo "=========================================="
echo "  缓解措施状态检查"
echo "=========================================="
echo

# 检查关键漏洞
declare -A critical_vulns=(
    ["spectre_v2"]="Spectre V2 (最重要)"
    ["spec_store_bypass"]="Speculative Store Bypass"
    ["spectre_v1"]="Spectre V1"
    ["retbleed"]="Retbleed"
    ["meltdown"]="Meltdown"
)

echo "【关键漏洞缓解状态】"
echo "----------------------------------------"

for vuln in "${!critical_vulns[@]}"; do
    file="/sys/devices/system/cpu/vulnerabilities/$vuln"
    if [ -f "$file" ]; then
        status=$(cat "$file" 2>/dev/null | head -1)
        name="${critical_vulns[$vuln]}"
        
        printf "%-35s: " "$name"
        
        # 判断状态
        if echo "$status" | grep -qi "not affected"; then
            echo -e "\033[32m✅ 不受影响（硬件已缓解）\033[0m"
        elif echo "$status" | grep -qi "mitigation" && ! echo "$status" | grep -qi "disabled\|off"; then
            echo -e "\033[36m🛡️  已启用缓解\033[0m"
        elif echo "$status" | grep -qi "vulnerable"; then
            if echo "$status" | grep -qi "disabled"; then
                echo -e "\033[31m❌ 易受攻击，缓解措施已禁用\033[0m"
            else
                echo -e "\033[31m❌ 易受攻击，未启用缓解\033[0m"
            fi
        else
            echo "$status"
        fi
        
        # 显示详细信息
        if echo "$status" | grep -qi "disabled"; then
            echo "   ⚠️  详情: $status"
        fi
    fi
done

echo
echo "=========================================="
echo "【详细状态列表】"
echo "----------------------------------------"

# 显示所有漏洞
for f in /sys/devices/system/cpu/vulnerabilities/*; do
    vuln_name=$(basename "$f")
    status=$(cat "$f" 2>/dev/null | head -1)
    
    printf "%-30s: " "$vuln_name"
    
    if echo "$status" | grep -qi "not affected"; then
        echo -e "\033[32mNot affected\033[0m"
    elif echo "$status" | grep -qi "mitigation"; then
        if echo "$status" | grep -qi "disabled\|off"; then
            echo -e "\033[33mMitigation (部分禁用)\033[0m"
        else
            echo -e "\033[36mMitigation (已启用)\033[0m"
        fi
    elif echo "$status" | grep -qi "vulnerable"; then
        if echo "$status" | grep -qi "disabled"; then
            echo -e "\033[31mVulnerable (缓解已禁用)\033[0m"
        else
            echo -e "\033[31mVulnerable\033[0m"
        fi
    else
        echo "$status"
    fi
done | sort

echo
echo "=========================================="
echo "【总结】"
echo "----------------------------------------"

# 统计
total=0
not_affected=0
mitigated=0
vulnerable=0
disabled=0

for f in /sys/devices/system/cpu/vulnerabilities/*; do
    status=$(cat "$f" 2>/dev/null | head -1)
    total=$((total + 1))
    
    if echo "$status" | grep -qi "not affected"; then
        not_affected=$((not_affected + 1))
    elif echo "$status" | grep -qi "mitigation" && ! echo "$status" | grep -qi "disabled"; then
        mitigated=$((mitigated + 1))
    elif echo "$status" | grep -qi "vulnerable"; then
        vulnerable=$((vulnerable + 1))
        if echo "$status" | grep -qi "disabled"; then
            disabled=$((disabled + 1))
        fi
    fi
done

echo "总漏洞数: $total"
echo -e "✅ 不受影响: \033[32m$not_affected\033[0m"
echo -e "🛡️  已启用缓解: \033[36m$mitigated\033[0m"
echo -e "❌ 易受攻击: \033[31m$vulnerable\033[0m"
if [ $disabled -gt 0 ]; then
    echo -e "⚠️  缓解措施被禁用: \033[33m$disabled\033[0m"
    echo
    echo "⚠️  警告：检测到缓解措施被禁用！"
    echo "   建议检查内核启动参数并启用缓解措施。"
fi

echo
echo "=========================================="
