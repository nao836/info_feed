import { useInfiniteQuery } from '@tanstack/react-query'
import { Link } from '@tanstack/react-router'
import { entriesQueryOptions, type Category, type EntriesFilter } from '../../api/entries'
import { EntryCard } from './EntryCard'
import { LoadMore } from './LoadMore'
import styles from './Timeline.module.css'

const TABS: { label: string; category?: Category }[] = [
  { label: 'すべて' },
  { label: '求人', category: 'job' },
  { label: 'IT', category: 'it' },
  { label: '趣味', category: 'hobby' },
]

type Props = { filter: EntriesFilter }

export function Timeline({ filter }: Props) {
  const {
    data,
    status,
    error,
    refetch,
    hasNextPage,
    isFetching,
    isFetchingNextPage,
    isFetchNextPageError,
    isRefetchError,
    fetchNextPage,
  } = useInfiniteQuery(entriesQueryOptions(filter))
  const entries = data?.pages.flatMap((page) => page.entries) ?? []

  return (
    <>
      {/* 裏の読み直し（タブに戻ったときなど）の失敗。どこまでスクロールしていても見えるよう、画面の上に貼りつける。
          次の読み直しが成功すると消える */}
      {isRefetchError && (
        <div className={styles.staleBanner} role="status">
          <span>最新の情報を読み込めませんでした。表示は前回の内容です</span>
          <button type="button" onClick={() => refetch()} disabled={isFetching}>
            {isFetching ? '読み込み中…' : 'もう一度読み込む'}
          </button>
        </div>
      )}
      <nav className={styles.tabs} aria-label="カテゴリ">
        {TABS.map((tab) => (
          <Link
            key={tab.label}
            className={styles.tab}
            to="/"
            search={(prev) => ({ ...prev, category: tab.category })}
            // Link は「今いるページ」と判断したタブに aria-current="page" を付ける。
            // 既定では category: undefined（すべて）がどの絞り込みにも当てはまってしまうので、
            // explicitUndefined で「category が URL にないときだけ」に絞る
            activeOptions={{ explicitUndefined: true }}
          >
            {tab.label}
          </Link>
        ))}
      </nav>

      {filter.source && (
        <p className={styles.filter}>
          ソース「{filter.source}」だけを表示しています
          <Link to="/" search={(prev) => ({ ...prev, source: undefined })}>
            解除
          </Link>
        </p>
      )}

      {status === 'pending' && <p className={styles.message}>読み込み中…</p>}

      {/* 1件も読めなかったときだけ、一覧の代わりに出す。続きの読み込みの失敗は一覧の下（LoadMore）、
          裏の読み直しの失敗は上の帯に出す */}
      {status === 'error' && entries.length === 0 && (
        <div className={styles.message} role="alert">
          <p>{error.message}</p>
          <button type="button" onClick={() => refetch()}>
            もう一度読み込む
          </button>
        </div>
      )}

      {status === 'success' && entries.length === 0 && (
        <p className={styles.message}>表示するものがありません</p>
      )}

      {entries.length > 0 && (
        <>
          <ul className={styles.list}>
            {entries.map((entry) => (
              <li key={entry.id}>
                <EntryCard entry={entry} />
              </li>
            ))}
          </ul>
          <LoadMore
            hasNextPage={hasNextPage}
            isFetching={isFetching}
            isFetchingNextPage={isFetchingNextPage}
            isFetchNextPageError={isFetchNextPageError}
            fetchNextPage={fetchNextPage}
          />
        </>
      )}
    </>
  )
}
