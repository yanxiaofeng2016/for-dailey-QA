#!/usr/bin/env python3
"""
解析并展示特朗普今日新闻
"""

import re
import subprocess
from datetime import datetime

def fetch_and_parse_news():
    """获取并解析新闻"""
    print(f"{'='*80}")
    print(f"特朗普今日新闻 - {datetime.now().strftime('%Y年%m月%d日')}")
    print(f"{'='*80}\n")
    
    # 使用curl获取RSS数据
    cmd = 'curl -s "https://news.google.com/rss/search?q=Trump&hl=en-US&gl=US&ceid=US:en"'
    result = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    
    if result.returncode != 0:
        print("❌ 获取新闻失败")
        return
    
    content = result.stdout
    
    # 解析RSS内容
    items = re.findall(r'<item>(.*?)</item>', content, re.DOTALL)
    
    if not items:
        print("❌ 未找到新闻")
        return
    
    print(f"📰 找到 {len(items)} 条相关新闻\n")
    
    # 解析并显示前15条新闻
    for i, item in enumerate(items[:15], 1):
        # 提取标题
        title_match = re.search(r'<title>(.*?)</title>', item)
        # 提取链接
        link_match = re.search(r'<link>(.*?)</link>', item)
        # 提取发布时间
        pubdate_match = re.search(r'<pubDate>(.*?)</pubDate>', item)
        # 提取来源
        source_match = re.search(r'<source url="[^"]*">(.*?)</source>', item)
        
        if title_match:
            title = title_match.group(1)
            link = link_match.group(1) if link_match else "N/A"
            pubdate = pubdate_match.group(1) if pubdate_match else "N/A"
            source = source_match.group(1) if source_match else "Unknown"
            
            print(f"{i}. {title}")
            print(f"   📍 来源: {source}")
            print(f"   🕒 时间: {pubdate}")
            print(f"   🔗 链接: {link}")
            print()

def main():
    try:
        fetch_and_parse_news()
        print(f"{'='*80}")
        print("✅ 新闻获取完成")
    except Exception as e:
        print(f"❌ 发生错误: {e}")

if __name__ == "__main__":
    main()
