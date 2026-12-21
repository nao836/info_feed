import { useEffect, useRef } from 'react'
import styles from './LoadMore.module.css'

type Props = {
  hasNextPage: boolean
  isFetching: boolean
  isFetchingNextPage: boolean
  nextPageFailed: boolean // 続きの読み込みが失敗した（通信が終わったあとの値）
  staleFailed: boolean // 裏の読み直しが失敗し、上の帯を出している
  fetchNextPage: () => void
}

// 一覧の最後が画面に入ったら続きを読む（無限スクロール）。キーボードでも読めるようにボタンも置く
export function LoadMore({
  hasNextPage,
  isFetching,
  isFetchingNextPage,
  nextPageFailed,
  staleFailed,
  fetchNextPage,
}: Props) {
  const ref = useRef<HTMLDivElement>(null)
  // 自動で読むのは、通信中でなく、前回の続きの読み込みが失敗していないときだけ。
  // 通信中に読むと裏の読み直しを取り消してしまう（TanStack Query の推奨）。
  // 失敗のあとに自動で読むと、失敗 → 読み直しを繰り返すので、ボタンで読み直してもらう。
  // 上の帯が出ているあいだも自動では読まない（読むと帯の印が入れ替わって消えてしまう）
  const canAutoFetch = hasNextPage && !isFetching && !nextPageFailed && !staleFailed

  useEffect(() => {
    const element = ref.current
    if (!element || !canAutoFetch) return

    const observer = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) fetchNextPage()
      },
      { rootMargin: '200px' }, // 少し手前で読み始める
    )
    observer.observe(element)
    return () => observer.disconnect()
  }, [canAutoFetch, fetchNextPage])

  return (
    <div ref={ref} className={styles.loadMore}>
      {nextPageFailed && <p role="alert">続きを読み込めませんでした</p>}
      {hasNextPage ? (
        <button type="button" onClick={fetchNextPage} disabled={isFetching}>
          {isFetchingNextPage ? '読み込み中…' : nextPageFailed ? 'もう一度読む' : 'もっと読む'}
        </button>
      ) : (
        <p>ここまでです</p>
      )}
    </div>
  )
}
