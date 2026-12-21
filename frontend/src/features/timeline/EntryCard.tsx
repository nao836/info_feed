import { Link } from '@tanstack/react-router'
import type { Entry } from '../../api/entries'
import { formatDateTime, formatElapsed } from '../../lib/time'
import styles from './EntryCard.module.css'
import { Thumbnail } from './Thumbnail'

type Props = { entry: Entry }

export function EntryCard({ entry }: Props) {
  const publishedAt = new Date(entry.published_at)
  const heading = (
    <>
      {entry.company_name && <span className={styles.company}>{entry.company_name}</span>}
      <span className={styles.title}>{entry.title}</span>
    </>
  )

  return (
    <article className={styles.card}>
      <Thumbnail entry={entry} />
      <div className={styles.body}>
        {/* カード全体を押すと元のページを新しいタブで開く（CSS でリンクの範囲をカードに広げる） */}
        {entry.url ? (
          <a className={styles.link} href={entry.url} target="_blank" rel="noopener noreferrer">
            {heading}
          </a>
        ) : (
          <div className={styles.heading}>{heading}</div>
        )}
        <div className={styles.meta}>
          <Link
            className={styles.source}
            to="/"
            search={(prev) => ({ ...prev, source: entry.source.key })}
            title={`${entry.source.name} だけを表示する`}
          >
            {entry.source.name}
          </Link>
          <span aria-hidden="true">・</span>
          <time dateTime={entry.published_at} title={formatDateTime(publishedAt)}>
            {formatElapsed(publishedAt)}
          </time>
        </div>
      </div>
    </article>
  )
}
