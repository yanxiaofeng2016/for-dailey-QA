#!/bin/bash
# SPEC CPU 2017 快速验证脚本
# 用途：快速验证环境配置和编译是否正确，不生成正式报告

. ./shrc

# tuning for OS
ulimit -l 268435456
ulimit -s unlimited

#. /opt/setenv_gcc10.3.0.sh

rm -rf benchspec/CPU/*/run/*

#all_threads=$(lscpu -e|grep -v CPU|wc -l)
all_threads=32
configfile_name=hygon-gcc.cfg
if [ ! -f /lib64/libmvec.so ]
then
    configfile_name=hygon-gcc-nomvec.cfg
fi

# ============================================
# 快速验证模式配置
# ============================================
# 运行模式选择（取消注释其中一个）:

# 选项1: 极速验证 - 使用 test 数据集 (推荐用于初次验证，几分钟内完成)
QUICK_MODE="--noreportable --size=test -n 1"

# 选项2: 标准验证 - 使用 ref 数据集但不要求 reportable (1-2小时)
# QUICK_MODE="--noreportable -n 1"

# 选项3: 正式测试 - 生成可报告结果 (6-12小时)
# QUICK_MODE="--reportable -n 3"

# ============================================
# 测试套件选择
# ============================================
# 取消注释想要运行的测试套件，注释掉不需要的

echo "=========================================="
echo "SPEC CPU 2017 快速验证开始"
echo "运行模式: $QUICK_MODE"
echo "配置文件: $configfile_name"
echo "线程数: $all_threads"
echo "=========================================="

# Int Rate - 整数定点测试
echo "[1/4] 运行 Int Rate 测试..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run -C $all_threads -c $configfile_name --tune base -l $QUICK_MODE -o all intrate
echo "Int Rate 完成!"

# FP Rate - 浮点定点测试
echo "[2/4] 运行 FP Rate 测试..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run -C $all_threads -c $configfile_name --tune base -l $QUICK_MODE -o all fprate
echo "FP Rate 完成!"

# Int Speed - 整数速度测试
echo "[3/4] 运行 Int Speed 测试..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run --threads=$all_threads -c $configfile_name --tune base -l $QUICK_MODE -o all intspeed
echo "Int Speed 完成!"

# FP Speed - 浮点速度测试
echo "[4/4] 运行 FP Speed 测试..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run --threads=$[all_threads/2] -c $configfile_name --tune base -l $QUICK_MODE -o all fpspeed
echo "FP Speed 完成!"

echo "=========================================="
echo "所有测试完成!"
echo "结果位置: result/"
echo "=========================================="
