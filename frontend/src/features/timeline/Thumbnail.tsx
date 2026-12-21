import { useState } from 'react'
import type { Entry } from '../../api/entries'
import styles from './Thumbnail.module.css'

type Props = { entry: Entry }

// サムネイル → 読めなければソースのアイコン → それもなければソース名の頭文字（設計書8章）
export function Thumbnail({ entry }: Props) {
  const candidates = [entry.thumbnail_url, entry.source.icon_url].filter(
    (url): url is string => Boolean(url),
  )
  const [index, setIndex] = useState(0)
  const src = candidates[index]

  if (!src) {
    return (
      <div className={styles.initial} aria-hidden="true">
        {entry.source.name.charAt(0).toUpperCase()}
      </div>
    )
  }

  return (
    <img
      className={styles.image}
      src={src}
      alt=""
      width={64}
      height={64}
      loading="lazy"
      onError={() => setIndex((i) => i + 1)}
    />
  )
}
