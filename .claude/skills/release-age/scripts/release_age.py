#!/usr/bin/env python3
"""ロックファイルの2つの版を比べ、上がった版・新しく入った版の公開日を調べる。

使い方:
  python3 -I release_age.py <比べる元の ref> <比べる先の ref | WORKTREE> [--days 7]

  例: python3 -I release_age.py origin/main HEAD
      python3 -I release_age.py origin/main WORKTREE   # コミット前の作業ツリー

リポジトリの直下で実行する。対象は backend/Gemfile.lock と frontend/package-lock.json。
終了コード: 0 = すべて基準を満たす / 1 = 基準より新しい版がある / 2 = 公開日を取得できない版がある
"""

import argparse
import json
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone

LOCKFILES = {
    "bundler": "backend/Gemfile.lock",
    "npm": "frontend/package-lock.json",
}
USER_AGENT = "release-age-check"
WORKTREE = "WORKTREE"


def read_file(ref, path):
    """ref の時点のファイルの中身を返す。ファイルがなければ None。"""
    if ref == WORKTREE:
        try:
            with open(path, encoding="utf-8") as f:
                return f.read()
        except FileNotFoundError:
            return None
    result = subprocess.run(
        ["git", "show", f"{ref}:{path}"], capture_output=True, text=True
    )
    return result.stdout if result.returncode == 0 else None


def parse_gemfile_lock(text):
    """GEM の specs にある (名前, 版) の集合を返す。プラットフォームの違いは1つにまとめる。"""
    packages = set()
    in_gem = False
    for line in text.splitlines():
        if line == "GEM":
            in_gem = True
            continue
        if in_gem and line and not line.startswith(" "):
            in_gem = False
        if not in_gem:
            continue
        m = re.match(r"^    (\S+) \(([^)]+)\)$", line)
        if m:
            name, version = m.groups()
            # 1.19.7-x86_64-linux-gnu → 1.19.7（gem の版に "-" は使われない）
            packages.add((name, version.split("-", 1)[0]))
    return packages


def parse_package_lock(text):
    """packages にある (名前, 版) の集合を返す。npm レジストリから入るものだけ。"""
    data = json.loads(text)
    packages = set()
    for path, info in data.get("packages", {}).items():
        if not path or info.get("link"):
            continue
        resolved = info.get("resolved", "")
        if not resolved.startswith("https://registry.npmjs.org/"):
            continue
        name = path.rsplit("node_modules/", 1)[-1]
        packages.add((name, info["version"]))
    return packages


PARSERS = {"bundler": parse_gemfile_lock, "npm": parse_package_lock}


def fetch_json(url):
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def published_at(ecosystem, name, version, cache):
    """公開日時（UTC）を返す。取得できなければ None。1つのパッケージにつき1回だけ取りに行く。"""
    key = (ecosystem, name)
    if key not in cache:
        try:
            if ecosystem == "bundler":
                url = f"https://rubygems.org/api/v1/versions/{urllib.parse.quote(name)}.json"
                cache[key] = {
                    "bundler": [(v["number"], v["created_at"]) for v in fetch_json(url)]
                }
            else:
                url = f"https://registry.npmjs.org/{urllib.parse.quote(name, safe='@')}"
                cache[key] = {"npm": fetch_json(url).get("time", {})}
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, KeyError):
            cache[key] = None
    entry = cache[key]
    if entry is None:
        return None
    if ecosystem == "bundler":
        # プラットフォームごとに公開日が少しずれるので、いちばん早いものを使う
        dates = [d for number, d in entry["bundler"] if number == version]
        raw = min(dates) if dates else None
    else:
        raw = entry["npm"].get(version)
    if raw is None:
        return None
    return datetime.fromisoformat(raw.replace("Z", "+00:00"))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("base", help="比べる元の ref（例: origin/main）")
    parser.add_argument("head", help="比べる先の ref。作業ツリーなら WORKTREE")
    parser.add_argument("--days", type=int, default=7, help="基準の日数（既定: 7）")
    args = parser.parse_args()

    # ref を打ち間違えると、全パッケージが「新規」になって大量に問い合わせてしまうので、先に止める
    for ref in (args.base, args.head):
        if ref == WORKTREE:
            continue
        check = subprocess.run(
            ["git", "rev-parse", "--verify", "--quiet", f"{ref}^{{commit}}"],
            capture_output=True,
        )
        if check.returncode != 0:
            print(f"ref が見つかりません: {ref}", file=sys.stderr)
            return 2

    now = datetime.now(timezone.utc)
    cache = {}
    rows = []
    for ecosystem, path in LOCKFILES.items():
        base_text = read_file(args.base, path)
        head_text = read_file(args.head, path)
        if head_text is None:
            continue
        parse = PARSERS[ecosystem]
        base = parse(base_text) if base_text else set()
        head = parse(head_text)
        base_versions = {}
        for name, version in base:
            base_versions.setdefault(name, []).append(version)
        for name, version in sorted(head - base):
            before = ", ".join(sorted(base_versions.get(name, []))) or "（新規）"
            date = published_at(ecosystem, name, version, cache)
            rows.append((ecosystem, name, before, version, date))

    if not rows:
        print("上がった版・新しく入った版はありません。")
        return 0

    status = 0
    print(f"基準: 公開から {args.days} 日以上（{now:%Y-%m-%d %H:%M} UTC 時点）\n")
    print("| 判定 | 種類 | パッケージ | 前の版 | 新しい版 | 公開日（UTC） | 経過日数 |")
    print("|---|---|---|---|---|---|---|")
    for ecosystem, name, before, version, date in rows:
        if date is None:
            mark, shown, age = "取得できず", "-", "-"
            status = max(status, 2)
        else:
            days = (now - date).total_seconds() / 86400
            mark = "OK" if days >= args.days else f"**{args.days}日未満**"
            if days < args.days:
                status = max(status, 1)
            shown, age = f"{date:%Y-%m-%d %H:%M}", f"{days:.1f}"
        print(f"| {mark} | {ecosystem} | {name} | {before} | {version} | {shown} | {age} |")
    return status


if __name__ == "__main__":
    sys.exit(main())
