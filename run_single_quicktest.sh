#!/bin/bash
# SPEC CPU 2017 单套件快速验证脚本
# 用途：只运行一个测试套件进行快速验证（最快）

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
echo "SPEC CPU 2017 单套件快速验证"
echo "配置文件: $configfile_name"
echo "线程数: $all_threads"
echo "=========================================="

# 选择测试套件（取消注释其中一个）:

# 选项1: 只运行 Int Speed (最快，推荐用于首次验证)
TEST_SUITE="intspeed"
TEST_THREADS=$all_threads

# 选项2: 只运行 Int Rate
# TEST_SUITE="intrate"
# TEST_THREADS=$all_threads

# 选项3: 只运行 FP Speed
# TEST_SUITE="fpspeed"
# TEST_THREADS=$[all_threads/2]

# 选项4: 只运行 FP Rate
# TEST_SUITE="fprate"
# TEST_THREADS=$all_threads

echo "运行测试套件: $TEST_SUITE"
echo "使用线程数: $TEST_THREADS"
echo ""

# 清理缓存
sync; echo 3 > /proc/sys/vm/drop_caches

# 运行测试 - 使用 test 数据集进行快速验证
echo "开始运行 (使用 test 数据集，预计几分钟内完成)..."
if [ "$TEST_SUITE" = "intspeed" ] || [ "$TEST_SUITE" = "fpspeed" ]; then
    runcpu --action run --threads=$TEST_THREADS -c $configfile_name --tune base -l --noreportable --size=test -n 1 -o all $TEST_SUITE
else
    runcpu --action run -C $TEST_THREADS -c $configfile_name --tune base -l --noreportable --size=test -n 1 -o all $TEST_SUITE
fi

echo ""
echo "=========================================="
echo "测试完成!"
echo "结果位置: result/"
echo ""
echo "提示："
echo "  - 如果测试通过，可以运行完整测试"
echo "  - 完整测试请使用: --noreportable --size=ref -n 1"
echo "  - 正式结果请使用: --reportable --size=ref -n 3"
echo "=========================================="
