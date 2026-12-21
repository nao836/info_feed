import { useEffect, useRef } from 'react'
import styles from './LoadMore.module.css'

type Props = {
  hasNextPage: boolean
  isFetchingNextPage: boolean
  fetchNextPage: () => void
}

// 一覧の最後が画面に入ったら続きを読む（無限スクロール）。キーボードでも読めるようにボタンも置く
export function LoadMore({ hasNextPage, isFetchingNextPage, fetchNextPage }: Props) {
  const ref = useRef<HTMLDivElement>(null)

  useEffect(() => {
    const element = ref.current
    if (!element || !hasNextPage || isFetchingNextPage) return

    const observer = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) fetchNextPage()
      },
      { rootMargin: '200px' }, // 少し手前で読み始める
    )
    observer.observe(element)
    return () => observer.disconnect()
  }, [hasNextPage, isFetchingNextPage, fetchNextPage])

  return (
    <div ref={ref} className={styles.loadMore}>
      {hasNextPage ? (
        <button type="button" onClick={fetchNextPage} disabled={isFetchingNextPage}>
          {isFetchingNextPage ? '読み込み中…' : 'もっと読む'}
        </button>
      ) : (
        <p>ここまでです</p>
      )}
    </div>
  )
}
