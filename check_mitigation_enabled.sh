#!/bin/bash
# 明确检查 Mitigation 是使能还是禁止

echo "=========================================="
echo "  Mitigation（缓解措施）状态检查"
echo "=========================================="
echo

echo "【关键说明】"
echo "----------------------------------------"
echo "✅ Mitigation 使能 = 已启用缓解措施（安全）"
echo "❌ Mitigation 禁止 = 缓解措施被禁用（不安全）"
echo "🟢 Not affected = 硬件已缓解（最安全）"
echo

echo "【各漏洞的 Mitigation 状态】"
echo "----------------------------------------"

# 检查所有漏洞
for f in /sys/devices/system/cpu/vulnerabilities/*; do
    vuln_name=$(basename "$f")
    status=$(cat "$f" 2>/dev/null | head -1)
    
    printf "%-30s: " "$vuln_name"
    
    # 判断 Mitigation 状态
    if echo "$status" | grep -qi "not affected"; then
        echo -e "\033[32m✅ 硬件已缓解（无需软件 Mitigation）\033[0m"
    elif echo "$status" | grep -qi "^mitigation:" && ! echo "$status" | grep -qi "disabled\|off"; then
        echo -e "\033[36m✅ Mitigation 使能\033[0m"
        echo "   └─ $status"
    elif echo "$status" | grep -qi "vulnerable"; then
        if echo "$status" | grep -qi "disabled\|off"; then
            echo -e "\033[31m❌ Mitigation 禁止（已禁用）\033[0m"
            echo "   └─ $status"
        else
            echo -e "\033[31m❌ Mitigation 未启用\033[0m"
            echo "   └─ $status"
        fi
    else
        echo "$status"
    fi
done | sort

echo
echo "=========================================="
echo "【重点分析】"
echo "----------------------------------------"

# 重点检查关键漏洞
echo "1. Spectre V2:"
spectre_v2=$(cat /sys/devices/system/cpu/vulnerabilities/spectre_v2 2>/dev/null | head -1)
if echo "$spectre_v2" | grep -qi "IBPB.*disabled\|STIBP.*disabled"; then
    echo -e "   \033[31m❌ Mitigation 禁止\033[0m"
    echo "   状态: $spectre_v2"
    echo "   说明: IBPB 和 STIBP 被禁用"
elif echo "$spectre_v2" | grep -qi "^mitigation:"; then
    echo -e "   \033[36m✅ Mitigation 使能\033[0m"
    echo "   状态: $spectre_v2"
elif echo "$spectre_v2" | grep -qi "not affected"; then
    echo -e "   \033[32m✅ 硬件已缓解\033[0m"
    echo "   状态: $spectre_v2"
else
    echo -e "   \033[31m❌ Mitigation 未启用\033[0m"
    echo "   状态: $spectre_v2"
fi
echo

echo "2. Speculative Store Bypass:"
ssb=$(cat /sys/devices/system/cpu/vulnerabilities/spec_store_bypass 2>/dev/null | head -1)
if echo "$ssb" | grep -qi "^mitigation:"; then
    echo -e "   \033[36m✅ Mitigation 使能\033[0m"
    echo "   状态: $ssb"
elif echo "$ssb" | grep -qi "not affected"; then
    echo -e "   \033[32m✅ 硬件已缓解\033[0m"
    echo "   状态: $ssb"
else
    echo -e "   \033[31m❌ Mitigation 未启用\033[0m"
    echo "   状态: $ssb"
fi
echo

echo "3. Spectre V1:"
spectre_v1=$(cat /sys/devices/system/cpu/vulnerabilities/spectre_v1 2>/dev/null | head -1)
if echo "$spectre_v1" | grep -qi "^mitigation:"; then
    echo -e "   \033[36m✅ Mitigation 使能\033[0m"
    echo "   状态: $spectre_v1"
else
    echo -e "   \033[31m❌ Mitigation 未启用\033[0m"
    echo "   状态: $spectre_v1"
fi
echo

echo "4. Retbleed:"
retbleed=$(cat /sys/devices/system/cpu/vulnerabilities/retbleed 2>/dev/null | head -1)
if echo "$retbleed" | grep -qi "not affected"; then
    echo -e "   \033[32m✅ 硬件已缓解（无需 Mitigation）\033[0m"
    echo "   状态: $retbleed"
elif echo "$retbleed" | grep -qi "^mitigation:"; then
    echo -e "   \033[36m✅ Mitigation 使能\033[0m"
    echo "   状态: $retbleed"
else
    echo -e "   \033[31m❌ Mitigation 未启用\033[0m"
    echo "   状态: $retbleed"
fi
echo

echo "=========================================="
echo "【总结】"
echo "----------------------------------------"

# 统计
mitigation_enabled=0
mitigation_disabled=0
not_affected=0
vulnerable_no_mitigation=0

for f in /sys/devices/system/cpu/vulnerabilities/*; do
    status=$(cat "$f" 2>/dev/null | head -1)
    
    if echo "$status" | grep -qi "not affected"; then
        not_affected=$((not_affected + 1))
    elif echo "$status" | grep -qi "^mitigation:" && ! echo "$status" | grep -qi "disabled\|off"; then
        mitigation_enabled=$((mitigation_enabled + 1))
    elif echo "$status" | grep -qi "vulnerable"; then
        if echo "$status" | grep -qi "disabled\|off"; then
            mitigation_disabled=$((mitigation_disabled + 1))
        else
            vulnerable_no_mitigation=$((vulnerable_no_mitigation + 1))
        fi
    fi
done

echo "✅ Mitigation 使能: $mitigation_enabled"
echo "❌ Mitigation 禁止: $mitigation_disabled"
echo "🟢 硬件已缓解: $not_affected"
echo "⚠️  易受攻击（无 Mitigation）: $vulnerable_no_mitigation"
echo

if [ $mitigation_disabled -gt 0 ]; then
    echo -e "\033[31m⚠️  警告：检测到 $mitigation_disabled 个漏洞的 Mitigation 被禁止！\033[0m"
    echo "   建议启用这些缓解措施以提高系统安全性。"
fi

echo "=========================================="
