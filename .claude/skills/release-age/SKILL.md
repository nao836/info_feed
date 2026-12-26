---
name: release-age
description: 依存の更新で、上がった版・新しく入った版の公開日を確かめ、7日ルール（docs/dependency-policy.md 4章）に反する版を見つける。Dependabot の PR をマージしてよいか見るとき、ロックファイル（backend/Gemfile.lock・frontend/package-lock.json）の衝突を直したとき、bundle update・npm install で依存を更新したときに使う。ユーザーが「公開日を確かめて」「7日ルールを満たしているか見て」と言ったときや /release-age でも使う。
---

# release-age

ロックファイルの2つの版を比べ、上がった版・新しく入った版の公開日を調べて、表で報告する。
報告だけを行い、ロックファイルは直さない。戻すかどうかは、報告を見てユーザーと決める。

## なぜ要るか

- Dependabot の cooldown は、提案した依存にしか効かない。一緒に上がる間接の依存は、公開から7日未満のことがある（2026-12-26、debug の更新の PR で rbs 4.4.0 が公開から3日だった）
- ロックファイルの差分を目で追うと、プラットフォーム別の行や入れ子の依存に紛れて見落としやすい。そのため抜き出しはスクリプトに任せる

## 手順

1. **比べる2つを決める**（リポジトリの直下で実行する）

   | 対象 | 元（base） | 先（head） |
   |---|---|---|
   | PR の番号 | `git merge-base origin/main origin/<PR のブランチ>` | `origin/<PR のブランチ>` |
   | 今のブランチ（コミット済み） | `git merge-base origin/main HEAD` | `HEAD` |
   | コミット前の作業ツリー（衝突を直している途中など） | `origin/main` | `WORKTREE` |

   - PR のブランチ名は `gh pr view <番号> --json headRefName --jq .headRefName` で調べ、`git fetch origin <ブランチ>` で取ってくる
   - 元に merge-base を使うのは、PR が main より古いときに、main 側の新しい変更を「PR が上げた版」と取り違えないため

2. **スクリプトを動かす**

   ```bash
   python3 -I .claude/skills/release-age/scripts/release_age.py <元> <先>
   ```

   - 基準の日数は `--days` で変えられる（既定は 7）
   - 公開日は rubygems.org・npm レジストリに、1つのパッケージにつき1回だけ問い合わせる。失敗しても何度もやり直さない
   - 終了コード: 0 = すべて基準を満たす / 1 = 基準より新しい版がある / 2 = 公開日を取得できない版がある

3. **報告する**（下の形）

## 報告の形

```
## 結論
<1〜2文。基準を満たしているか。満たさない版があればその名前>

<スクリプトが出した表>

## 基準より新しい版（あれば）
- <パッケージ 版>: 何が上げたか（直接の更新か、間接の依存か）と、戻すときの方針
```

- 戻すときの方針の例
  - bundler: Gemfile.lock の、その gem の版の行とチェックサムの行を元の版に戻し、`bundle install` で解決できることを確かめる。直接の更新がその版を要求しているなら戻せないので、7日たつまで待つ
  - npm: 元のロックファイルから、目的のパッケージだけを `npm install <名前>@<版>` で入れ直す（`.npmrc` の `min-release-age=7` が効く）
- 「取得できず」の版は、名前と版を挙げて、手で確かめる方法（rubygems.org・npmjs.com のページ）を添える
