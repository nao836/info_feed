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
    fetchNextPage,
  } = useInfiniteQuery(entriesQueryOptions(filter))
  const entries = data?.pages.flatMap((page) => page.entries) ?? []

  return (
    <>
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

      {/* 続きの読み込みの失敗は、一覧の下（LoadMore）に出す */}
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
