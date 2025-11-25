#!/bin/bash
# SPEC CPU 2017 单次运行脚本（已修复 reportable 错误）
# 说明：添加 --noreportable 标志以修复 "reportable flag not set" 错误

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

echo "=========================================="
echo "SPEC CPU 2017 单次运行测试"
echo "配置: $configfile_name"
echo "线程: $all_threads"
echo "注意: 使用 --noreportable 模式（非正式结果）"
echo "=========================================="

# Int Rate
echo "[1/4] 运行 Int Rate..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run -C $all_threads -c $configfile_name --tune base -l --noreportable -n 1 -o all intrate

# FP Rate
echo "[2/4] 运行 FP Rate..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run -C $all_threads -c $configfile_name --tune base -l --noreportable -n 1 -o all fprate

# Int Speed
echo "[3/4] 运行 Int Speed..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run --threads=$all_threads -c $configfile_name --tune base -l --noreportable -n 1 -o all intspeed

# fp Speed
echo "[4/4] 运行 FP Speed..."
sync; echo 3 > /proc/sys/vm/drop_caches
runcpu --action run --threads=$[all_threads/2] -c $configfile_name --tune base -l --noreportable -n 1 -o all fpspeed

echo "=========================================="
echo "测试完成!"
echo ""
echo "如需生成正式可报告结果，请使用:"
echo "  runcpu --reportable -n 3 ..."
echo "=========================================="
